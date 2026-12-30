"""认证路由（V3.0 M3-d）：/api/auth/register | login | logout | me。

约定：
- 响应只返回 user{id, username} 与 token，绝不返回 password_hash
- 登录失败统一 401「用户名或密码错误」（不区分用户不存在 / 密码错）
- 密码 / token 不写日志、不进 URL
"""

from __future__ import annotations

from fastapi import APIRouter, HTTPException, Request
from pydantic import BaseModel, Field
from pymysql.err import IntegrityError

from .. import auth, db

router = APIRouter(prefix="/api/auth", tags=["auth"])


class RegisterIn(BaseModel):
    username: str = Field(min_length=1, max_length=30)
    password: str = Field(min_length=6, max_length=128)


class LoginIn(BaseModel):
    username: str = Field(min_length=1, max_length=30)
    password: str = Field(min_length=1, max_length=128)


def _bearer(request: Request) -> str | None:
    header = request.headers.get("authorization") or ""
    if not header.lower().startswith("bearer "):
        return None
    token = header[7:].strip()
    return token or None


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
            cur.execute("SELECT id, username FROM users WHERE id = %s", (user_id,))
            row = cur.fetchone()
            return {
                "user": {"id": row["id"], "username": row["username"]},
                "token": token,
            }
    except HTTPException:
        raise
    except IntegrityError:
        # 并发注册同名用户：唯一索引兜底
        raise HTTPException(status_code=409, detail="用户名已被占用")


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
            "SELECT id, username, password_hash FROM users WHERE username = %s",
            (username,),
        )
        row = cur.fetchone()
        if row is None or not auth.verify_password(body.password, row.get("password_hash")):
            auth.record_login_failure(limit_key)
            raise HTTPException(status_code=401, detail="用户名或密码错误")
        auth.clear_login_failures(limit_key)
        auth.cleanup_expired_sessions(cur)
        token = auth.create_session(cur, row["id"])
        return {
            "user": {"id": row["id"], "username": row["username"]},
            "token": token,
        }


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
        cur.execute("SELECT id, username FROM users WHERE id = %s", (uid,))
        row = cur.fetchone()
    if row is None:
        raise HTTPException(status_code=401, detail="未登录")
    return {"id": row["id"], "username": row["username"]}
