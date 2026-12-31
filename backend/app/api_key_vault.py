"""账号级 API Key 安全库（按用户 + 用途 + 服务商分开保存）。

为什么需要它：
- 以前 user_private_settings 只有一列 llm_api_key / vision_api_key，切换服务商时为了不把
  A 家 Key 发给 B 家接口，只能把旧 Key 清掉；用户切到本地 Ollama 再切回 DeepSeek 就得重填。
- V4.7 起改为「账号内记住每个服务商的 Key」：切换模型/服务商时只切换当前激活的 Key，
  旧服务商的 Key 仍留在本表；切回时自动恢复，不重复输入、也不跨服务商乱发。
- 表里存 Key 本体（与 user_private_settings 同级的账号隐私信息）；任何 HTTP 响应只返回
  已保存的服务商名称列表，绝不回显 Key 字面量，也不写日志。

表结构（幂等自动建表，同时有 db/migration_v6_api_keys.sql 供手工执行）：
  user_api_keys(user_id, kind, provider, api_key)
  kind = 'llm'（文本模型）| 'vision'（独立视觉模型）
"""

from __future__ import annotations

import threading
from typing import Iterable

from . import db

KINDS = ("llm", "vision")
DEFAULT_PROVIDER = "ollama"
_ENSURED = False
_ENSURE_LOCK = threading.Lock()


def _clean(value: object) -> str:
    if value is None:
        return ""
    return str(value).replace("\r", "").replace("\n", "").strip()[:300]


def ensure_schema() -> None:
    """首次使用时幂等建表（已有库升级后无需手工执行 SQL 也能工作）。"""
    global _ENSURED
    if _ENSURED:
        return
    with _ENSURE_LOCK:
        if _ENSURED:
            return
        with db.cursor(commit=True) as cur:
            cur.execute(
                """
                CREATE TABLE IF NOT EXISTS user_api_keys (
                  user_id    INT NOT NULL COMMENT '所属用户 → users.id',
                  kind       VARCHAR(16) NOT NULL COMMENT '用途：llm=文本模型，vision=独立视觉模型',
                  provider   VARCHAR(20) NOT NULL COMMENT '服务商：deepseek|kimi|openai|ollama|custom',
                  api_key    VARCHAR(300) NOT NULL COMMENT 'API Key（账号隐私信息，不通过接口回显、不写日志）',
                  created_at DATETIME DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
                  updated_at DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '最后更新时间',
                  PRIMARY KEY (user_id, kind, provider),
                  CONSTRAINT fk_user_api_keys_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
                ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci
                  COMMENT='账号级 API Key 库（按服务商分别保留，切换模型不丢 Key）'
                """
            )
        _ENSURED = True


def get_key(user_id: int, kind: str, provider: str) -> str:
    """读取某用户在某个服务商下保存的 Key；没有返回空字符串。"""
    kind = _clean(kind).lower()
    provider = _clean(provider).lower()
    if not user_id or kind not in KINDS or not provider:
        return ""
    ensure_schema()
    with db.cursor() as cur:
        cur.execute(
            "SELECT api_key FROM user_api_keys WHERE user_id = %s AND kind = %s AND provider = %s",
            (user_id, kind, provider),
        )
        row = cur.fetchone()
    return _clean(row.get("api_key")) if row else ""


def put_key(user_id: int, kind: str, provider: str, api_key: str) -> None:
    """保存/更新某服务商的 Key；api_key 为空时等价于删除该服务商的记录。"""
    kind = _clean(kind).lower()
    provider = _clean(provider).lower()
    key = _clean(api_key)
    if not user_id or kind not in KINDS or not provider:
        return
    ensure_schema()
    if not key:
        delete_key(user_id, kind, provider)
        return
    with db.cursor(commit=True) as cur:
        cur.execute(
            "INSERT INTO user_api_keys (user_id, kind, provider, api_key) "
            "VALUES (%s, %s, %s, %s) "
            "ON DUPLICATE KEY UPDATE api_key = VALUES(api_key)",
            (user_id, kind, provider, key),
        )


def delete_key(user_id: int, kind: str, provider: str) -> None:
    """主动清空某服务商的 Key（只有显式传空字符串才会走到这里）。"""
    kind = _clean(kind).lower()
    provider = _clean(provider).lower()
    if not user_id or kind not in KINDS or not provider:
        return
    ensure_schema()
    with db.cursor(commit=True) as cur:
        cur.execute(
            "DELETE FROM user_api_keys WHERE user_id = %s AND kind = %s AND provider = %s",
            (user_id, kind, provider),
        )


def list_providers(user_id: int) -> dict[str, list[str]]:
    """返回该账号已保存 Key 的服务商名称（只返回名称，不含 Key 字面量）。"""
    out: dict[str, list[str]] = {k: [] for k in KINDS}
    if not user_id:
        return out
    ensure_schema()
    with db.cursor() as cur:
        cur.execute(
            "SELECT DISTINCT kind, provider FROM user_api_keys WHERE user_id = %s ORDER BY kind, provider",
            (user_id,),
        )
        rows = cur.fetchall() or []
    for row in rows:
        kind = _clean(row.get("kind")).lower()
        provider = _clean(row.get("provider")).lower()
        if kind in out and provider and provider not in out[kind]:
            out[kind].append(provider)
    return out


def legacy_keys_from_cfg(cfg: dict) -> list[tuple[str, str, str]]:
    """从旧 user_private_settings 行里提取 (kind, provider, key)，用于回填/认领。"""
    if not isinstance(cfg, dict):
        return []
    items: list[tuple[str, str, str]] = []
    provider = _clean(cfg.get("provider")).lower() or DEFAULT_PROVIDER
    key = _clean(cfg.get("api_key"))
    if key:
        items.append(("llm", provider, key))
    vision_provider = _clean(cfg.get("vision_provider")).lower() or provider
    vision_key = _clean(cfg.get("vision_api_key"))
    if vision_key:
        items.append(("vision", vision_provider, vision_key))
    return items


def import_legacy_keys(user_id: int, cfg: dict) -> None:
    """把旧行里当前激活的 Key 回填进 Key 库（只补空位，不覆盖库里已有的新 Key）。

    调用时机：读取/更新账号配置、登录认领时。旧版本只保存一列当前激活 Key，回填后用户第一次切走
    也会留下来，切回来就能自动恢复；若 Key 库中该服务商已有值（例如手动更新过的新 Key），保持不动。
    """
    for kind, provider, key in legacy_keys_from_cfg(cfg):
        if get_key(user_id, kind, provider):
            continue
        put_key(user_id, kind, provider, key)


def import_key_map(user_id: int, key_map: dict | None, *, overwrite: bool = False) -> None:
    """把匿名临时 Key 库合并进账号 Key 库。

    overwrite=False 时只补账号里没有的服务商，避免匿名临时 Key 覆盖账号已有 Key。
    """
    if not isinstance(key_map, dict):
        return
    for kind in KINDS:
        bucket = key_map.get(kind)
        if not isinstance(bucket, dict):
            continue
        for provider, raw_key in bucket.items():
            prov = _clean(provider).lower()
            key = _clean(raw_key)
            if not prov or not key:
                continue
            if not overwrite and get_key(user_id, kind, prov):
                continue
            put_key(user_id, kind, prov, key)


def providers_with_extra(providers: Iterable[str], extra_provider: str, extra_key: str) -> list[str]:
    """合并 Key 库服务商列表与当前行里可能尚未回填的激活 Key 服务商（只给脱敏响应用）。"""
    out = [p for p in providers if p]
    prov = _clean(extra_provider).lower()
    if _clean(extra_key) and prov and prov not in out:
        out.append(prov)
    return sorted(set(out))
