"""认证路由（V3.0 M3-d + V4.3 账户安全）：/api/auth/*。

V4.3 新增：
- 修改密码（登录态，校验当前密码，保留当前会话、踢掉其他设备会话）
- 设置密保问题（登录态，问题明文保存、答案只存 PBKDF2 哈希）
- 按用户名查询密保问题 / 用密保答案重置密码（单任务式认证，不依赖验证码/邮箱）
约定：
- 响应只返回 user{id, username, has_security_question, security_question} 与 token，
  绝不返回 password_hash / security_answer_hash / 明文答案
- 登录失败统一 401「用户名或密码错误」（不区分用户不存在 / 密码错）
- 密码 / 密保答案 / token 不写日志、不进 URL
"""

from __future__ import annotations

from fastapi import APIRouter, HTTPException, Query, Request
from pydantic import BaseModel, Field
from pymysql.err import IntegrityError

from .. import auth, db, settings as app_settings

router = APIRouter(prefix="/api/auth", tags=["auth"])

USER_COLUMNS = "id, username, security_question, security_answer_hash"


class RegisterIn(BaseModel):
    username: str = Field(min_length=1, max_length=30)
    password: str = Field(min_length=6, max_length=128)


class LoginIn(BaseModel):
    username: str = Field(min_length=1, max_length=30)
    password: str = Field(min_length=1, max_length=128)


class ChangePasswordIn(BaseModel):
    old_password: str = Field(min_length=1, max_length=128)
    new_password: str = Field(min_length=6, max_length=128)


class SecurityQuestionIn(BaseModel):
    question: str = Field(min_length=1, max_length=80)
    answer: str = Field(min_length=1, max_length=80)


class ResetPasswordIn(BaseModel):
    username: str = Field(min_length=1, max_length=30)
    answer: str = Field(min_length=1, max_length=80)
    new_password: str = Field(min_length=6, max_length=128)


def _bearer(request: Request) -> str | None:
    header = request.headers.get("authorization") or ""
    if not header.lower().startswith("bearer "):
        return None
    token = header[7:].strip()
    return token or None


def _user_public(row: dict) -> dict:
    question = row.get("security_question")
    has_question = bool(question and row.get("security_answer_hash"))
    return {
        "id": row["id"],
        "username": row["username"],
        "has_security_question": has_question,
        "security_question": question if has_question else None,
    }


def _claim_anon_after_auth(user_id: int) -> dict | None:
    """登录/注册响应内顺手认领匿名临时配置（只在客户端带 X-Anon-Id 时）。

    失败不影响登录本身；返回 None 时前端可再调用 /api/settings/llm/claim 兜底。
    """
    if not auth.current_anon_id.get():
        return None
    try:
        return app_settings.claim_anon_settings(user_id)
    except Exception:
        return None


@router.post("/register", status_code=201, summary="注册（用户名唯一，密码 ≥6 位）")
def register(body: RegisterIn):
    username = body.username.strip()
    if not username:
        raise HTTPException(status_code=422, detail="用户名不能为空")
    pw_hash = auth.hash_password(body.password)
    try:
        with db.cursor(commit=True) as cur:
            cur.execute("SELECT id FROM users WHERE username = %s", (username,))
            if cur.fetchone() is not None:
                raise HTTPException(status_code=409, detail="用户名已被占用")
            auth.cleanup_expired_sessions(cur)
            cur.execute(
                "INSERT INTO users (username, password_hash) VALUES (%s, %s)",
                (username, pw_hash),
            )
            user_id = cur.lastrowid
            token = auth.create_session(cur, user_id)
            cur.execute(f"SELECT {USER_COLUMNS} FROM users WHERE id = %s", (user_id,))
            row = cur.fetchone()
    except HTTPException:
        raise
    except IntegrityError:
        # 并发注册同名用户：唯一索引兜底
        raise HTTPException(status_code=409, detail="用户名已被占用")
    claim = _claim_anon_after_auth(int(user_id))
    return {"user": _user_public(row), "token": token, "settings_claim": claim}


@router.post("/login", summary="登录（失败统一 401；同一 IP+用户名 5 分钟内失败 ≥10 次 → 429）")
def login(body: LoginIn, request: Request):
    username = body.username.strip()
    client_host = request.client.host if request.client else "unknown"
    limit_key = f"{client_host}|{username.lower()}"
    auth.maybe_cleanup_login_failures()
    if not auth.check_login_allowed(limit_key):
        raise HTTPException(status_code=429, detail="登录尝试过多，请稍后再试")
    with db.cursor(commit=True) as cur:
        cur.execute(
            f"SELECT {USER_COLUMNS}, password_hash FROM users WHERE username = %s",
            (username,),
        )
        row = cur.fetchone()
        if row is None or not auth.verify_password(body.password, row.get("password_hash")):
            auth.record_login_failure(limit_key)
            raise HTTPException(status_code=401, detail="用户名或密码错误")
        auth.clear_login_failures(limit_key)
        auth.cleanup_expired_sessions(cur)
        token = auth.create_session(cur, row["id"])
        user_id = int(row["id"])
    claim = _claim_anon_after_auth(user_id)
    return {"user": _user_public(row), "token": token, "settings_claim": claim}


@router.post("/logout", summary="退出登录（删除当前 token 对应会话）")
def logout(request: Request):
    token = _bearer(request)
    if token:
        with db.cursor(commit=True) as cur:
            auth.delete_session(cur, token)
    return {"ok": True}


@router.get("/me", summary="当前登录用户（无/失效 token → 401）")
def me():
    uid = auth.current_user_id.get()
    if uid is None:
        raise HTTPException(status_code=401, detail="未登录")
    with db.cursor() as cur:
        cur.execute(f"SELECT {USER_COLUMNS} FROM users WHERE id = %s", (uid,))
        row = cur.fetchone()
    if row is None:
        raise HTTPException(status_code=401, detail="未登录")
    return _user_public(row)


@router.post("/change-password", summary="修改密码（需登录 + 当前密码；其他设备会话失效）")
def change_password(body: ChangePasswordIn, request: Request):
    uid = auth.current_user_id.get()
    if uid is None:
        raise HTTPException(status_code=401, detail="未登录")
    if not body.new_password.strip():
        raise HTTPException(status_code=422, detail="新密码不能为空")
    with db.cursor(commit=True) as cur:
        cur.execute("SELECT id, password_hash FROM users WHERE id = %s", (uid,))
        row = cur.fetchone()
        if row is None or not auth.verify_password(body.old_password, row.get("password_hash")):
            raise HTTPException(status_code=401, detail="当前密码错误")
        if body.old_password == body.new_password:
            raise HTTPException(status_code=400, detail="新密码不能与当前密码相同")
        cur.execute(
            "UPDATE users SET password_hash = %s WHERE id = %s",
            (auth.hash_password(body.new_password), uid),
        )
        token = _bearer(request)
        if token:
            cur.execute(
                "DELETE FROM user_sessions WHERE user_id = %s AND token <> %s",
                (uid, token),
            )
        else:
            cur.execute("DELETE FROM user_sessions WHERE user_id = %s", (uid,))
    return {"ok": True, "message": "密码已修改，其他设备已退出登录"}


@router.put("/security-question", summary="设置/更新密保问题（需登录；答案只存哈希、不回显）")
def set_security_question(body: SecurityQuestionIn):
    uid = auth.current_user_id.get()
    if uid is None:
        raise HTTPException(status_code=401, detail="未登录")
    question = body.question.strip()
    answer = body.answer.strip()
    if not question:
        raise HTTPException(status_code=422, detail="密保问题不能为空")
    if not answer:
        raise HTTPException(status_code=422, detail="密保答案不能为空")
    with db.cursor(commit=True) as cur:
        cur.execute("SELECT id FROM users WHERE id = %s", (uid,))
        if cur.fetchone() is None:
            raise HTTPException(status_code=401, detail="未登录")
        cur.execute(
            "UPDATE users SET security_question = %s, security_answer_hash = %s WHERE id = %s",
            (question, auth.hash_answer(answer), uid),
        )
    return {"ok": True, "has_security_question": True, "question": question}


@router.get("/security-question", summary="按用户名查询密保问题（用于忘记密码认证，不返回答案）")
def get_security_question(username: str = Query(min_length=1, max_length=30)):
    username = username.strip()
    if not username:
        raise HTTPException(status_code=422, detail="用户名不能为空")
    with db.cursor() as cur:
        cur.execute(
            "SELECT username, security_question, security_answer_hash FROM users WHERE username = %s",
            (username,),
        )
        row = cur.fetchone()
    if row is None:
        raise HTTPException(status_code=404, detail="用户名不存在")
    question = row.get("security_question")
    has_question = bool(question and row.get("security_answer_hash"))
    return {
        "username": row["username"],
        "has_security_question": has_question,
        "question": question if has_question else None,
    }


@router.post("/reset-password", summary="用密保答案重置密码（单任务认证；成功后所有会话失效）")
def reset_password(body: ResetPasswordIn, request: Request):
    username = body.username.strip()
    if not username:
        raise HTTPException(status_code=422, detail="用户名不能为空")
    if not body.new_password.strip():
        raise HTTPException(status_code=422, detail="新密码不能为空")
    client_host = request.client.host if request.client else "unknown"
    limit_key = f"reset|{client_host}|{username.lower()}"
    auth.maybe_cleanup_login_failures()
    if not auth.check_login_allowed(limit_key):
        raise HTTPException(status_code=429, detail="尝试过多，请稍后再试")
    with db.cursor(commit=True) as cur:
        cur.execute(
            "SELECT id, username, security_question, security_answer_hash FROM users WHERE username = %s",
            (username,),
        )
        row = cur.fetchone()
        if row is None:
            auth.record_login_failure(limit_key)
            raise HTTPException(status_code=401, detail="用户名或密保答案错误")
        if not row.get("security_question") or not row.get("security_answer_hash"):
            raise HTTPException(status_code=400, detail="该账号尚未设置密保问题，无法重置密码")
        if not auth.verify_answer(body.answer, row.get("security_answer_hash")):
            auth.record_login_failure(limit_key)
            raise HTTPException(status_code=401, detail="用户名或密保答案错误")
        cur.execute(
            "UPDATE users SET password_hash = %s WHERE id = %s",
            (auth.hash_password(body.new_password), row["id"]),
        )
        cur.execute("DELETE FROM user_sessions WHERE user_id = %s", (row["id"],))
    auth.clear_login_failures(limit_key)
    auth.clear_login_failures(f"{client_host}|{username.lower()}")
    return {"ok": True, "message": "密码已重置，请使用新密码登录"}
