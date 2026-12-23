"""数据库访问：pymysql 原生 SQL（不使用 ORM）。

约定：
- 连接参数从 backend/.env 读取（不写死在代码里，也不进对话）
- 每次请求开一条连接、用完即关（本项目数据量很小，没必要上连接池）
- 所有 SQL 一律参数化
"""

from __future__ import annotations

import os
from contextlib import contextmanager
from pathlib import Path
from typing import Any, Iterator

import pymysql
from pymysql.cursors import DictCursor

BACKEND_DIR = Path(__file__).resolve().parent.parent  # .../backend
ENV_FILE = BACKEND_DIR / ".env"


def _load_env() -> dict[str, str]:
    """极简 .env 解析：一行一条 KEY=VALUE，忽略空行与 # 注释，去掉引号。"""
    values: dict[str, str] = {}
    if not ENV_FILE.exists():
        return values
    for raw in ENV_FILE.read_text(encoding="utf-8").splitlines():
        line = raw.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        key, _, val = line.partition("=")
        values[key.strip()] = val.strip().strip('"').strip("'")
    return values


_ENV: dict[str, str] | None = None


def _config() -> dict[str, Any]:
    global _ENV
    if _ENV is None:
        _ENV = _load_env()

    def get(key: str, default: str = "") -> str:
        # 环境变量优先，其次 .env，最后默认值
        return os.environ.get(key) or _ENV.get(key, default)

    return {
        "host": get("DB_HOST", "127.0.0.1"),
        "port": int(get("DB_PORT", "3306")),
        "user": get("DB_USER", "root"),
        "password": get("DB_PASSWORD", ""),
        "database": get("DB_NAME", "today_eat_what"),
        "charset": "utf8mb4",
        "cursorclass": DictCursor,
        "autocommit": False,
    }


def connect() -> pymysql.connections.Connection:
    """新建一条数据库连接（调用方负责关闭，或直接用下面的 cursor()）。"""
    return pymysql.connect(**_config())


@contextmanager
def cursor(commit: bool = False) -> Iterator[DictCursor]:
    """with db.cursor(commit=True) as cur: ...

    正常退出：commit=True 时提交，否则回滚未提交的自动事务；异常：回滚后抛出。
    """
    conn = connect()
    try:
        with conn.cursor() as cur:
            yield cur
        if commit:
            conn.commit()
        else:
            conn.rollback()
    except Exception:
        conn.rollback()
        raise
    finally:
        conn.close()
