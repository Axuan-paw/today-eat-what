"""V4 固定评测集（32 条自然语言问句，mock 模型 + 真实规则/意图/候选过滤）。

跑法（仓库根目录）：
    backend\\.venv\\Scripts\\python.exe tests\\v4-eval-test.py

验证：
1) 预算/菜系/口味/目标/时段/人数/忌口/换一批/问理由 的意图解析是否符合预期
2) /api/chat/recommend 返回的 top/explore 是否全部满足本轮临时条件
3) 解释分支（为什么/多少钱）不返回推荐卡、回复非空
4) 本轮临时条件不改长期画像（测前测后一致）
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

RESULTS: list[tuple[str, bool, str]] = []


def check(name: str, cond: bool, note: str = "") -> None:
    RESULTS.append((name, bool(cond), note))
    print(("PASS" if cond else "FAIL") + " | " + name + ((" | " + note) if note else ""))


def free_port() -> int:
    s = socket.socket()
    s.bind(("127.0.0.1", 0))
    port = s.getsockname()[1]
    s.close()
    return port


BASE = ""


def call(method: str, path: str, body=None, token: str | None = None):
    data = json.dumps(body, ensure_ascii=False).encode("utf-8") if body is not None else None
    h = {"Content-Type": "application/json"} if body is not None else {}
    if token:
        h["Authorization"] = "Bearer " + token
    req = urllib.request.Request(BASE + path, data=data, method=method, headers=h)
    try:
        with urllib.request.urlopen(req, timeout=30) as r:
            raw = r.read().decode("utf-8")
            try:
                parsed = json.loads(raw) if raw.strip() else None
            except Exception:
                parsed = raw
            return r.status, parsed
    except urllib.error.HTTPError as e:
        raw = e.read().decode("utf-8", errors="replace")
        try:
            return e.code, json.loads(raw)
        except Exception:
            return e.code, raw


def start_server():
    global BASE
    port = free_port()
    BASE = f"http://127.0.0.1:{port}"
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
    for _ in range(80):
        try:
            st, body = call("GET", "/api/health")
            if st == 200 and isinstance(body, dict) and body.get("status") == "ok":
                return proc
        except Exception:
            pass
        time.sleep(0.2)
    proc.kill()
    raise RuntimeError("后端没起来")


def cleanup_user(uid: int | None, max_log_id: int) -> None:
    if uid:
        with appdb.cursor(commit=True) as cur:
            cur.execute("DELETE FROM recommendation_feedback WHERE user_id = %s", (uid,))
            cur.execute("DELETE FROM pick_history WHERE user_id = %s", (uid,))
            cur.execute("DELETE FROM user_sessions WHERE user_id = %s", (uid,))
            cur.execute("DELETE FROM user_preference_tags WHERE user_id = %s", (uid,))
            cur.execute("DELETE FROM dining_companions WHERE user_id = %s", (uid,))
            cur.execute("DELETE FROM user_profiles WHERE user_id = %s", (uid,))
            cur.execute("DELETE FROM users WHERE id = %s", (uid,))
    with appdb.cursor(commit=True) as cur:
        cur.execute("DELETE FROM llm_call_log WHERE id > %s", (max_log_id,))


# (用户消息, 期望, 菜品约束)
CASES = [
    ("预算15以内随便推荐", {"budget": 15}, {"budget": 15}),
    ("预算30，想吃川菜", {"budget": 30, "cuisine": "川湘"}, {"budget": 30, "cuisine": "川湘"}),
    ("不要辣，清淡一点", {"max_spicy": 0, "exclude_heavy": True}, {"max_spicy": 0, "exclude_heavy": True}),
    ("微辣就行", {"max_spicy": 2}, {"max_spicy": 2}),
    ("想吃辣的", {"taste": ["辣"]}, {}),
    ("想吃重口过瘾的", {"taste": ["重口"]}, {}),
    ("减脂，清淡", {"goals": ["减脂"], "max_spicy": 1, "exclude_heavy": True}, {"max_spicy": 1, "exclude_heavy": True}),
    ("增肌高蛋白", {"goals": ["增肌"]}, {}),
    ("控糖，少油", {"goals": ["控糖"], "max_spicy": 1, "exclude_heavy": True}, {"max_spicy": 1, "exclude_heavy": True}),
    ("均衡点", {"goals": ["均衡"]}, {}),
    ("明天早餐吃什么", {"meal_period": "早餐"}, {}),
    ("午饭想吃面", {"meal_period": "午餐"}, {}),
    ("夜宵吃点", {"meal_period": "夜宵"}, {}),
    ("三个人吃", {"headcount": 3}, {}),
    ("一个人随便吃", {"headcount": 1}, {}),
    ("不吃花生和香菜", {"avoid_hard": ["花生", "香菜"]}, {"avoid": ["花生", "香菜"]}),
    ("忌口海鲜", {"avoid_hard": ["海鲜"]}, {"avoid": ["海鲜"]}),
    ("不想吃葱姜", {"avoid_hard": ["葱", "姜"]}, {"avoid": ["葱", "姜"]}),
    ("不爱吃洋葱", {"avoid_hard": ["洋葱"]}, {"avoid": ["洋葱"]}),
    ("粤菜，别太贵", {"cuisine": "粤式", "prefer_cheap": True}, {"budget": 20, "cuisine": "粤式"}),
    ("日料，预算50", {"cuisine": "日韩", "budget": 50}, {"budget": 50, "cuisine": "日韩"}),
    ("东北菜", {"cuisine": "东北"}, {"cuisine": "东北"}),
    ("云贵米线", {"cuisine": "云贵"}, {"cuisine": "云贵"}),
    ("换一个", {"action": "another"}, {}),
    ("为什么推荐这个", {"action": "explain"}, None),
    ("这个多少钱", {"action": "explain"}, None),
    ("胃不舒服想喝点暖的、清淡的", {"max_spicy": 1, "exclude_heavy": True}, {"max_spicy": 1, "exclude_heavy": True}),
    ("四个人聚餐，有人不吃辣", {"max_spicy": 0, "headcount": 4, "exclude_heavy": True}, {"max_spicy": 0, "exclude_heavy": True}),
    # 口语化边界（Alpha 回归补充）：问句里的「不辣」不能当忌辣；「不要太辣」是微辣而不是想吃辣
    ("这个辣不辣", {"action": "explain"}, None),
    ("为什么推荐辣椒炒蛋？辣不辣？多少钱？", {"action": "explain"}, None),
    ("为什么推荐辣椒炒蛋？想吃辣", {"action": "recommend", "taste": ["辣"]}, {}),
    ("不要太辣", {"max_spicy": 2}, {"max_spicy": 2}),
    ("不要放辣，随便推荐", {"max_spicy": 0, "exclude_heavy": True}, {"max_spicy": 0, "exclude_heavy": True}),
    ("不想吃太油的", {"max_spicy": 1, "exclude_heavy": True}, {"max_spicy": 1, "exclude_heavy": True}),
]


def dishes_ok(r: dict, cons: dict) -> tuple[bool, str]:
    entries = list(r.get("top") or [])
    if r.get("explore"):
        entries.append(r["explore"])
    if not entries:
        return False, "no cards"
    for e in entries:
        d = e.get("dish") or {}
        name = str(d.get("name") or "")
        tags = [str(t) for t in (d.get("tags") or [])]
        hay = name + " " + " ".join(tags)
        if "budget" in cons and d.get("price") is not None and float(d["price"]) > float(cons["budget"]) + 1e-6:
            return False, f"{name} price={d.get('price')} > {cons['budget']}"
        if "cuisine" in cons and d.get("cuisine") != cons["cuisine"]:
            return False, f"{name} cuisine={d.get('cuisine')} != {cons['cuisine']}"
        if "max_spicy" in cons and d.get("spicy") is not None and int(d["spicy"]) > int(cons["max_spicy"]):
            return False, f"{name} spicy={d.get('spicy')} > {cons['max_spicy']}"
        if cons.get("exclude_heavy"):
            if d.get("heaviness") == "heavy" or "油炸" in tags or "重口" in tags:
                return False, f"{name} heavy/fried"
        for w in cons.get("avoid") or []:
            if w in hay:
                return False, f"{name} contains {w}"
    return True, "ok"


def main() -> int:
    global BASE
    proc = None
    uid = None
    max_log_id = 0
    try:
        with appdb.cursor() as cur:
            cur.execute("SELECT COALESCE(MAX(id), 0) AS m FROM llm_call_log")
            max_log_id = int(cur.fetchone()["m"])
        proc = start_server()
        uname = "v4eval_" + secrets.token_hex(4)
        upw = secrets.token_urlsafe(9)
        st, reg = call("POST", "/api/auth/register", {"username": uname, "password": upw})
        if st != 201 or not isinstance(reg, dict) or not reg.get("token"):
            check("注册评测临时用户", False, f"status={st} body={reg}")
            return 1
        token = reg["token"]
        uid = int(reg["user"]["id"])
        st_p, prof_before = call("GET", "/api/profile", token=token)
        patch = {
            "hometown": "", "cuisine": "不限", "taste": [], "goals": [], "avoidHard": [], "avoidSoft": [],
            "budget": None, "mood": "", "headcount": 1, "diningCompanions": [], "portionSize": "中",
            "age": None, "gender": None, "meal_period": None,
        }
        st_u, prof_after = call("PUT", "/api/profile", patch, token=token)
        if st_u != 200:
            check("初始化评测画像", False, f"status={st_u} body={prof_after}")
            return 1

        for msg, expect, cons in CASES:
            st, r = call("POST", "/api/chat/recommend", {"message": msg, "opts": {}}, token=token)
            if st != 200 or not isinstance(r, dict):
                check(f"评测：{msg}", False, f"status={st}")
                continue
            intent = r.get("intent") or {}
            act = intent.get("action")
            want_act = expect.get("action", "recommend")
            c = intent.get("constraints") or {}
            ok = act == want_act
            details = []
            if ok:
                for k, v in expect.items():
                    if k == "action":
                        continue
                    if c.get(k) != v:
                        ok = False
                        details.append(f"{k}={c.get(k)!r} want={v!r}")
            if ok and cons is None:
                # 解释分支：不返回推荐卡，回复非空
                ok = r.get("strategy") == "explain" and r.get("dish") is None and not (r.get("top") or []) and bool(r.get("reply"))
                if not ok:
                    details.append(f"strategy={r.get('strategy')} dish={bool(r.get('dish'))} reply={str(r.get('reply'))[:30]}")
            elif ok and cons is not None:
                ok2, note2 = dishes_ok(r, cons)
                ok = ok2
                if not ok:
                    details.append(note2)
            check(f"评测：{msg}", ok, "; ".join(details))

        # 临时条件不能修改长期画像
        st_g, prof_end = call("GET", "/api/profile", token=token)
        check(
            f"{len(CASES)} 条临时条件全部未写回长期画像",
            st_g == 200 and (prof_end or {}).get("budget") == (prof_after or {}).get("budget")
            and (prof_end or {}).get("avoidHard") == (prof_after or {}).get("avoidHard")
            and (prof_end or {}).get("headcount") == (prof_after or {}).get("headcount"),
            f"budget={prof_end.get('budget')} avoid={prof_end.get('avoidHard')} headcount={prof_end.get('headcount')}",
        )
    finally:
        if proc is not None:
            try:
                proc.terminate()
                proc.wait(timeout=5)
            except Exception:
                try:
                    proc.kill()
                except Exception:
                    pass
        cleanup_user(uid, max_log_id)

    passed = sum(1 for _, ok, _ in RESULTS if ok)
    print(f"\n合计 {passed}/{len(RESULTS)} 通过")
    return 0 if passed == len(RESULTS) and len(RESULTS) == len(CASES) + 1 else 1


if __name__ == "__main__":
    raise SystemExit(main())
