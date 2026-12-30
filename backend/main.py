"""今天吃什么 · V2.0 后端入口

V2-C：挂载 /api/dishes CRUD 路由 + CORS（放行前端本地静态服务 5173）。
"""

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.routers import dishes, profile, recommend
from app.routers import chat as chat_router
from app.routers import settings as settings_router
from app.routers import system as system_router

app = FastAPI(title="今天吃什么 API", version="3.0")

# 前端本地静态服务（python -m http.server 5173）的来源
app.add_middleware(
    CORSMiddleware,
    allow_origins=["http://127.0.0.1:5173", "http://localhost:5173"],
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(dishes.router)
app.include_router(profile.router)
app.include_router(recommend.router)
app.include_router(chat_router.router)
app.include_router(settings_router.router)
app.include_router(system_router.router)


@app.get("/")
def root():
    return {"message": "今天吃什么 · V2.0 后端已启动"}


@app.get("/api/health")
def health():
    return {"status": "ok"}
