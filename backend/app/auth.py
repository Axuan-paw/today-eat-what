"""最小用户认证（V3.0 M3-d · 配置隔离）。

- 密码哈希：标准库 hashlib.pbkdf2_hmac("sha256", ...)，存 `pbkdf2$迭代$salt_hex$hash_hex`
- 会话 token：secrets.token_urlsafe(32)，存 user_sessions，7 天过期
- 请求级当前用户：ContextVar[int | None]；main.py 中间件从 Authorization: Bearer 解析后写入
  · 无 token / 失效 token → None → profile.py 回落默认用户（匿名兼容旧测试）
- 安全约定：密码 / token 不做任何日志输出
"""

from __future__ import annotations

import hashlib
import hmac
import secrets
from contextvars import ContextVar

from . import db

PBKDF2_ITERATIONS = 120000
SESSION_DAYS = 7

# 当前请求所属用户 id；None = 匿名（按旧行为落到默认用户）
current_user_id: ContextVar[int | None] = ContextVar("current_user_id", default=None)


def hash_password(password: str) -> str:
    """生成 PBKDF2-SHA256 密码哈希（每用户随机 16 字节 salt）。"""
    salt = secrets.token_bytes(16)
    dk = hashlib.pbkdf2_hmac(
        "sha256", password.encode("utf-8"), salt, PBKDF2_ITERATIONS
    )
    return f"pbkdf2${PBKDF2_ITERATIONS}${salt.hex()}${dk.hex()}"


def verify_password(password: str, stored: str | None) -> bool:
    """校验密码；stored 为空（未设密码的老用户）或格式异常都返回 False。"""
    if not stored:
        return False
    try:
        scheme, iter_s, salt_hex, hash_hex = stored.split("$")
        if scheme != "pbkdf2":
            return False
        iterations = int(iter_s)
        dk = hashlib.pbkdf2_hmac(
            "sha256", password.encode("utf-8"), bytes.fromhex(salt_hex), iterations
        )
        return hmac.compare_digest(dk.hex(), hash_hex)
    except Exception:
        return False


def new_token() -> str:
    return secrets.token_urlsafe(32)


def create_session(cur, user_id: int) -> str:
    """新建会话并返回 token（调用方负责 commit）。"""
    token = new_token()
    cur.execute(
        "INSERT INTO user_sessions (token, user_id, expires_at) "
        "VALUES (%s, %s, DATE_ADD(NOW(), INTERVAL %s DAY))",
        (token, user_id, SESSION_DAYS),
    )
    return token


def delete_session(cur, token: str) -> None:
    cur.execute("DELETE FROM user_sessions WHERE token = %s", (token,))


def cleanup_expired_sessions(cur) -> None:
    """顺手清理已过期会话，避免表无限增长。"""
    cur.execute("DELETE FROM user_sessions WHERE expires_at <= NOW()")


def resolve_token(token: str | None) -> int | None:
    """按 token 查未过期会话 → user_id；无效 / 过期 / 异常一律返回 None（按匿名处理）。"""
    if not token:
        return None
    token = token.strip()
    if not token or len(token) > 64:
        return None
    try:
        with db.cursor() as cur:
            cur.execute(
                "SELECT user_id FROM user_sessions WHERE token = %s AND expires_at > NOW()",
                (token,),
            )
            row = cur.fetchone()
            return int(row["user_id"]) if row else None
    except Exception:
        return None
