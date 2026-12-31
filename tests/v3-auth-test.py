"""V3-d 配置隔离（最小用户体系）接口测试（零依赖 + venv 的 fastapi/uvicorn/pymysql）。

跑法（仓库根目录）：
    backend\\.venv\\Scripts\\python.exe tests\\v3-auth-test.py

覆盖 docs/02-规划与手册/37-企业级要素补充-调用治理与配置隔离.md §一 验收 1~6：
- 注册 A/B、登录、/me、重复用户名 409、弱密码 422、错密码 401（统一文案）
- A/B 偏好（忌口）与历史互不可见；A 能看到自己的；匿名仍是默认用户（Axuan）旧行为
- 错 token / 过期 token 按匿名回落（不 500）；logout 后旧 token 失效
- 响应不回显 password_hash / token 不写日志（代码走查 + 响应断言）
- 收尾：删两个测试用户（级联/显式清理）、Axuan 画像恢复原值、dishes 仍 1000
退出码 0 = 全过，1 = 有失败。
"""

from __future__ import annotations

import json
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
        with urllib.request.urlopen(req) as r:
            raw = r.read().decode("utf-8")
            try:
                parsed = json.loads(raw) if raw.strip() else None
            except Exception:
                parsed = raw
            return r.status, parsed
    except urllib.error.HTTPError as e:
        raw = e.read().decode("utf-8")
        try:
            return e.code, json.loads(raw)
        except Exception:
            return e.code, raw


def cleanup_users(uids: list[int]) -> None:
    if not uids:
        return
    with appdb.cursor(commit=True) as cur:
        for uid in uids:
            cur.execute("DELETE FROM pick_history WHERE user_id = %s", (uid,))
            cur.execute("DELETE FROM user_sessions WHERE user_id = %s", (uid,))
            cur.execute(
                "DELETE cat FROM companion_avoid_tags cat JOIN dining_companions c ON c.id = cat.companion_id "
                "WHERE c.user_id = %s",
                (uid,),
            )
            cur.execute("DELETE FROM dining_companions WHERE user_id = %s", (uid,))
            cur.execute("DELETE FROM user_preference_tags WHERE user_id = %s", (uid,))
            cur.execute("DELETE FROM user_profiles WHERE user_id = %s", (uid,))
            cur.execute("DELETE FROM users WHERE id = %s", (uid,))


def main() -> int:
    global BASE
    port = free_port()
    BASE = f"http://127.0.0.1:{port}"
    proc = subprocess.Popen(
        [sys.executable, "-m", "uvicorn", "main:app", "--host", "127.0.0.1", "--port", str(port)],
        cwd=str(ROOT / "backend"),
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    )
    uids: list[int] = []
    orig_anon = None
    try:
        ready = False
        for _ in range(60):
            try:
                st, _ = call("GET", "/api/health")
                if st == 200:
                    ready = True
                    break
            except Exception:
                pass
            time.sleep(0.2)
        if not ready:
            print("后端没起来，测试中止")
            return 1

        # 0) OpenAPI 含 auth 路径；匿名默认画像快照
        st, spec = call("GET", "/openapi.json")
        paths = set((spec or {}).get("paths", {}).keys())
        need = {"/api/auth/register", "/api/auth/login", "/api/auth/logout", "/api/auth/me"}
        check("OpenAPI 含 /api/auth/* 四个路径", st == 200 and need.issubset(paths),
              "缺: " + str(sorted(need - paths)) if not need.issubset(paths) else "")
        st, orig_anon = call("GET", "/api/profile")
        check("匿名 GET /api/profile 仍可用（旧行为）", st == 200 and isinstance(orig_anon, dict))

        # 1) 注册 A、B（随机后缀，密码随机 12 位；不打印密码/token）
        suffix = secrets.token_hex(4)
        user_a = f"v3a_{suffix}"
        user_b = f"v3b_{suffix}"
        pw_a = secrets.token_urlsafe(9)
        pw_b = secrets.token_urlsafe(9)

        st, reg_a = call("POST", "/api/auth/register", {"username": user_a, "password": pw_a})
        ok_a = st == 201 and isinstance(reg_a, dict) and reg_a.get("token") and reg_a.get("user", {}).get("username") == user_a
        check("POST /api/auth/register A -> 201 {user, token}", bool(ok_a), f"status={st}")
        check("注册响应不含 password_hash", "password_hash" not in json.dumps(reg_a, ensure_ascii=False))
        token_a = reg_a.get("token") if ok_a else None
        if ok_a:
            uids.append(reg_a["user"]["id"])

        st, reg_b = call("POST", "/api/auth/register", {"username": user_b, "password": pw_b})
        ok_b = st == 201 and isinstance(reg_b, dict) and reg_b.get("token") and reg_b.get("user", {}).get("username") == user_b
        check("POST /api/auth/register B -> 201 {user, token}", bool(ok_b), f"status={st}")
        token_b = reg_b.get("token") if ok_b else None
        if ok_b:
            uids.append(reg_b["user"]["id"])
        check("A/B 用户 id 不同", bool(ok_a and ok_b and reg_a["user"]["id"] != reg_b["user"]["id"]))

        # 注册校验：重复用户名 409、弱密码 422、少字段 422
        st, _ = call("POST", "/api/auth/register", {"username": user_a, "password": "another-pass-1"})
        check("重复用户名注册 -> 409", st == 409, f"status={st}")
        st, _ = call("POST", "/api/auth/register", {"username": f"v3c_{suffix}", "password": "123"})
        check("密码 <6 位注册 -> 422", st == 422, f"status={st}")

        # 登录：正确 200、错密码 401 统一文案、不存在用户 401 同文案
        st, login_a = call("POST", "/api/auth/login", {"username": user_a, "password": pw_a})
        check("POST /api/auth/login 正确 -> 200 且带 token", st == 200 and bool(login_a.get("token")) and login_a.get("user", {}).get("username") == user_a)
        token_a2 = login_a.get("token") if st == 200 else None
        st, wrong1 = call("POST", "/api/auth/login", {"username": user_a, "password": "wrong-password"})
        st2, wrong2 = call("POST", "/api/auth/login", {"username": f"no_such_{suffix}", "password": "wrong-password"})
        check("错密码 / 不存在用户都 401 且文案一致",
              st == 401 and st2 == 401
              and isinstance(wrong1, dict) and isinstance(wrong2, dict)
              and wrong1.get("detail") == wrong2.get("detail") == "用户名或密码错误",
              f"status={st}/{st2}")
        # 未设密码的老用户（Axuan, password_hash NULL）不能登录
        with appdb.cursor() as cur:
            cur.execute("SELECT username FROM users WHERE password_hash IS NULL ORDER BY id LIMIT 1")
            legacy = cur.fetchone()
        if legacy:
            st, _ = call("POST", "/api/auth/login", {"username": legacy["username"], "password": "whatever-123"})
            check("未设密码老用户登录 -> 401", st == 401, f"status={st}")

        if not (token_a and token_b):
            print("注册失败，后续隔离用例跳过")
            return 1

        # /me
        st, me_a = call("GET", "/api/auth/me", token=token_a)
        check("GET /api/auth/me（A token）-> 200 {id, username}", st == 200 and me_a.get("username") == user_a and me_a.get("id") == reg_a["user"]["id"])
        st, me_none = call("GET", "/api/auth/me")
        check("GET /api/auth/me（无 token）-> 401", st == 401, f"status={st}")

        # 2) 隔离：A 改画像（忌口香菜、心情低落）→ B 读仍是默认
        st, pa = call("PUT", "/api/profile", {"avoidHard": ["香菜"], "mood": "低落"}, token=token_a)
        check("A 带 token PUT /api/profile（香菜 / 低落）-> 200 且写入",
              st == 200 and pa.get("avoidHard") == ["香菜"] and pa.get("mood") == "低落",
              f"status={st}")
        st, pb = call("GET", "/api/profile", token=token_b)
        check("B 读 /api/profile 仍是默认（无香菜、无低落）",
              st == 200 and pb.get("avoidHard") == [] and pb.get("mood") != "低落",
              f"status={st}")
        # B 也写一个不同的忌口，验证双向不串
        st, pb2 = call("PUT", "/api/profile", {"avoidHard": ["花生"]}, token=token_b)
        st, pa2 = call("GET", "/api/profile", token=token_a)
        check("B 写忌口「花生」后 A 仍只看到「香菜」",
              st == 200 and pa2.get("avoidHard") == ["香菜"], f"A={pa2.get('avoidHard')}")

        # 3) A 带 token 看到自己；不带 token 是默认用户（Axuan）旧画像
        check("A 带 token 读到自己画像（含香菜）", st == 200 and "香菜" in (pa2.get("avoidHard") or []))
        st, anon_now = call("GET", "/api/profile")
        check("不带 token 读画像 == 默认用户（Axuan）快照，未被 A 污染",
              st == 200 and anon_now == orig_anon,
              "" if anon_now == orig_anon else f"anon_avoid={anon_now.get('avoidHard')} orig={orig_anon.get('avoidHard')}")

        # 4) 错 token / 过期 token → 匿名回落（不 500）；logout 后旧 token 失效
        st, bad = call("GET", "/api/profile", token="not-a-real-token")
        check("错 token 按匿名回落（200 且等于默认画像）", st == 200 and bad == orig_anon, f"status={st}")
        exp_token = secrets.token_urlsafe(32)
        with appdb.cursor(commit=True) as cur:
            cur.execute(
                "INSERT INTO user_sessions (token, user_id, expires_at) VALUES (%s, %s, DATE_SUB(NOW(), INTERVAL 1 DAY))",
                (exp_token, reg_a["user"]["id"]),
            )
        st, exp_prof = call("GET", "/api/profile", token=exp_token)
        st_me, _ = call("GET", "/api/auth/me", token=exp_token)
        check("过期 token 按匿名回落（profile 200 默认画像；/me 401）",
              st == 200 and exp_prof == orig_anon and st_me == 401, f"status={st}/{st_me}")

        # 旧 token（第一次注册拿到的）登出：logout 后 me 401，旧 token 也不再代表 A
        st, lo = call("POST", "/api/auth/logout", token=token_a)
        check("POST /api/auth/logout -> {ok:true}", st == 200 and isinstance(lo, dict) and lo.get("ok") is True)
        st_me_after, _ = call("GET", "/api/auth/me", token=token_a)
        st, prof_after = call("GET", "/api/profile", token=token_a)
        check("logout 后旧 token 失效（/me 401；profile 回落匿名）",
              st == 200 and prof_after == orig_anon and st_me_after == 401, f"status={st}/{st_me_after}")
        # 第二次登录的 token 仍然有效（A 会话被单独注销）
        st, prof_a2 = call("GET", "/api/profile", token=token_a2)
        check("登出只注销当前会话，A 另一个 token 仍有效", st == 200 and prof_a2.get("avoidHard") == ["香菜"])

        # 5) A / B 的 /api/history 互不可见
        st, a_hist = call("GET", "/api/history", token=token_a2)
        st2, b_hist = call("GET", "/api/history", token=token_b)
        st3, anon_hist = call("GET", "/api/history")
        check("A/B/匿名历史初始各自独立",
              st == 200 and st2 == 200 and st3 == 200
              and a_hist.get("history") == [] and b_hist.get("history") == [] and isinstance(anon_hist.get("history"), list))
        st, push = call("POST", "/api/history", {"name": "麻辣烫", "source": "rule", "strategy": "exploit", "reason": "auth-test"}, token=token_a2)
        check("A 带 token 写历史 -> 200 且最新为麻辣烫", st == 200 and push.get("history", [None])[0] == "麻辣烫")
        st, a_hist2 = call("GET", "/api/history", token=token_a2)
        st2, b_hist2 = call("GET", "/api/history", token=token_b)
        check("A 能看到自己的历史；B 仍为空（互不可见）",
              st == 200 and st2 == 200 and a_hist2.get("history") == ["麻辣烫"] and b_hist2.get("history") == [])

        # 5) 登录频率限制（M3-e）：同一 IP+用户名 5 分钟内失败 ≥10 次 → 429；成功登录清零
        rl_user = f"v3rl_{suffix}"
        last_st = None
        for _ in range(10):
            last_st, _ = call("POST", "/api/auth/login", {"username": rl_user, "password": "wrong-password"})
        st_rl, rl_body = call("POST", "/api/auth/login", {"username": rl_user, "password": "wrong-password"})
        check("同一用户名连续 10 次失败后第 11 次 -> 429 登录限流",
              last_st == 401 and st_rl == 429
              and isinstance(rl_body, dict) and rl_body.get("detail") == "登录尝试过多，请稍后再试",
              f"10th={last_st} 11th={st_rl}")
        # 成功登录清零：B 先错 9 次（仍 401），随后正确登录 200，再错 1 次仍 401（不是 429）
        b_wrong_sts = []
        for _ in range(9):
            st_w, _ = call("POST", "/api/auth/login", {"username": user_b, "password": "wrong-password"})
            b_wrong_sts.append(st_w)
        st_b_ok, login_b = call("POST", "/api/auth/login", {"username": user_b, "password": pw_b})
        st_b_after, _ = call("POST", "/api/auth/login", {"username": user_b, "password": "wrong-password"})
        check("成功登录后清空失败计数（再错 1 次仍 401，不是 429）",
              all(x == 401 for x in b_wrong_sts) and st_b_ok == 200
              and bool(isinstance(login_b, dict) and login_b.get("token")) and st_b_after == 401,
              f"9wrong={set(b_wrong_sts)} ok={st_b_ok} after={st_b_after}")

        # 收尾前：dishes 仍 2000
        st, dishes = call("GET", "/api/dishes")
        check("菜品列表仍 2000 道（未受影响）", st == 200 and isinstance(dishes, list) and len(dishes) == 2000)

    finally:
        # 1) 删测试用户（显式按序清，避免 FK 级联差异）
        try:
            cleanup_users(uids)
        except Exception as e:
            print("清理测试用户失败:", e)
        # 2) 恢复默认用户画像（如果被测试意外改动）
        if orig_anon is not None:
            try:
                call("PUT", "/api/profile", orig_anon)
            except Exception:
                pass
        # 3) 确认无残留
        if uids:
            try:
                with appdb.cursor() as cur:
                    marks = ",".join(["%s"] * len(uids))
                    cur.execute(f"SELECT COUNT(*) c FROM users WHERE id IN ({marks})", uids)
                    left = cur.fetchone()["c"]
                    print(f"清理检查：测试用户残留 {left} 个")
            except Exception:
                pass
        proc.terminate()
        try:
            proc.wait(timeout=5)
        except Exception:
            proc.kill()

    passed = sum(1 for _, ok, _ in RESULTS if ok)
    print(f"\n合计 {passed}/{len(RESULTS)} 通过")
    return 0 if passed == len(RESULTS) else 1


if __name__ == "__main__":
    sys.exit(main())
