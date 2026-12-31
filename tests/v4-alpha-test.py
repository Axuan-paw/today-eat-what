"""V4 Alpha 测试：模拟真实用户把核心路径走一遍（前端交互 + 后端 + 数据库）。

跑法（仓库根目录）：
    backend\\.venv\\Scripts\\python.exe tests\\v4-alpha-test.py

两步：
1) 调用 tests/v4-frontend-alpha.js：在 Node 里加载真实 frontend/index.html 的脚本（轻量 DOM 桩 + 真实 fetch），
   模拟点击：保存偏好 → 对话推荐 → 收起/展开 → 换一批 → 不感兴趣 → 就吃这个 → 追问「辣不辣 / 多少钱」。
   后端用真实 uvicorn（LLM_PROVIDER=mock），反馈与历史落真实 MySQL。
2) 匿名用户冒烟：无 token 也能推荐、反馈落库（user_id NULL），最后按 id 清理。
退出码 0 = 全过，1 = 有失败。
"""

from __future__ import annotations

import json
import os
import secrets
import socket
import subprocess
import sys
import time
import urllib.error
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "backend"))
from app import db as appdb  # noqa: E402

if hasattr(sys.stdout, "reconfigure"):
    sys.stdout.reconfigure(encoding="utf-8")

ENV_FILE = ROOT / "backend" / ".env"
RESULTS: list[tuple[str, bool]] = []


def check(name: str, cond: bool, note: str = "") -> None:
    RESULTS.append((name, bool(cond)))
    print(("PASS" if cond else "FAIL") + " | " + name + ((" | " + note) if note else ""))


def free_port() -> int:
    s = socket.socket()
    s.bind(("127.0.0.1", 0))
    port = s.getsockname()[1]
    s.close()
    return port


def call(base: str, method: str, path: str, body=None, token: str | None = None):
    data = json.dumps(body, ensure_ascii=False).encode("utf-8") if body is not None else None
    h = {"Content-Type": "application/json"} if body is not None else {}
    if token:
        h["Authorization"] = "Bearer " + token
    req = urllib.request.Request(base + path, data=data, method=method, headers=h)
    try:
        with urllib.request.urlopen(req, timeout=30) as r:
            raw = r.read().decode("utf-8")
            try:
                return r.status, json.loads(raw)
            except Exception:
                return r.status, raw
    except urllib.error.HTTPError as e:
        raw = e.read().decode("utf-8", errors="replace")
        try:
            return e.code, json.loads(raw)
        except Exception:
            return e.code, raw


def main() -> int:
    env_backup = ENV_FILE.read_bytes() if ENV_FILE.exists() else None
    proc = None
    uid = None
    max_log_id = 0
    max_feedback_id = 0
    anon_fb_id = None
    try:
        with appdb.cursor() as cur:
            cur.execute("SELECT COALESCE(MAX(id), 0) m FROM llm_call_log")
            max_log_id = int(cur.fetchone()["m"])
            cur.execute("SELECT COALESCE(MAX(id), 0) m FROM recommendation_feedback")
            max_feedback_id = int(cur.fetchone()["m"])

        port = free_port()
        base = f"http://127.0.0.1:{port}"
        env = os.environ.copy()
        env.update(
            {
                "LLM_PROVIDER": "mock",
                "LLM_MOCK_MODE": "ok",
                "LLM_RATE_LIMIT_PER_MIN": "1000",
                "LLM_MAX_CONCURRENCY": "4",
                "LLM_MAX_RETRIES": "0",
                "PYTHONUTF8": "1",
            }
        )
        proc = subprocess.Popen(
            [sys.executable, "-m", "uvicorn", "main:app", "--host", "127.0.0.1", "--port", str(port)],
            cwd=str(ROOT / "backend"),
            env=env,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )
        ready = False
        for _ in range(80):
            try:
                st, body = call(base, "GET", "/api/health")
                if st == 200 and isinstance(body, dict) and body.get("status") == "ok":
                    ready = True
                    break
            except Exception:
                pass
            time.sleep(0.2)
        check("Alpha 后端启动（mock 模式）", ready)
        if not ready:
            return 1

        uname = "alpha_" + secrets.token_hex(4)
        upw = secrets.token_urlsafe(9)
        st, reg = call(base, "POST", "/api/auth/register", {"username": uname, "password": upw})
        token = reg.get("token") if isinstance(reg, dict) else None
        uid = int(reg["user"]["id"]) if token else None
        check("Alpha 临时用户注册", st == 201 and bool(token), f"user={uname}")

        # ---------- 前端交互 Alpha（Node 加载真实 index.html 脚本） ----------
        node_env = os.environ.copy()
        node_env["ALPHA_BASE"] = base
        node_env["ALPHA_TOKEN"] = token or ""
        r = subprocess.run(
            ["node", str(ROOT / "tests" / "v4-frontend-alpha.js")],
            cwd=str(ROOT),
            env=node_env,
            capture_output=True,
            text=True,
            encoding="utf-8",
            errors="replace",
            timeout=120,
        )
        print(r.stdout.strip())
        if r.stderr.strip():
            print("[node stderr] " + r.stderr.strip()[-800:])
        check("前端 Alpha 脚本整体退出码为 0", r.returncode == 0, f"exit={r.returncode}")

        # 数据库核对：前端真实点击产生的反馈
        with appdb.cursor() as cur:
            cur.execute("SELECT action, dish_name, dish_id FROM recommendation_feedback WHERE user_id = %s ORDER BY id", (uid,))
            fb_rows = cur.fetchall()
        actions = [x["action"] for x in fb_rows]
        check(
            "数据库核对：前端点击落库 accept / skip / another 三类反馈，dish_id 正确关联",
            "accept" in actions and "skip" in actions and "another" in actions
            and all(x["dish_id"] is not None for x in fb_rows if x["action"] in ("accept", "skip")),
            f"actions={actions}",
        )

        # ---------- 匿名用户冒烟 ----------
        st, dishes = call(base, "GET", "/api/dishes")
        check("匿名：GET /api/dishes 可用（2000 道）", st == 200 and len(dishes if isinstance(dishes, list) else []) == 2000)
        st, anon = call(base, "POST", "/api/chat/recommend", {"message": "预算30以内，清淡一点，不要香菜"})
        anon_names = [e["dish"]["name"] for e in (anon.get("top") or [])] if isinstance(anon, dict) else []
        check(
            "匿名：对话推荐可用，返回 3+1 且带 intent/条件提示",
            st == 200 and isinstance(anon, dict) and anon.get("source") == "llm" and anon.get("dish") is not None
            and len(anon_names) >= 3 and isinstance(anon.get("intent"), dict)
            and any("预算≤30元" in x for x in (anon["intent"].get("applied") or [])),
            f"names={anon_names}",
        )
        st, af = call(base, "POST", "/api/chat/feedback", {"action": "accept", "dish_name": anon_names[0], "source": "llm"})
        anon_fb_id = af.get("id") if isinstance(af, dict) else None
        with appdb.cursor() as cur:
            cur.execute("SELECT user_id, action FROM recommendation_feedback WHERE id = %s", (anon_fb_id,))
            anon_row = cur.fetchone() if anon_fb_id else None
            cur.execute("SELECT MIN(id) m FROM users")
            default_uid = cur.fetchone()["m"]
        check(
            "匿名：反馈接口可用（沿用 V3 匿名口径记默认用户 user_id=最小 id）",
            st == 200 and isinstance(af, dict) and af.get("ok") is True and anon_row is not None
            and anon_row["user_id"] == default_uid and anon_row["action"] == "accept",
            f"user_id={anon_row['user_id'] if anon_row else None} default={default_uid}",
        )
    finally:
        if proc:
            try:
                proc.terminate()
                proc.wait(timeout=5)
            except Exception:
                try:
                    proc.kill()
                except Exception:
                    pass
        if env_backup is not None:
            ENV_FILE.write_bytes(env_backup)
        # 清理：匿名冒烟新增的那条反馈（记在默认用户上）+ 临时用户全部数据 + 测试期间日志
        with appdb.cursor(commit=True) as cur:
            if anon_fb_id:
                cur.execute("DELETE FROM recommendation_feedback WHERE id = %s", (anon_fb_id,))
            if uid:
                cur.execute("DELETE FROM recommendation_feedback WHERE user_id = %s", (uid,))
                cur.execute("DELETE FROM pick_history WHERE user_id = %s", (uid,))
                cur.execute("DELETE FROM user_sessions WHERE user_id = %s", (uid,))
                cur.execute("DELETE FROM user_preference_tags WHERE user_id = %s", (uid,))
                cur.execute("DELETE FROM dining_companions WHERE user_id = %s", (uid,))
                cur.execute("DELETE FROM user_profiles WHERE user_id = %s", (uid,))
                cur.execute("DELETE FROM users WHERE id = %s", (uid,))
            cur.execute("DELETE FROM llm_call_log WHERE id > %s", (max_log_id,))
        with appdb.cursor() as cur:
            cur.execute("SELECT COUNT(*) c FROM dishes")
            cnt = int(cur.fetchone()["c"])
        check("清理后 dishes 仍为 2000 道", cnt == 2000, f"count={cnt}")

    passed = sum(1 for _, ok in RESULTS if ok)
    print(f"\n合计 {passed}/{len(RESULTS)} 通过")
    return 0 if passed == len(RESULTS) else 1


if __name__ == "__main__":
    raise SystemExit(main())
