"""模型设置读写（V4.1 按身份隔离 + V4.2 默认本地 Ollama）。

存储规则：
- 登录用户：整套文本/视觉模型配置 + API Key 存在 `user_private_settings`（账号隐私信息，
  仅本人读写；API 响应永不回显 Key 字面量，只给 api_key_set / vision_api_key_set）。
- 未登录（匿名）：配置只放服务端进程内存（按 X-Anon-Id 分桶，30 分钟无操作自动清理），
  不写 backend/.env、不写数据库；服务重启即清空。可用 DELETE /api/settings/llm/temp 立即清。
- 用户未接入 API Key 时默认使用本地 Ollama（无需 Key）；本地不可用时由对话层回退规则引擎并提示接入 Key。
- 匿名无任何临时配置时读取 backend/.env 的部署默认配置（当前默认本地 Ollama、空 Key）。

兼容约定：
- .env 一行一条 KEY=VALUE；只改自己关心的键；GET 永不返回 api_key 字面量。
- 运行时解析（get_llm_runtime）：显式环境变量（测试 LLM_PROVIDER=mock 等）优先；
  否则按「登录用户私有配置 → 匿名临时内存 → .env 部署默认」解析。
"""

from __future__ import annotations

import os
import threading
import time
from pathlib import Path

from . import db
from .auth import current_anon_id, current_user_id, sanitize_anon_id

BACKEND_DIR = Path(__file__).resolve().parent.parent  # .../backend
ENV_FILE = BACKEND_DIR / ".env"

# 匿名临时配置：默认 30 分钟（可用环境变量覆盖，测试用短 TTL）
ANON_TTL_DEFAULT_SECONDS = 30 * 60
ANON_TTL_ENV = "LLM_ANON_KEY_TTL_SECONDS"

# 默认 Provider：用户未接入 Key 时走本地 Ollama（无需 Key）
DEFAULT_PROVIDER = "ollama"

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

CONFIG_FIELDS = (
    "provider",
    "base_url",
    "model",
    "api_key",
    "vision_provider",
    "vision_model",
    "vision_base_url",
    "vision_api_key",
)

# 匿名临时内存桶：bucket -> {"cfg": dict, "expires_at": monotonic}
_ANON_LOCK = threading.Lock()
_ANON_STORE: dict[str, dict] = {}


def _clean(value: object) -> str:
    """去掉首尾空白与换行，避免写坏 .env 的一行一条结构 / 非法换行进入配置。"""
    if value is None:
        return ""
    return str(value).replace("\r", "").replace("\n", "").strip()


def _anon_ttl() -> int:
    raw = os.environ.get(ANON_TTL_ENV, "")
    try:
        val = int(raw) if raw else ANON_TTL_DEFAULT_SECONDS
    except Exception:
        val = ANON_TTL_DEFAULT_SECONDS
    return max(1, val)


def _anon_bucket() -> str:
    """匿名客户端 id（X-Anon-Id）；无头调用（旧测试/命令行）共用 __default__ 桶。"""
    return current_anon_id.get() or "__default__"


def _prune_anon_locked(now: float) -> None:
    for key in list(_ANON_STORE.keys()):
        if _ANON_STORE[key]["expires_at"] <= now:
            del _ANON_STORE[key]


def _anon_get() -> dict | None:
    now = time.monotonic()
    with _ANON_LOCK:
        _prune_anon_locked(now)
        item = _ANON_STORE.get(_anon_bucket())
        if item is None:
            return None
        return {
            "cfg": dict(item["cfg"]),
            "expires_at": item["expires_at"],
            "expires_in": max(0, int(item["expires_at"] - now)),
        }


def _anon_set(cfg: dict) -> None:
    now = time.monotonic()
    expires_at = now + _anon_ttl()
    with _ANON_LOCK:
        _prune_anon_locked(now)
        _ANON_STORE[_anon_bucket()] = {"cfg": dict(cfg), "expires_at": expires_at}


def _file_config() -> dict:
    """读取 backend/.env 的完整模型配置（内部使用，可能含 key 字面量）。"""
    f = _read_file()
    provider = _clean(f.get("LLM_PROVIDER")) or DEFAULT_PROVIDER
    preset = PRESETS.get(provider, {})
    return {
        "provider": provider,
        "base_url": _clean(f.get("LLM_BASE_URL")) or preset.get("base_url", ""),
        "model": _clean(f.get("LLM_MODEL")) or preset.get("model", ""),
        "api_key": _clean(f.get("LLM_API_KEY")),
        "vision_provider": _clean(f.get("VISION_PROVIDER")),
        "vision_model": _clean(f.get("VISION_MODEL")),
        "vision_base_url": _clean(f.get("VISION_BASE_URL")),
        "vision_api_key": _clean(f.get("VISION_API_KEY")),
    }


def _preset_config(provider: str = DEFAULT_PROVIDER) -> dict:
    prov = provider if provider in PRESETS else DEFAULT_PROVIDER
    preset = PRESETS.get(prov, {})
    return {
        "provider": prov,
        "base_url": preset.get("base_url", ""),
        "model": preset.get("model", ""),
        "api_key": "",
        "vision_provider": "",
        "vision_model": "",
        "vision_base_url": "",
        "vision_api_key": "",
    }


def _row_to_cfg(row: dict) -> dict:
    return {
        "provider": _clean(row.get("llm_provider")) or DEFAULT_PROVIDER,
        "base_url": _clean(row.get("llm_base_url")),
        "model": _clean(row.get("llm_model")),
        "api_key": _clean(row.get("llm_api_key")),
        "vision_provider": _clean(row.get("vision_provider")),
        "vision_model": _clean(row.get("vision_model")),
        "vision_base_url": _clean(row.get("vision_base_url")),
        "vision_api_key": _clean(row.get("vision_api_key")),
    }


def _get_user_cfg(user_id: int) -> dict | None:
    with db.cursor() as cur:
        cur.execute(
            "SELECT llm_provider, llm_base_url, llm_model, llm_api_key, "
            "vision_provider, vision_model, vision_base_url, vision_api_key "
            "FROM user_private_settings WHERE user_id = %s",
            (user_id,),
        )
        row = cur.fetchone()
    return _row_to_cfg(row) if row else None


def _save_user_cfg(user_id: int, cfg: dict) -> None:
    with db.cursor(commit=True) as cur:
        cur.execute(
            "INSERT INTO user_private_settings "
            "(user_id, llm_provider, llm_base_url, llm_model, llm_api_key, "
            "vision_provider, vision_model, vision_base_url, vision_api_key) "
            "VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s) "
            "ON DUPLICATE KEY UPDATE "
            "llm_provider = VALUES(llm_provider), llm_base_url = VALUES(llm_base_url), "
            "llm_model = VALUES(llm_model), llm_api_key = VALUES(llm_api_key), "
            "vision_provider = VALUES(vision_provider), vision_model = VALUES(vision_model), "
            "vision_base_url = VALUES(vision_base_url), vision_api_key = VALUES(vision_api_key)",
            (
                user_id,
                _clean(cfg.get("provider")) or DEFAULT_PROVIDER,
                _clean(cfg.get("base_url")),
                _clean(cfg.get("model")),
                _clean(cfg.get("api_key")),
                _clean(cfg.get("vision_provider")),
                _clean(cfg.get("vision_model")),
                _clean(cfg.get("vision_base_url")),
                _clean(cfg.get("vision_api_key")),
            ),
        )


def _mask_cfg(cfg: dict, scope: str, expires_in: int | None = None) -> dict:
    """设置页响应：只给 api_key_set / vision_api_key_set，绝不回显 key 字面量。"""
    out = {
        "provider": cfg.get("provider") or DEFAULT_PROVIDER,
        "base_url": cfg.get("base_url") or "",
        "model": cfg.get("model") or "",
        "api_key_set": bool(_clean(cfg.get("api_key"))),
        "vision_provider": cfg.get("vision_provider") or "",
        "vision_model": cfg.get("vision_model") or "",
        "vision_base_url": cfg.get("vision_base_url") or "",
        "vision_api_key_set": bool(_clean(cfg.get("vision_api_key"))),
        "scope": scope,
    }
    if expires_in is not None:
        out["expires_in"] = max(0, int(expires_in))
    return out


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


def _deployment_meta(out: dict, file_cfg: dict | None = None) -> dict:
    """附上部署默认配置的 provider 与“是否配了 Key”（不含 Key 字面量），供前端提示匿名兜底。"""
    cfg = file_cfg if file_cfg is not None else _file_config()
    out["deployment_provider"] = cfg.get("provider") or DEFAULT_PROVIDER
    out["deployment_key_set"] = bool(_clean(cfg.get("api_key")))
    return out


def get_llm_settings() -> dict:
    """设置页 GET：登录用户读私有表；匿名读内存临时配置；都没有才回落到 .env 展示。"""
    file_cfg = _file_config()
    uid = current_user_id.get()
    if uid is not None:
        cfg = _get_user_cfg(uid)
        if cfg is None:
            return _deployment_meta(_mask_cfg(_preset_config(DEFAULT_PROVIDER), "user"), file_cfg)
        return _deployment_meta(_mask_cfg(cfg, "user"), file_cfg)
    entry = _anon_get()
    if entry is not None:
        return _deployment_meta(_mask_cfg(entry["cfg"], "anonymous", entry["expires_in"]), file_cfg)
    return _deployment_meta(_mask_cfg(file_cfg, "default"), file_cfg)


def _apply_patch(base: dict, patch: dict, allowed: set[str]) -> dict:
    """把设置页/主页的局部补丁合并到配置上（provider 预设、key 保留/清空语义与旧版一致）。"""
    cfg = dict(base)
    old_provider = _clean(base.get("provider")).lower()
    if "provider" in allowed:
        prov = _clean(patch.get("provider")).lower()
        if prov not in PRESETS:
            raise ValueError(f"不支持的 provider「{prov}」，可选：{', '.join(PRESETS)}")
        cfg["provider"] = prov
        # 切换服务商且本次没传新 Key：清掉旧服务商的 Key，避免把 A 家 Key 发给 B 家接口
        if prov != old_provider and "api_key" not in allowed:
            cfg["api_key"] = ""
        if prov != "custom":
            if "base_url" not in allowed or not _clean(patch.get("base_url")):
                cfg["base_url"] = PRESETS[prov]["base_url"]
            if "model" not in allowed or not _clean(patch.get("model")):
                cfg["model"] = PRESETS[prov]["model"]
    if "vision_provider" in allowed:
        old_vision_provider = _clean(base.get("vision_provider")).lower()
        vp = _clean(patch.get("vision_provider")).lower()
        if vp and vp not in PRESETS:
            raise ValueError(f"不支持的 vision_provider「{vp}」，可选空（复用文本）或：{', '.join(PRESETS)}")
        cfg["vision_provider"] = vp
        if vp != old_vision_provider and "vision_api_key" not in allowed:
            cfg["vision_api_key"] = ""
    for field in ("base_url", "model", "api_key", "vision_model", "vision_base_url", "vision_api_key"):
        if field not in allowed:
            continue
        val = _clean(patch.get(field))
        if field == "base_url" and "provider" in allowed and cfg.get("provider") != "custom" and not val:
            continue
        if field == "model" and "provider" in allowed and cfg.get("provider") != "custom" and not val:
            continue
        cfg[field] = val
    return cfg


def update_llm_settings(patch: dict) -> dict:
    """设置页/主页 PUT：只改传入的键。

    - 登录用户：写入 user_private_settings（不写 .env）。
    - 匿名用户：写入进程内存临时桶（TTL 默认 30 分钟，不写 .env/数据库）。
    - 传 api_key：非空=设置新 key；空字符串=清空 key；不传=保留原 key。
    - 校验失败抛 ValueError（由路由转 422）。
    - 匿名第一次保存时从 .env 继承 provider/base/model 等选项，但**不复制部署默认 Key**。
    """
    allowed = {k for k, v in patch.items() if k in FIELD_TO_KEY and v is not None}
    if not allowed:
        return get_llm_settings()

    uid = current_user_id.get()
    if uid is not None:
        current_cfg = _get_user_cfg(uid) or _preset_config(DEFAULT_PROVIDER)
        new_cfg = _apply_patch(current_cfg, patch, allowed)
        _save_user_cfg(uid, new_cfg)
        return _deployment_meta(_mask_cfg(new_cfg, "user"))

    entry = _anon_get()
    if entry is not None:
        base = entry["cfg"]
    else:
        base = _file_config()
        base["api_key"] = ""
        base["vision_api_key"] = ""
    new_cfg = _apply_patch(base, patch, allowed)
    _anon_set(new_cfg)
    return _deployment_meta(_mask_cfg(new_cfg, "anonymous", _anon_ttl()))


def clear_anon_settings(anon_id: str | None = None) -> dict:
    """匿名「直接关闭 / 离开页面 beacon」：立即清理匿名桶的临时配置（不触碰登录用户配置/.env/数据库）。

    anon_id 为空时用当前请求头 X-Anon-Id 的桶；beacon 场景可显式传 anon_id（仅能删除临时配置）。
    """
    if anon_id is None:
        bucket = _anon_bucket()
    else:
        bucket = sanitize_anon_id(anon_id)
        if bucket is None:
            return {"ok": False, "reason": "bad_anon_id"}
    with _ANON_LOCK:
        _ANON_STORE.pop(bucket, None)
    return {"ok": True}


def extend_anon_settings() -> dict:
    """匿名「临时存 30 分钟」：把当前匿名桶的过期时间重置为 TTL。"""
    now = time.monotonic()
    ttl = _anon_ttl()
    with _ANON_LOCK:
        _prune_anon_locked(now)
        item = _ANON_STORE.get(_anon_bucket())
        if item is None:
            return {"ok": False, "reason": "no_temp", "detail": "当前没有匿名临时保存的模型配置"}
        item["expires_at"] = now + ttl
    return {"ok": True, "expires_in": ttl}


def _merge_anon_missing_into_user(user_cfg: dict, anon_cfg: dict) -> tuple[dict, bool]:
    """账号已有配置行但缺少 Key 时，用匿名临时配置补全缺失的 Key（不覆盖账号已有 Key）。

    - 账号文本 Key 为空、匿名有文本 Key：整套文本模型配置随 Key 一起采用，避免 Key 与 provider/base/model 错配。
    - 账号视觉 Key 为空、匿名有视觉 Key：同样补全视觉配置。
    - 两边都有 Key：视为账号已有配置，不做任何覆盖（保持原有「已有配置不覆盖」行为）。
    """
    merged = dict(user_cfg)
    changed = False
    if not _clean(user_cfg.get("api_key")) and _clean(anon_cfg.get("api_key")):
        for k in ("provider", "base_url", "model", "api_key"):
            v = _clean(anon_cfg.get(k))
            if k == "provider" and not v:
                v = DEFAULT_PROVIDER
            if _clean(merged.get(k)) != v:
                merged[k] = v
                changed = True
    if not _clean(user_cfg.get("vision_api_key")) and _clean(anon_cfg.get("vision_api_key")):
        for k in ("vision_provider", "vision_model", "vision_base_url", "vision_api_key"):
            v = _clean(anon_cfg.get(k))
            if _clean(merged.get(k)) != v:
                merged[k] = v
                changed = True
    return merged, changed


def claim_anon_settings(user_id: int) -> dict:
    """登录后认领：把当前匿名桶的临时配置转入该用户的私有表。

    - 账号没有配置行：整份写入并清空匿名桶（原行为）。
    - 账号已有配置但缺 Key：只补全缺失的 Key/对应配置，返回 claimed=true, merged=true
      （修复「登录后 Key 丢失」：账号曾保存过无 Key 配置行时，原逻辑直接拒绝认领）。
    - 账号已有 Key：不覆盖，保留匿名桶，返回 claimed=false/reason=already_configured。
    """
    entry = _anon_get()
    if entry is None:
        return {"claimed": False, "reason": "no_temp"}
    existing = _get_user_cfg(user_id)
    if existing is None:
        cfg = entry["cfg"]
        _save_user_cfg(user_id, cfg)
        with _ANON_LOCK:
            _ANON_STORE.pop(_anon_bucket(), None)
        return {"claimed": True, "merged": False, "settings": _deployment_meta(_mask_cfg(cfg, "user"))}
    merged, changed = _merge_anon_missing_into_user(existing, entry["cfg"])
    if not changed:
        return {"claimed": False, "reason": "already_configured"}
    _save_user_cfg(user_id, merged)
    with _ANON_LOCK:
        _ANON_STORE.pop(_anon_bucket(), None)
    return {"claimed": True, "merged": True, "settings": _deployment_meta(_mask_cfg(merged, "user"))}


def get_llm_runtime() -> dict:
    """运行时配置（含 key 本体，只在后端内部使用，绝不直接返回给客户端）。

    优先级：
    1. 进程显式环境变量（非空；测试 LLM_PROVIDER=mock / 本地冒烟用）覆盖所有来源。
    2. 登录用户：user_private_settings 私有配置；没有配置时用默认预设（空 Key），不回退到 .env 的 Key。
    3. 匿名用户：内存临时配置（30 分钟 TTL）；若临时配置没填 Key 且 provider 与部署默认一致，
       允许临时使用 .env 的部署默认 Key（不写入临时记录/数据库）。
    4. 匿名无临时配置：backend/.env 部署默认配置。
    """
    f = _read_file()
    file_cfg = _file_config()

    uid = current_user_id.get()
    scope = "default"
    cfg = file_cfg
    if uid is not None:
        scope = "user"
        try:
            row_cfg = _get_user_cfg(uid)
        except Exception:
            row_cfg = None
        cfg = row_cfg if row_cfg is not None else _preset_config(DEFAULT_PROVIDER)
    else:
        entry = _anon_get()
        if entry is not None:
            scope = "anonymous"
            cfg = dict(entry["cfg"])
            if not _clean(cfg.get("api_key")) and cfg.get("provider") == file_cfg.get("provider"):
                cfg["api_key"] = file_cfg.get("api_key") or ""
            if not _clean(cfg.get("vision_api_key")):
                eff_vision_provider = cfg.get("vision_provider") or cfg.get("provider")
                file_vision_provider = file_cfg.get("vision_provider") or file_cfg.get("provider")
                if eff_vision_provider == file_vision_provider:
                    cfg["vision_api_key"] = file_cfg.get("vision_api_key") or file_cfg.get("api_key") or ""

    def env(name: str, fallback: str = "") -> str:
        val = os.environ.get(name)
        if val is not None and val != "":
            return val
        return fallback

    provider = (env("LLM_PROVIDER", cfg.get("provider") or DEFAULT_PROVIDER) or DEFAULT_PROVIDER).lower()
    preset = PRESETS.get(provider, {})
    if provider == "mock":
        # mock 不是真实 provider：base/model 沿用当前配置或 .env 里的，仅用于展示 model 名
        default_base = cfg.get("base_url") or file_cfg.get("base_url") or PRESETS[DEFAULT_PROVIDER]["base_url"]
        default_model = cfg.get("model") or file_cfg.get("model") or PRESETS[DEFAULT_PROVIDER]["model"]
    else:
        default_base = cfg.get("base_url") or preset.get("base_url", "")
        default_model = cfg.get("model") or preset.get("model", "")

    def pick_int(env_name: str, default: int) -> int:
        raw = env(env_name, "")
        if not raw:
            raw = _clean(f.get(env_name)) or str(default)
        try:
            return int(raw)
        except Exception:
            return default

    return {
        "provider": provider,
        "base_url": env("LLM_BASE_URL", default_base),
        "api_key": env("LLM_API_KEY", _clean(cfg.get("api_key"))),
        "model": env("LLM_MODEL", default_model),
        "mock_mode": env("LLM_MOCK_MODE", _clean(f.get("LLM_MOCK_MODE")) or "ok").lower(),
        "vision_provider": env("VISION_PROVIDER", _clean(cfg.get("vision_provider")) or "").lower(),
        "vision_model": env("VISION_MODEL", _clean(cfg.get("vision_model")) or ""),
        "vision_base_url": env("VISION_BASE_URL", _clean(cfg.get("vision_base_url")) or ""),
        "vision_api_key": env("VISION_API_KEY", _clean(cfg.get("vision_api_key")) or ""),
        # 调用治理参数（部署级；可用环境变量/.env 覆盖）
        "max_retries": max(0, pick_int("LLM_MAX_RETRIES", 1)),
        "rate_limit_per_min": max(0, pick_int("LLM_RATE_LIMIT_PER_MIN", 30)),
        "max_concurrency": max(0, pick_int("LLM_MAX_CONCURRENCY", 2)),
        "price_json": env("LLM_PRICE_JSON", _clean(f.get("LLM_PRICE_JSON")) or ""),
        "scope": scope,
    }
