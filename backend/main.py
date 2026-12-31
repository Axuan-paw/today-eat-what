"""今天吃什么 · V2.0 后端入口

V2-C：挂载 /api/dishes CRUD 路由 + CORS（放行前端本地静态服务 5173）。
"""

from fastapi import FastAPI, Request
from fastapi.middleware.cors import CORSMiddleware

from app import auth as auth_utils
from app.routers import dishes, profile, recommend
from app.routers import auth as auth_router
from app.routers import chat as chat_router
from app.routers import settings as settings_router
from app.routers import system as system_router
from app.routers import vision as vision_router

app = FastAPI(title="今天吃什么 API", version="3.0")

# 前端本地静态服务（python -m http.server 5173）的来源
app.add_middleware(
    CORSMiddleware,
    allow_origins=["http://127.0.0.1:5173", "http://localhost:5173"],
    allow_methods=["*"],
    allow_headers=["*"],
)


@app.middleware("http")
async def attach_current_user(request: Request, call_next):
    """V3.0 M3-d：解析 Authorization: Bearer <token> 写入请求级 ContextVar。

    无 token / 失效 token 不报错，按匿名处理（回落默认用户，旧测试照旧）。
    """
    token = None
    header = request.headers.get("authorization") or ""
    if header.lower().startswith("bearer "):
        token = header[7:].strip() or None
    anon_id = auth_utils.sanitize_anon_id(request.headers.get("x-anon-id"))
    reset_token = None
    reset_anon = None
    if token:
        uid = auth_utils.resolve_token(token)
        if uid is not None:
            reset_token = auth_utils.current_user_id.set(uid)
    if anon_id:
        reset_anon = auth_utils.current_anon_id.set(anon_id)
    try:
        return await call_next(request)
    finally:
        if reset_token is not None:
            auth_utils.current_user_id.reset(reset_token)
        if reset_anon is not None:
            auth_utils.current_anon_id.reset(reset_anon)


app.include_router(dishes.router)
app.include_router(profile.router)
app.include_router(recommend.router)
app.include_router(chat_router.router)
app.include_router(settings_router.router)
app.include_router(system_router.router)
app.include_router(vision_router.router)
app.include_router(auth_router.router)


@app.get("/")
def root():
    return {"message": "今天吃什么 · V2.0 后端已启动"}


@app.get("/api/health")
def health():
    return {"status": "ok"}
