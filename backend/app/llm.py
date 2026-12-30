"""LLM 调用（OpenAI-compatible，标准库 urllib，不新增第三方依赖）。

- chat(messages, timeout=20, ...) -> str：POST {base_url}/chat/completions
- complete_json(system, user, meta=None) -> dict：chat + 去 ```json 围栏 + json.loads
- mock 模式（LLM_PROVIDER=mock，测试用，不联网）：
    · LLM_MOCK_MODE=ok（默认）：complete_json 按 meta 返回确定性 JSON
        - meta["candidates"]：前 3 个做 top，第 4 个做 explore
        - meta["fallback"]：原样返回（suggest-tags 用）
        - meta["items"]：返回 {"items": ..., "scene": ...}（vision 用）
    · LLM_MOCK_MODE=bad_json：抛出 LLMError（模拟解析失败 → 调用方回退规则）
    · LLM_MOCK_MODE=timeout：抛出 LLMError（模拟超时）

安全：错误信息里不打印 API Key；日志不落 key。
"""

from __future__ import annotations

import json
import socket
import urllib.error
import urllib.request
from typing import Any

from . import settings


class LLMError(Exception):
    """模型调用/解析失败的统一异常（上层据此降级）。"""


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


def chat(
    messages: list[dict[str, Any]],
    timeout: float = 20,
    model: str | None = None,
    base_url: str | None = None,
    api_key: str | None = None,
    provider: str | None = None,
) -> str:
    """调用 OpenAI 兼容的 /chat/completions，返回文本内容；失败抛 LLMError。"""
    cfg = settings.get_llm_runtime()
    prov = (provider or cfg["provider"] or "deepseek").lower()
    if prov == "mock":
        return "ok"

    use_key = api_key if api_key is not None else cfg["api_key"]
    use_base = (base_url if base_url is not None else cfg["base_url"]) or ""
    use_model = model if model is not None else cfg["model"]
    use_base = use_base.rstrip("/")

    if not use_base:
        raise LLMError("未配置模型服务地址（base_url）")
    if not use_model:
        raise LLMError("未配置模型名（model）")
    if not use_key and prov != "ollama":
        raise LLMError("未配置 API Key，请先在设置页填写")

    url = use_base + "/chat/completions"
    body = json.dumps(
        {"model": use_model, "messages": messages, "temperature": 0.3},
        ensure_ascii=False,
    ).encode("utf-8")
    headers = {"Content-Type": "application/json"}
    if use_key:
        headers["Authorization"] = f"Bearer {use_key}"
    req = urllib.request.Request(url, data=body, headers=headers, method="POST")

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
        raise LLMError(msg) from None
    except (socket.timeout, TimeoutError):
        raise LLMError("模型请求超时") from None
    except urllib.error.URLError as exc:
        reason = getattr(exc, "reason", exc)
        if isinstance(reason, (socket.timeout, TimeoutError)):
            raise LLMError("模型请求超时") from None
        raise LLMError(f"无法连接模型服务：{reason}") from None
    except OSError as exc:
        raise LLMError(f"模型请求失败：{exc}") from None

    try:
        data = json.loads(raw)
        content = data["choices"][0]["message"]["content"]
    except Exception:
        raise LLMError("模型返回格式异常（缺少 choices[0].message.content）") from None
    if not isinstance(content, str) or not content.strip():
        raise LLMError("模型返回内容为空")
    return content.strip()


def _mock_json(meta: dict[str, Any] | None, mode: str) -> dict:
    """mock 模式下的确定性返回。"""
    if mode == "bad_json":
        raise LLMError("模型返回的不是合法 JSON（mock: bad_json）")
    if mode == "timeout":
        raise LLMError("模型请求超时（mock: timeout）")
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


def complete_json(system: str, user: str, meta: dict[str, Any] | None = None) -> dict:
    """调模型并解析 JSON 对象；任何失败（超时/HTTP/坏 JSON/非 dict）都抛 LLMError。"""
    cfg = settings.get_llm_runtime()
    if (cfg["provider"] or "").lower() == "mock":
        return _mock_json(meta, cfg.get("mock_mode") or "ok")

    text = chat(
        [
            {"role": "system", "content": system},
            {"role": "user", "content": user},
        ],
        timeout=20,
    )
    cleaned = _strip_json_fence(text)
    try:
        data = json.loads(cleaned)
    except Exception:
        raise LLMError(f"模型返回的不是合法 JSON：{cleaned[:120]}") from None
    if not isinstance(data, dict):
        raise LLMError("模型返回的 JSON 不是对象")
    return data
