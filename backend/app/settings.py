"""模型设置读写：backend/.env 中的 LLM_* / VISION_* 配置（脱敏返回）。

约定（docs/02-规划与手册/33-V3需求与设计规划.md §4.2、docs/02-规划与手册/34-V3执行手册.md §2.2）：
- .env 一行一条 KEY=VALUE；本模块只改自己关心的键，保留其他行与注释；UTF-8 无 BOM。
- GET 的返回结构里**永不出现 api_key 字面量**，只给 api_key_set: bool。
- 运行时解析（get_llm_runtime）：环境变量优先于 .env（测试用 LLM_PROVIDER=mock 不改项目 .env），
  而设置页的 GET 以 .env 文件为准（用户看到的是自己保存的配置）。
"""

from __future__ import annotations

import os
from pathlib import Path

BACKEND_DIR = Path(__file__).resolve().parent.parent  # .../backend
ENV_FILE = BACKEND_DIR / ".env"

# provider 预设（PUT 只传 provider 时用它们填默认 base_url / model；用户手填可覆盖）
PRESETS: dict[str, dict[str, str]] = {
    "deepseek": {"base_url": "https://api.deepseek.com/v1", "model": "deepseek-chat"},
    "kimi": {"base_url": "https://api.moonshot.cn/v1", "model": "moonshot-v1-8k"},
    "openai": {"base_url": "https://api.openai.com/v1", "model": "gpt-4o-mini"},
    "ollama": {"base_url": "http://127.0.0.1:11434/v1", "model": "qwen2.5:7b-instruct"},
    "custom": {"base_url": "", "model": ""},
}

# 对外字段 -> .env 键
FIELD_TO_KEY: dict[str, str] = {
    "provider": "LLM_PROVIDER",
    "base_url": "LLM_BASE_URL",
    "api_key": "LLM_API_KEY",
    "model": "LLM_MODEL",
    "vision_provider": "VISION_PROVIDER",
    "vision_model": "VISION_MODEL",
    "vision_base_url": "VISION_BASE_URL",
    "vision_api_key": "VISION_API_KEY",
}

# 运行时用的环境变量键（与 .env 键同名）
RUNTIME_KEYS = (
    "LLM_PROVIDER",
    "LLM_BASE_URL",
    "LLM_API_KEY",
    "LLM_MODEL",
    "LLM_MOCK_MODE",
    "VISION_PROVIDER",
    "VISION_MODEL",
    "VISION_BASE_URL",
    "VISION_API_KEY",
    "LLM_MAX_RETRIES",
    "LLM_RATE_LIMIT_PER_MIN",
    "LLM_MAX_CONCURRENCY",
    "LLM_PRICE_JSON",
)


def _clean(value: object) -> str:
    """去掉首尾空白与换行，避免写坏 .env 的一行一条结构。"""
    if value is None:
        return ""
    return str(value).replace("\r", "").replace("\n", "").strip()


def _read_file() -> dict[str, str]:
    """读取 backend/.env → {KEY: VALUE}（忽略空行与 # 注释，去掉成对引号）。"""
    values: dict[str, str] = {}
    if not ENV_FILE.exists():
        return values
    for raw in ENV_FILE.read_text(encoding="utf-8-sig").splitlines():
        line = raw.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        key, _, val = line.partition("=")
        key = key.strip()
        val = val.strip()
        if len(val) >= 2 and val[0] == val[-1] and val[0] in ('"', "'"):
            val = val[1:-1]
        values[key] = val
    return values


def _write_updates(updates: dict[str, str]) -> None:
    """只改 updates 里的键，保留 .env 其余行、注释与顺序；不存在的键追加到末尾。"""
    lines: list[str] = []
    if ENV_FILE.exists():
        lines = ENV_FILE.read_text(encoding="utf-8-sig").splitlines()

    pending = dict(updates)
    out: list[str] = []
    for raw in lines:
        stripped = raw.strip()
        if stripped and not stripped.startswith("#") and "=" in stripped:
            key = stripped.partition("=")[0].strip()
            if key in pending:
                out.append(f"{key}={_clean(pending.pop(key))}")
                continue
        out.append(raw)
    for key, val in pending.items():
        out.append(f"{key}={_clean(val)}")

    text = "\n".join(out)
    if not text.endswith("\n"):
        text += "\n"
    ENV_FILE.write_text(text, encoding="utf-8", newline="\n")


def get_llm_settings() -> dict:
    """设置页 GET：以 .env 文件为准，api_key 只回 bool，绝不回显字面量。"""
    f = _read_file()
    provider = _clean(f.get("LLM_PROVIDER")) or "deepseek"
    preset = PRESETS.get(provider, {})
    return {
        "provider": provider,
        "base_url": _clean(f.get("LLM_BASE_URL")) or preset.get("base_url", ""),
        "model": _clean(f.get("LLM_MODEL")) or preset.get("model", ""),
        "api_key_set": bool(_clean(f.get("LLM_API_KEY"))),
        "vision_provider": _clean(f.get("VISION_PROVIDER")),
        "vision_model": _clean(f.get("VISION_MODEL")),
        "vision_base_url": _clean(f.get("VISION_BASE_URL")),
        "vision_api_key_set": bool(_clean(f.get("VISION_API_KEY"))),
    }


def update_llm_settings(patch: dict) -> dict:
    """设置页 PUT：只改传入的键。

    - 传 provider 且未同时传 base_url / model 时，用该 provider 的预设补齐（custom 保留原值）。
    - 传 api_key：非空=设置新 key；空字符串=清空 key；不传=保留原 key。
    - 校验失败抛 ValueError（由路由转 422）。
    """
    updates: dict[str, str] = {}
    allowed = {k for k, v in patch.items() if k in FIELD_TO_KEY and v is not None}
    if not allowed:
        return get_llm_settings()

    if "provider" in allowed:
        prov = _clean(patch.get("provider")).lower()
        if prov not in PRESETS:
            raise ValueError(f"不支持的 provider「{prov}」，可选：{', '.join(PRESETS)}")
        updates["LLM_PROVIDER"] = prov
        if prov != "custom":
            if "base_url" not in allowed or not _clean(patch.get("base_url")):
                updates["LLM_BASE_URL"] = PRESETS[prov]["base_url"]
            if "model" not in allowed or not _clean(patch.get("model")):
                updates["LLM_MODEL"] = PRESETS[prov]["model"]
    if "vision_provider" in allowed:
        vp = _clean(patch.get("vision_provider")).lower()
        if vp and vp not in PRESETS:
            raise ValueError(f"不支持的 vision_provider「{vp}」，可选空（复用文本）或：{', '.join(PRESETS)}")
        updates["VISION_PROVIDER"] = vp

    for field in ("base_url", "model", "api_key", "vision_model", "vision_base_url", "vision_api_key"):
        if field in allowed and field not in ("provider",):
            # provider 场景下上面已处理过默认值；这里只在用户显式传入时覆盖
            if field == "base_url" and "LLM_BASE_URL" in updates and not _clean(patch.get(field)):
                continue
            if field == "model" and "LLM_MODEL" in updates and not _clean(patch.get(field)):
                continue
            updates[FIELD_TO_KEY[field]] = _clean(patch.get(field))

    _write_updates(updates)
    return get_llm_settings()


def get_llm_runtime() -> dict:
    """运行时配置（含 key 本体，只在后端内部使用，绝不直接返回给客户端）。

    优先级：环境变量（非空） > backend/.env > 默认值。
    """
    f = _read_file()

    def pick(env_name: str, default: str = "") -> str:
        env_val = os.environ.get(env_name)
        if env_val is not None and env_val != "":
            return env_val
        val = _clean(f.get(env_name))
        return val if val else default

    provider = pick("LLM_PROVIDER", "deepseek").lower()
    preset = PRESETS.get(provider, {})
    if provider == "mock":
        # mock 不是真实 provider：base/model 沿用 .env 里保存的（默认 deepseek 预设），仅用于展示 model 名
        default_base = _clean(f.get("LLM_BASE_URL")) or PRESETS["deepseek"]["base_url"]
        default_model = _clean(f.get("LLM_MODEL")) or PRESETS["deepseek"]["model"]
    else:
        default_base = preset.get("base_url", "")
        default_model = preset.get("model", "")
    def pick_int(env_name: str, default: int) -> int:
        raw = pick(env_name, str(default))
        try:
            return int(raw)
        except Exception:
            return default

    return {
        "provider": provider,
        "base_url": pick("LLM_BASE_URL", default_base),
        "api_key": pick("LLM_API_KEY", ""),
        "model": pick("LLM_MODEL", default_model),
        "mock_mode": pick("LLM_MOCK_MODE", "ok").lower(),
        "vision_provider": pick("VISION_PROVIDER", "").lower(),
        "vision_model": pick("VISION_MODEL", ""),
        "vision_base_url": pick("VISION_BASE_URL", ""),
        "vision_api_key": pick("VISION_API_KEY", ""),
        # M3-e 调用治理参数（部署级；可用环境变量/.env 覆盖）
        "max_retries": max(0, pick_int("LLM_MAX_RETRIES", 1)),
        "rate_limit_per_min": max(0, pick_int("LLM_RATE_LIMIT_PER_MIN", 30)),
        "max_concurrency": max(0, pick_int("LLM_MAX_CONCURRENCY", 2)),
        "price_json": pick("LLM_PRICE_JSON", ""),
    }
