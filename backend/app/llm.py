"""LLM 调用（OpenAI-compatible，标准库 urllib，不新增第三方依赖）。

V3.0 M3-e 调用治理（全部模型调用统一走这里）：
- 超时：chat 20s、vision 30s（参数 timeout）
- 重试：仅对可重试错误重试 1 次（间隔 0.5s）——超时 / URLError / HTTP 429 / HTTP 5xx；
  HTTP 400/401/403/404 不重试（key 错就别打第二次）。LLM_MAX_RETRIES 默认 1。
- 限流：单进程内滑动窗口（LLM_RATE_LIMIT_PER_MIN，默认 30/分钟）+ 并发计数（LLM_MAX_CONCURRENCY，默认 2）；
  超限立即抛 LLMError(error_code="rate_limited")，上层回退规则，不排队阻塞 UI。
- 用量与成本：每次调用（成功/失败，含 mock）往 llm_call_log 写一行；不落 prompt / 回复原文 / key；
  按 LLM_PRICE_JSON 估价（{"model":{"in":元/token,"out":元/token}}），没配价目成本记 0。
- 日志：只输出 provider/model/purpose/latency_ms/ok/error_code，不打 key、不打 prompt。
- 安全：错误信息里不打印 API Key。

mock 模式（LLM_PROVIDER=mock，测试用，不联网）：
    · LLM_MOCK_MODE=ok（默认）：complete_json 按 meta 返回确定性 JSON
        - meta["candidates"]：前 3 个做 top，第 4 个做 explore
        - meta["fallback"]：原样返回（suggest-tags 用）
        - meta["items"]：返回 {"items": ..., "scene": ...}（vision 用）
    · LLM_MOCK_MODE=bad_json：抛 LLMError(error_code="bad_json")
    · LLM_MOCK_MODE=timeout：抛 LLMError(error_code="timeout")（可重试 1 次）
    · LLM_MOCK_MODE=bad_ids：返回候选外 dish_id（验证上层校验 → 回退规则）
"""

from __future__ import annotations

import collections
import json
import socket
import threading
import time
import urllib.error
import urllib.request
from typing import Any

from . import settings


class LLMError(Exception):
    """模型调用/解析失败的统一异常（上层据此降级）。"""

    def __init__(self, message: str, error_code: str = "llm_error", retryable: bool = False):
        super().__init__(message)
        self.error_code = error_code
        self.retryable = retryable


# ----- 进程内限流 + 并发计数（单进程 uvicorn；不做分布式限流） -----
_RATE_LOCK = threading.Lock()
_CALL_WINDOW: "collections.deque[float]" = collections.deque()
_IN_FLIGHT = 0
RETRY_DELAY_SECONDS = 0.5


def reset_governance_state() -> None:
    """清空限流窗口与并发计数（仅测试用）。"""
    global _IN_FLIGHT
    with _RATE_LOCK:
        _CALL_WINDOW.clear()
        _IN_FLIGHT = 0


def _acquire_slot(limit_per_min: int, max_concurrency: int) -> None:
    global _IN_FLIGHT
    with _RATE_LOCK:
        now = time.monotonic()
        while _CALL_WINDOW and now - _CALL_WINDOW[0] >= 60.0:
            _CALL_WINDOW.popleft()
        if limit_per_min > 0 and len(_CALL_WINDOW) >= limit_per_min:
            raise LLMError("模型调用受限流，请稍后再试", error_code="rate_limited")
        if max_concurrency > 0 and _IN_FLIGHT >= max_concurrency:
            raise LLMError("模型调用受限流（并发已满），请稍后再试", error_code="rate_limited")
        _CALL_WINDOW.append(now)
        _IN_FLIGHT += 1


def _release_slot() -> None:
    global _IN_FLIGHT
    with _RATE_LOCK:
        _IN_FLIGHT = max(0, _IN_FLIGHT - 1)


# ----- 用量、成本与日志 -----
def _estimate_cost(model: str | None, prompt_tokens: int | None, completion_tokens: int | None, cfg: dict) -> float:
    raw = cfg.get("price_json") or ""
    if not model or not raw:
        return 0.0
    try:
        table = json.loads(raw)
        price = table.get(model) or {}
        cost = (prompt_tokens or 0) * float(price.get("in", 0)) + (completion_tokens or 0) * float(price.get("out", 0))
        return round(cost, 6)
    except Exception:
        return 0.0


def _log_call(
    *,
    provider: str | None,
    model: str | None,
    purpose: str,
    ok: bool,
    error_code: str | None,
    prompt_tokens: int | None,
    completion_tokens: int | None,
    latency_ms: int | None,
    estimated_cost: float,
) -> None:
    """写 llm_call_log；失败不影响主流程（只记元信息，不记 prompt/回复/key）。"""
    try:
        from .auth import current_user_id

        uid = current_user_id.get()
    except Exception:
        uid = None
    try:
        from . import db

        with db.cursor(commit=True) as cur:
            cur.execute(
                "INSERT INTO llm_call_log (user_id, provider, model, purpose, ok, error_code, "
                "prompt_tokens, completion_tokens, latency_ms, estimated_cost) "
                "VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s)",
                (
                    uid,
                    (provider or "")[:20] or None,
                    (model or "")[:60] or None,
                    (purpose or "chat")[:20],
                    1 if ok else 0,
                    (error_code or None)[:40] if error_code else None,
                    prompt_tokens,
                    completion_tokens,
                    int(latency_ms) if latency_ms is not None else None,
                    estimated_cost,
                ),
            )
    except Exception as exc:  # 日志失败不影响业务
        print(f"[llm] 写 llm_call_log 失败: {exc}")


# ----- HTTP 调用与解析 -----
def _strip_json_fence(text: str) -> str:
    """去掉模型常见的 ```json ... ``` 围栏，并截取首尾大括号之间的内容。"""
    t = (text or "").strip()
    if t.startswith("```"):
        lines = t.splitlines()
        if lines:
            lines = lines[1:]  # 去掉 ``` 或 ```json 这一行
        if lines and lines[-1].strip().startswith("```"):
            lines = lines[:-1]
        t = "\n".join(lines).strip()
    start = t.find("{")
    end = t.rfind("}")
    if start >= 0 and end > start:
        t = t[start : end + 1]
    return t


def _parse_json_content(content: str) -> dict:
    cleaned = _strip_json_fence(content)
    try:
        data = json.loads(cleaned)
    except Exception:
        raise LLMError(f"模型返回的不是合法 JSON：{cleaned[:120]}", error_code="bad_json") from None
    if not isinstance(data, dict):
        raise LLMError("模型返回的 JSON 不是对象", error_code="bad_json")
    return data


def _post_json(url: str, payload: dict, headers: dict, timeout: float) -> tuple[dict, int]:
    """POST JSON 并解析响应，返回 (data, 单次耗时 ms)；失败抛带 error_code 的 LLMError。"""
    body = json.dumps(payload, ensure_ascii=False).encode("utf-8")
    req = urllib.request.Request(url, data=body, headers=headers, method="POST")
    t0 = time.monotonic()
    try:
        with urllib.request.urlopen(req, timeout=timeout) as resp:
            raw = resp.read().decode("utf-8", errors="replace")
    except urllib.error.HTTPError as exc:
        snippet = ""
        try:
            snippet = exc.read().decode("utf-8", errors="replace")[:200]
        except Exception:
            pass
        msg = f"模型接口返回 HTTP {exc.code}"
        if snippet:
            msg += f"：{snippet}"
        raise LLMError(
            msg,
            error_code=f"http_{exc.code}",
            retryable=(exc.code == 429 or 500 <= exc.code <= 599),
        ) from None
    except (socket.timeout, TimeoutError):
        raise LLMError("模型请求超时", error_code="timeout", retryable=True) from None
    except urllib.error.URLError as exc:
        reason = getattr(exc, "reason", exc)
        if isinstance(reason, (socket.timeout, TimeoutError)):
            raise LLMError("模型请求超时", error_code="timeout", retryable=True) from None
        raise LLMError(f"无法连接模型服务：{reason}", error_code="connection_error", retryable=True) from None
    except OSError as exc:
        raise LLMError(f"模型请求失败：{exc}", error_code="connection_error", retryable=True) from None
    latency_ms = int((time.monotonic() - t0) * 1000)
    try:
        data = json.loads(raw)
    except Exception:
        raise LLMError("模型返回格式异常（非 JSON 响应）", error_code="bad_response") from None
    if not isinstance(data, dict):
        raise LLMError("模型返回格式异常（不是 JSON 对象）", error_code="bad_response")
    return data, latency_ms


def _extract_content(data: dict) -> str:
    try:
        content = data["choices"][0]["message"]["content"]
    except Exception:
        raise LLMError("模型返回格式异常（缺少 choices[0].message.content）", error_code="bad_response") from None
    if not isinstance(content, str) or not content.strip():
        raise LLMError("模型返回内容为空", error_code="bad_response")
    return content.strip()


def _extract_usage(data: dict) -> tuple[int | None, int | None]:
    usage = data.get("usage") if isinstance(data, dict) else None
    if not isinstance(usage, dict):
        return None, None

    def as_int(x):
        if isinstance(x, bool) or not isinstance(x, (int, float)):
            return None
        return int(x)

    return as_int(usage.get("prompt_tokens")), as_int(usage.get("completion_tokens"))


def _mock_usage(meta: dict[str, Any] | None) -> tuple[int, int]:
    if isinstance(meta, dict) and isinstance(meta.get("usage"), dict):
        u = meta["usage"]
        return int(u.get("prompt_tokens") or 0), int(u.get("completion_tokens") or 0)
    return 120, 60


def _mock_json(meta: dict[str, Any] | None, mode: str) -> dict:
    """mock 模式下的确定性返回。"""
    if mode == "bad_json":
        raise LLMError("模型返回的不是合法 JSON（mock: bad_json）", error_code="bad_json")
    if mode == "timeout":
        raise LLMError("模型请求超时（mock: timeout）", error_code="timeout", retryable=True)
    if mode == "bad_ids":
        # 模拟模型编造了候选外的 dish_id（用于验证上层校验 → 回退规则）
        return {"top": [{"dish_id": 999999, "reason": "候选外的菜"}], "explore": None, "reply": "bad ids"}
    m = meta or {}
    if "candidates" in m:
        cands = m.get("candidates") or []
        top: list[dict[str, Any]] = []
        for c in cands[:3]:
            dish = c.get("dish") or {}
            top.append({"dish_id": c.get("id"), "reason": f"mock 推荐：{dish.get('name', '')}"})
        explore = None
        if len(cands) >= 4:
            c4 = cands[3]
            d4 = c4.get("dish") or {}
            explore = {"dish_id": c4.get("id"), "reason": f"mock 惊喜：{d4.get('name', '')}"}
        return {
            "top": top,
            "explore": explore,
            "reply": "mock 回复：已根据你的描述从候选里挑了 3+1",
        }
    if "fallback" in m:
        return m["fallback"]
    if "items" in m:
        return {"items": m["items"], "scene": m.get("scene", "mock 场景")}
    return {"ok": True}


def _governed_call(
    messages: list[dict[str, Any]],
    *,
    timeout: float = 20,
    purpose: str = "chat",
    model: str | None = None,
    base_url: str | None = None,
    api_key: str | None = None,
    provider: str | None = None,
    expect_json: bool = False,
    meta: dict[str, Any] | None = None,
) -> dict:
    """统一的受治理调用：配置校验 → 限流/并发 → 尝试(1+重试) → 解析 → 记 llm_call_log。"""
    cfg = settings.get_llm_runtime()
    prov = (provider or cfg["provider"] or "deepseek").lower()
    use_model = model if model is not None else cfg["model"]
    purpose = purpose or "chat"
    start = time.monotonic()
    acquired = False
    prompt_tokens: int | None = None
    completion_tokens: int | None = None

    try:
        # 1) 配置校验（mock 直接通过）
        if prov == "mock":
            use_base = ""
            use_key = ""
            mode = cfg.get("mock_mode") or "ok"
        else:
            use_key = api_key if api_key is not None else cfg["api_key"]
            use_base = ((base_url if base_url is not None else cfg["base_url"]) or "").rstrip("/")
            mode = "ok"
            if not use_base:
                raise LLMError("未配置模型服务地址（base_url）", error_code="not_configured")
            if not use_model:
                raise LLMError("未配置模型名（model）", error_code="not_configured")
            if not use_key and prov != "ollama":
                raise LLMError("未配置 API Key，请先在设置页填写", error_code="not_configured")

        # 2) 限流 + 并发（超限立即抛错，不排队）
        rate_limit = int(cfg.get("rate_limit_per_min") or 0)
        max_conc = int(cfg.get("max_concurrency") or 0)
        _acquire_slot(rate_limit, max_conc)
        acquired = True

        # 3) 尝试 1 + 重试（仅对可重试错误）
        max_retries = max(0, int(cfg.get("max_retries") or 0))
        attempts = 1 + max_retries
        content_result: str | None = None
        data_result: Any = None
        for attempt in range(attempts):
            try:
                if prov == "mock":
                    usage_pt, usage_ct = _mock_usage(meta)
                    if purpose == "test" or not expect_json:
                        content = "ok"
                        parsed: Any = content
                    else:
                        if mode == "bad_json":
                            raise LLMError("模型返回的不是合法 JSON（mock: bad_json）", error_code="bad_json")
                        if mode == "timeout":
                            raise LLMError("模型请求超时（mock: timeout）", error_code="timeout", retryable=True)
                        parsed = _mock_json(meta, mode)
                        content = json.dumps(parsed, ensure_ascii=False)
                    prompt_tokens, completion_tokens = usage_pt, usage_ct
                    content_result, data_result = content, parsed
                    break

                url = use_base + "/chat/completions"
                payload = {"model": use_model, "messages": messages, "temperature": 0.3}
                headers = {"Content-Type": "application/json"}
                if use_key:
                    headers["Authorization"] = f"Bearer {use_key}"
                resp_data, _post_latency = _post_json(url, payload, headers, timeout)
                pt, ct = _extract_usage(resp_data)
                # 先记 tokens 再解析：即使后续 JSON 解析失败，日志也能反映真实消耗与成本
                prompt_tokens, completion_tokens = pt, ct
                content = _extract_content(resp_data)
                parsed = _parse_json_content(content) if expect_json else content
                content_result, data_result = content, parsed
                break
            except LLMError as exc:
                if exc.retryable and attempt < attempts - 1:
                    time.sleep(RETRY_DELAY_SECONDS)
                    continue
                raise

        if content_result is None:
            raise LLMError("模型调用失败", error_code="llm_error")

        latency_ms = int((time.monotonic() - start) * 1000)
        cost = _estimate_cost(use_model, prompt_tokens, completion_tokens, cfg)
        _log_call(
            provider=prov,
            model=use_model,
            purpose=purpose,
            ok=True,
            error_code=None,
            prompt_tokens=prompt_tokens,
            completion_tokens=completion_tokens,
            latency_ms=latency_ms,
            estimated_cost=cost,
        )
        return {
            "content": content_result,
            "data": data_result,
            "usage": {"prompt_tokens": prompt_tokens, "completion_tokens": completion_tokens},
            "latency_ms": latency_ms,
            "model": use_model,
            "provider": prov,
        }
    except LLMError as exc:
        latency_ms = int((time.monotonic() - start) * 1000)
        cost = _estimate_cost(use_model, prompt_tokens, completion_tokens, cfg)
        _log_call(
            provider=prov,
            model=use_model,
            purpose=purpose,
            ok=False,
            error_code=exc.error_code or "llm_error",
            prompt_tokens=prompt_tokens,
            completion_tokens=completion_tokens,
            latency_ms=latency_ms,
            estimated_cost=cost,
        )
        raise
    except Exception as exc:  # 兜底：统一异常类型并记失败日志
        latency_ms = int((time.monotonic() - start) * 1000)
        _log_call(
            provider=prov,
            model=use_model,
            purpose=purpose,
            ok=False,
            error_code="unexpected",
            prompt_tokens=None,
            completion_tokens=None,
            latency_ms=latency_ms,
            estimated_cost=0.0,
        )
        raise LLMError(f"模型调用异常：{exc}", error_code="unexpected") from None
    finally:
        if acquired:
            _release_slot()


def chat(
    messages: list[dict[str, Any]],
    timeout: float = 20,
    model: str | None = None,
    base_url: str | None = None,
    api_key: str | None = None,
    provider: str | None = None,
    purpose: str = "chat",
) -> str:
    """调用 OpenAI 兼容的 /chat/completions，返回文本内容；失败抛 LLMError。"""
    res = _governed_call(
        messages,
        timeout=timeout,
        purpose=purpose,
        model=model,
        base_url=base_url,
        api_key=api_key,
        provider=provider,
        expect_json=False,
    )
    return res["content"]


def complete_json(
    system: str,
    user: str,
    meta: dict[str, Any] | None = None,
    purpose: str = "chat",
    timeout: float = 20,
) -> dict:
    """调模型并解析 JSON 对象；任何失败（超时/HTTP/坏 JSON/非 dict）都抛 LLMError。"""
    res = _governed_call(
        [
            {"role": "system", "content": system},
            {"role": "user", "content": user},
        ],
        timeout=timeout,
        purpose=purpose,
        expect_json=True,
        meta=meta,
    )
    return res["data"]


def complete_vision_json(
    system: str,
    user_text: str,
    image_data_uri: str,
    meta: dict[str, Any] | None = None,
    purpose: str = "vision",
    timeout: float = 30,
) -> dict:
    """视觉多模态调用：OpenAI-compatible 的 image_url data URI，返回解析后的 JSON 对象。

    默认复用 LLM_* 的 provider/base_url/api_key；若配置了 VISION_* 则优先用 VISION_*。
    统一走 _governed_call（超时/重试/限流/并发/用量日志），mock 模式按 meta 返回。
    """
    cfg = settings.get_llm_runtime()
    text_provider = (cfg.get("provider") or "").lower()
    provider = (cfg.get("vision_provider") or text_provider).lower()
    if provider == text_provider:
        model = cfg.get("vision_model") or cfg.get("model")
        base_url = cfg.get("vision_base_url") or cfg.get("base_url")
        api_key = cfg.get("vision_api_key") or cfg.get("api_key")
    else:
        # 文本/视觉用不同 Provider：不回退文本 Key，避免把云端 Key 发给本地或别的服务
        preset = settings.PRESETS.get(provider, {})
        model = cfg.get("vision_model") or ""
        base_url = cfg.get("vision_base_url") or preset.get("base_url", "")
        api_key = cfg.get("vision_api_key") or ""
    messages = [
        {"role": "system", "content": system},
        {
            "role": "user",
            "content": [
                {"type": "text", "text": user_text},
                {"type": "image_url", "image_url": {"url": image_data_uri}},
            ],
        },
    ]
    res = _governed_call(
        messages,
        timeout=timeout,
        purpose=purpose,
        model=model,
        base_url=base_url,
        api_key=api_key,
        provider=provider,
        expect_json=True,
        meta=meta,
    )
    return res["data"]
