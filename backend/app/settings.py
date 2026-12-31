"""模型设置读写（V4.1 按身份隔离 + V4.2 默认本地 Ollama + V4.7 账号 Key 库）。

存储规则：
- 登录用户：当前激活的整套文本/视觉模型配置存在 `user_private_settings`；
  每个服务商自己的 API Key 另外保存在 `user_api_keys`（按 用户 + 用途 + 服务商 分开记，
  切换模型/服务商只切换激活 Key，旧服务商 Key 不清空，切回自动恢复）。
  接口响应永不回显 Key 字面量，只给 api_key_set / vision_api_key_set 与已保存的服务商名称列表。
- 未登录（匿名）：配置与临时 Key 库只放服务端进程内存（按 X-Anon-Id 分桶，30 分钟无操作自动清理），
  不写 backend/.env、不写数据库；服务重启即清空。可用 DELETE /api/settings/llm/temp 立即清。
- 用户未接入 API Key 时默认使用本地 Ollama（无需 Key）；本地不可用时由对话层回退规则引擎并提示接入 Key。
- 匿名无任何临时配置时读取 backend/.env 的部署默认配置（当前默认本地 Ollama、空 Key）。

兼容约定：
- .env 一行一条 KEY=VALUE；只改自己关心的键；GET 永不返回 api_key 字面量。
- 运行时解析（get_llm_runtime）：显式环境变量（测试 LLM_PROVIDER=mock 等）优先；
  否则按「登录用户私有配置 → 匿名临时内存 → .env 部署默认」解析。
"""

from __future__ import annotations

import copy
import os
import threading
import time
from pathlib import Path

from . import api_key_vault as key_vault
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
            "cfg": copy.deepcopy(item["cfg"]),
            "vault": copy.deepcopy(item.get("vault") or {"llm": {}, "vision": {}}),
            "expires_at": item["expires_at"],
            "expires_in": max(0, int(item["expires_at"] - now)),
        }


def _anon_set(cfg: dict, vault: dict | None = None) -> None:
    now = time.monotonic()
    expires_at = now + _anon_ttl()
    with _ANON_LOCK:
        _prune_anon_locked(now)
        _ANON_STORE[_anon_bucket()] = {
            "cfg": copy.deepcopy(cfg),
            "vault": copy.deepcopy(vault or {"llm": {}, "vision": {}}),
            "expires_at": expires_at,
        }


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


def _mask_cfg(
    cfg: dict,
    scope: str,
    expires_in: int | None = None,
    saved_key_providers: list[str] | None = None,
    saved_vision_key_providers: list[str] | None = None,
) -> dict:
    """设置页响应：只给 api_key_set / vision_api_key_set 与已保存服务商列表，绝不回显 key 字面量。"""
    out = {
        "provider": cfg.get("provider") or DEFAULT_PROVIDER,
        "base_url": cfg.get("base_url") or "",
        "model": cfg.get("model") or "",
        "api_key_set": bool(_clean(cfg.get("api_key"))),
        "vision_provider": cfg.get("vision_provider") or "",
        "vision_model": cfg.get("vision_model") or "",
        "vision_base_url": cfg.get("vision_base_url") or "",
        "vision_api_key_set": bool(_clean(cfg.get("vision_api_key"))),
        # V4.7：账号 Key 库里已保存过 Key 的服务商名称（只有名字，没有 Key）
        "saved_key_providers": list(saved_key_providers or []),
        "saved_vision_key_providers": list(saved_vision_key_providers or []),
        "scope": scope,
    }
    if expires_in is not None:
        out["expires_in"] = max(0, int(expires_in))
    return out


def _vault_provider_lists(vault_map: dict | None) -> tuple[list[str], list[str]]:
    vm = vault_map if isinstance(vault_map, dict) else {}
    llm = sorted({_clean(p).lower() for p in (vm.get("llm") or {}) if _clean(p)})
    vision = sorted({_clean(p).lower() for p in (vm.get("vision") or {}) if _clean(p)})
    return llm, vision


def _saved_lists_for_user(uid: int, cfg: dict) -> tuple[list[str], list[str]]:
    """Key 库内服务商 + 当前激活行里的 Key（兼容旧数据），失败时至少反映当前激活 Key。"""
    try:
        saved = key_vault.list_providers(uid)
    except Exception:
        saved = {"llm": [], "vision": []}
    eff_vision_provider = _clean(cfg.get("vision_provider")).lower() or _clean(cfg.get("provider")).lower() or DEFAULT_PROVIDER
    llm_list = key_vault.providers_with_extra(saved.get("llm") or [], cfg.get("provider"), cfg.get("api_key"))
    vision_list = key_vault.providers_with_extra(saved.get("vision") or [], eff_vision_provider, cfg.get("vision_api_key"))
    return llm_list, vision_list


def _mask_user_cfg(uid: int, cfg: dict) -> dict:
    llm_list, vision_list = _saved_lists_for_user(uid, cfg)
    return _mask_cfg(cfg, "user", None, llm_list, vision_list)


def _mask_anon_cfg(cfg: dict, vault_map: dict | None, expires_in: int) -> dict:
    llm_list, vision_list = _vault_provider_lists(vault_map)
    eff_vision_provider = _clean(cfg.get("vision_provider")).lower() or _clean(cfg.get("provider")).lower() or DEFAULT_PROVIDER
    llm_list = key_vault.providers_with_extra(llm_list, cfg.get("provider"), cfg.get("api_key"))
    vision_list = key_vault.providers_with_extra(vision_list, eff_vision_provider, cfg.get("vision_api_key"))
    return _mask_cfg(cfg, "anonymous", expires_in, llm_list, vision_list)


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
            empty_cfg = _preset_config(DEFAULT_PROVIDER)
            return _deployment_meta(_mask_user_cfg(uid, empty_cfg), file_cfg)
        # 旧账号迁移：把 user_private_settings 当前激活的 Key 回填进账号 Key 库（只写库，不响应）
        try:
            key_vault.import_legacy_keys(uid, cfg)
        except Exception:
            pass
        return _deployment_meta(_mask_user_cfg(uid, cfg), file_cfg)
    entry = _anon_get()
    if entry is not None:
        return _deployment_meta(_mask_anon_cfg(entry["cfg"], entry.get("vault"), entry["expires_in"]), file_cfg)
    masked = _mask_cfg(file_cfg, "default")
    return _deployment_meta(masked, file_cfg)


class _DbKeyVault:
    """账号 Key 库适配器（user_api_keys 表，只读写 Key 本体，不对外返回）。"""

    def __init__(self, uid: int):
        self.uid = uid

    def get(self, kind: str, provider: str) -> str:
        return key_vault.get_key(self.uid, kind, provider)

    def put(self, kind: str, provider: str, api_key: str) -> None:
        key_vault.put_key(self.uid, kind, provider, api_key)

    def delete(self, kind: str, provider: str) -> None:
        key_vault.delete_key(self.uid, kind, provider)

    def import_legacy(self, cfg: dict) -> None:
        key_vault.import_legacy_keys(self.uid, cfg)


class _MemKeyVault:
    """匿名临时 Key 库适配器：只存在进程内存的匿名桶里，随桶 30 分钟过期/清理。"""

    def __init__(self, data: dict | None = None):
        data = data if isinstance(data, dict) else {}
        self.data = {
            "llm": {_clean(k).lower(): _clean(v) for k, v in (data.get("llm") or {}).items() if _clean(k) and _clean(v)},
            "vision": {_clean(k).lower(): _clean(v) for k, v in (data.get("vision") or {}).items() if _clean(k) and _clean(v)},
        }

    def get(self, kind: str, provider: str) -> str:
        return _clean((self.data.get(kind) or {}).get(_clean(provider).lower()))

    def put(self, kind: str, provider: str, api_key: str) -> None:
        prov = _clean(provider).lower()
        key = _clean(api_key)
        if not prov:
            return
        self.data.setdefault(kind, {})
        if key:
            self.data[kind][prov] = key
        else:
            self.data[kind].pop(prov, None)

    def delete(self, kind: str, provider: str) -> None:
        (self.data.get(kind) or {}).pop(_clean(provider).lower(), None)

    def import_legacy(self, cfg: dict) -> None:
        for kind, provider, key in key_vault.legacy_keys_from_cfg(cfg):
            self.put(kind, provider, key)


def _apply_patch(base: dict, patch: dict, allowed: set[str], vault=None) -> dict:
    """把设置页/主页的局部补丁合并到配置上（V4.7：按账号 Key 库保留/恢复各服务商 Key）。

    Key 语义：
    - 传非空 api_key：保存到「目标服务商」的 Key 库，并设为当前激活 Key。
    - 传空字符串 api_key：只有显式清空才会删除目标服务商的 Key 记录。
    - 不传 api_key 但切换了服务商：自动取目标服务商在 Key 库里的 Key（没有则为空）；
      原服务商的 Key 原样留在库里，切回自动恢复，不重复输入，也不把 A 家 Key 发给 B 家。
    - 不切换服务商：原激活 Key 保持不变。
    """
    v = vault if vault is not None else _MemKeyVault()
    cfg = dict(base)
    old_provider = _clean(base.get("provider")).lower() or DEFAULT_PROVIDER
    old_vision_provider = _clean(base.get("vision_provider")).lower()
    old_eff_vision = old_vision_provider or old_provider

    if "provider" in allowed:
        prov = _clean(patch.get("provider")).lower()
        if prov not in PRESETS:
            raise ValueError(f"不支持的 provider「{prov}」，可选：{', '.join(PRESETS)}")
        cfg["provider"] = prov
        if prov != "custom":
            if "base_url" not in allowed or not _clean(patch.get("base_url")):
                cfg["base_url"] = PRESETS[prov]["base_url"]
            if "model" not in allowed or not _clean(patch.get("model")):
                cfg["model"] = PRESETS[prov]["model"]

    new_provider = _clean(cfg.get("provider")).lower() or DEFAULT_PROVIDER
    provider_changed = new_provider != old_provider
    if "api_key" in allowed:
        val = _clean(patch.get("api_key"))
        cfg["api_key"] = val
        if val:
            v.put("llm", new_provider, val)
        else:
            v.delete("llm", new_provider)
    elif provider_changed:
        cfg["api_key"] = v.get("llm", new_provider)

    if "vision_provider" in allowed:
        vp = _clean(patch.get("vision_provider")).lower()
        if vp and vp not in PRESETS:
            raise ValueError(f"不支持的 vision_provider「{vp}」，可选空（复用文本）或：{', '.join(PRESETS)}")
        cfg["vision_provider"] = vp

    new_eff_vision = (
        _clean(cfg.get("vision_provider")).lower() or new_provider
    )
    if "vision_api_key" in allowed:
        vval = _clean(patch.get("vision_api_key"))
        cfg["vision_api_key"] = vval
        if vval:
            v.put("vision", new_eff_vision, vval)
        else:
            v.delete("vision", new_eff_vision)
    elif new_eff_vision != old_eff_vision:
        cfg["vision_api_key"] = v.get("vision", new_eff_vision)

    for field in ("base_url", "model", "vision_model", "vision_base_url"):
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

    - 登录用户：写入 user_private_settings（当前激活配置）+ user_api_keys（按服务商记 Key）。
    - 匿名用户：写入进程内存临时桶（配置 + 临时 Key 库，TTL 默认 30 分钟，不写 .env/数据库）。
    - 传 api_key：非空=设置新 key；空字符串=显式清空该服务商 key；不传=保留/按目标服务商自动恢复。
    - 校验失败抛 ValueError（由路由转 422）。
    - 匿名第一次保存时从 .env 继承 provider/base/model 等选项，但**不复制部署默认 Key**。
    """
    allowed = {k for k, v in patch.items() if k in FIELD_TO_KEY and v is not None}
    if not allowed:
        return get_llm_settings()

    uid = current_user_id.get()
    if uid is not None:
        current_cfg = _get_user_cfg(uid) or _preset_config(DEFAULT_PROVIDER)
        v = _DbKeyVault(uid)
        try:
            v.import_legacy(current_cfg)
        except Exception:
            pass
        new_cfg = _apply_patch(current_cfg, patch, allowed, v)
        _save_user_cfg(uid, new_cfg)
        return _deployment_meta(_mask_user_cfg(uid, new_cfg))

    entry = _anon_get()
    if entry is not None:
        base = entry["cfg"]
        mem_vault = _MemKeyVault(entry.get("vault"))
    else:
        base = _file_config()
        base["api_key"] = ""
        base["vision_api_key"] = ""
        mem_vault = _MemKeyVault()
    mem_vault.import_legacy(base)
    new_cfg = _apply_patch(base, patch, allowed, mem_vault)
    _anon_set(new_cfg, mem_vault.data)
    return _deployment_meta(_mask_anon_cfg(new_cfg, mem_vault.data, _anon_ttl()))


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
    """登录后认领：把当前匿名桶的临时配置（含临时 Key 库）转入该用户的私有表。

    - 账号没有配置行：整份写入、Key 库整体并入并清空匿名桶（原行为）。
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
        try:
            key_vault.import_key_map(user_id, entry.get("vault"), overwrite=True)
            key_vault.import_legacy_keys(user_id, cfg)
        except Exception:
            pass
        with _ANON_LOCK:
            _ANON_STORE.pop(_anon_bucket(), None)
        return {"claimed": True, "merged": False, "settings": _deployment_meta(_mask_user_cfg(user_id, cfg))}
    merged, changed = _merge_anon_missing_into_user(existing, entry["cfg"])
    if not changed:
        return {"claimed": False, "reason": "already_configured"}
    _save_user_cfg(user_id, merged)
    try:
        # 匿名期间用过的其他服务商 Key 也一起并入，但不覆盖账号里已有的 Key
        key_vault.import_key_map(user_id, entry.get("vault"), overwrite=False)
        key_vault.import_legacy_keys(user_id, merged)
    except Exception:
        pass
    with _ANON_LOCK:
        _ANON_STORE.pop(_anon_bucket(), None)
    return {"claimed": True, "merged": True, "settings": _deployment_meta(_mask_user_cfg(user_id, merged))}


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
        if row_cfg is not None:
            # V4.7：激活列为空时从账号 Key 库恢复对应服务商的 Key（切服务商不丢 Key）
            try:
                if not _clean(cfg.get("api_key")):
                    saved_text_key = key_vault.get_key(uid, "llm", cfg.get("provider") or DEFAULT_PROVIDER)
                    if saved_text_key:
                        cfg["api_key"] = saved_text_key
                if not _clean(cfg.get("vision_api_key")):
                    eff_vision_provider = cfg.get("vision_provider") or cfg.get("provider") or DEFAULT_PROVIDER
                    saved_vision_key = key_vault.get_key(uid, "vision", eff_vision_provider)
                    if saved_vision_key:
                        cfg["vision_api_key"] = saved_vision_key
            except Exception:
                pass
    else:
        entry = _anon_get()
        if entry is not None:
            scope = "anonymous"
            cfg = dict(entry["cfg"])
            anon_vault = entry.get("vault") or {}
            if not _clean(cfg.get("api_key")):
                saved = ((anon_vault.get("llm") or {}).get(_clean(cfg.get("provider")).lower()) or "")
                if _clean(saved):
                    cfg["api_key"] = _clean(saved)
            if not _clean(cfg.get("vision_api_key")):
                eff_vision_provider = _clean(cfg.get("vision_provider") or cfg.get("provider")).lower()
                saved_v = ((anon_vault.get("vision") or {}).get(eff_vision_provider) or "")
                if _clean(saved_v):
                    cfg["vision_api_key"] = _clean(saved_v)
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
