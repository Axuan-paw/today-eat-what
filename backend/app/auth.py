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
import threading
import time
from contextvars import ContextVar

from . import db

PBKDF2_ITERATIONS = 120000
SESSION_DAYS = 7
# 登录频率限制（M3-e）：同 IP+用户名，5 分钟内失败 ≥10 次 → 429；成功登录清零
LOGIN_WINDOW_SECONDS = 300
LOGIN_MAX_FAILURES = 10
_login_lock = threading.Lock()
_login_failures: dict[str, list[float]] = {}

# 当前请求所属用户 id；None = 匿名（按旧行为落到默认用户）
current_user_id: ContextVar[int | None] = ContextVar("current_user_id", default=None)
# 匿名客户端临时标识（X-Anon-Id 头；只用于匿名模型 Key 的内存暂存，不是认证凭证）
current_anon_id: ContextVar[str | None] = ContextVar("current_anon_id", default=None)


def sanitize_anon_id(value: str | None) -> str | None:
    """匿名客户端 id 只允许 1~64 位字母/数字/下划线/短横线，防注入与超长。"""
    text = (value or "").strip()
    if not text or len(text) > 64:
        return None
    if all(ch.isalnum() or ch in ("_", "-") for ch in text):
        return text
    return None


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


def normalize_answer(answer: str) -> str:
    """密保答案归一化：去首尾空白 + 合并中间空白 + 忽略英文大小写。"""
    return " ".join(str(answer or "").strip().split()).casefold()


def hash_answer(answer: str) -> str:
    """密保答案只存 PBKDF2 哈希（与密码同强度），不存明文。"""
    return hash_password(normalize_answer(answer))


def verify_answer(answer: str, stored: str | None) -> bool:
    return verify_password(normalize_answer(answer), stored)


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


def clear_expired_login_failures(now: float | None = None) -> None:
    now = time.monotonic() if now is None else now
    with _login_lock:
        for key in list(_login_failures.keys()):
            kept = [t for t in _login_failures[key] if now - t < LOGIN_WINDOW_SECONDS]
            if kept:
                _login_failures[key] = kept
            else:
                del _login_failures[key]


def maybe_cleanup_login_failures(threshold: int = 200) -> None:
    """登录失败计数表超过阈值时清理过期 key，避免随机用户名攻击导致内存无限增长。"""
    with _login_lock:
        if len(_login_failures) <= threshold:
            return
        now = time.monotonic()
        for key in list(_login_failures.keys()):
            kept = [t for t in _login_failures[key] if now - t < LOGIN_WINDOW_SECONDS]
            if kept:
                _login_failures[key] = kept
            else:
                del _login_failures[key]


def check_login_allowed(key: str) -> bool:
    """返回当前是否还允许尝试登录（失败次数未达上限）。"""
    now = time.monotonic()
    with _login_lock:
        kept = [t for t in _login_failures.get(key, []) if now - t < LOGIN_WINDOW_SECONDS]
        if kept:
            _login_failures[key] = kept
        else:
            _login_failures.pop(key, None)
        return len(kept) < LOGIN_MAX_FAILURES


def record_login_failure(key: str) -> None:
    now = time.monotonic()
    with _login_lock:
        kept = [t for t in _login_failures.get(key, []) if now - t < LOGIN_WINDOW_SECONDS]
        kept.append(now)
        _login_failures[key] = kept


def clear_login_failures(key: str) -> None:
    with _login_lock:
        _login_failures.pop(key, None)


def reset_login_failures_for_tests() -> None:
    with _login_lock:
        _login_failures.clear()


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
