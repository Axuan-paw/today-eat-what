"""V4.3 账户安全测试：修改密码 / 密保问题设置 / 提问认证重置密码。

跑法（仓库根目录）：
    backend\\.venv\\Scripts\\python.exe tests\\v7-account-security-test.py

覆盖：
1. 修改密码：未登录 401；当前密码错 401；新密码过短 422；新旧相同 400；成功后当前会话保留、其他会话失效、旧密码失效、新密码可登录
2. 密保问题：未登录 401；空问题/空答案 422；设置成功只返回问题、不返回答案/哈希；DB 只存 PBKDF2 哈希
3. 查询密保问题：存在返回问题、不返回答案；无密保返回 has_security_question=false；不存在 404
4. 用密保答案重置密码：未设置密保 400；答案错误 401；新密码过短 422；答案忽略大小写/首尾及中间多余空格；成功后所有会话失效、旧密码失效、新密码可登录
5. 重置接口失败限流：10 次失败后第 11 次 429
6. 收尾：清理测试用户与会话；不影响现有账号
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
BASE = ""


def check(name: str, cond: bool, note: str = "") -> None:
    RESULTS.append((name, bool(cond), note))
    print(("PASS" if cond else "FAIL") + " | " + name + ((" | " + note) if note else ""))


def free_port() -> int:
    s = socket.socket()
    s.bind(("127.0.0.1", 0))
    port = s.getsockname()[1]
    s.close()
    return port


def call(method: str, path: str, body=None, token: str | None = None, timeout: int = 20):
    data = json.dumps(body, ensure_ascii=False).encode("utf-8") if body is not None else None
    h = {"Content-Type": "application/json"} if body is not None else {}
    if token:
        h["Authorization"] = "Bearer " + token
    req = urllib.request.Request(BASE + path, data=data, method=method, headers=h)
    try:
        with urllib.request.urlopen(req, timeout=timeout) as r:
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
    run_id = secrets.token_hex(4)
    suffix = run_id
    uids: list[int] = []
    try:
        ready = False
        for _ in range(80):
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

        st, spec = call("GET", "/openapi.json")
        paths = set((spec or {}).get("paths", {}).keys())
        need = {
            "/api/auth/change-password",
            "/api/auth/security-question",
            "/api/auth/reset-password",
        }
        check("OpenAPI 含 V4.3 新增三个账户安全路径", st == 200 and need.issubset(paths),
              "缺: " + str(sorted(need - paths)) if not need.issubset(paths) else "")

        # ---------- 1. 注册 + 修改密码 ----------
        user_a = f"v7a_{suffix}"
        pw1 = "old-pass-" + run_id
        pw2 = "new-pass-" + run_id
        pw3 = "reset-pass-" + run_id
        st, reg = call("POST", "/api/auth/register", {"username": user_a, "password": pw1})
        ok_reg = st == 201 and isinstance(reg, dict) and reg.get("token")
        check("注册临时用户 A -> 201，初始无密保问题", ok_reg and reg.get("user", {}).get("has_security_question") is False
              and reg.get("user", {}).get("security_question") is None, f"status={st}")
        if not ok_reg:
            return 1
        uid_a = int(reg["user"]["id"])
        uids.append(uid_a)
        tok_a1 = reg["token"]
        st, login2 = call("POST", "/api/auth/login", {"username": user_a, "password": pw1})
        tok_a2 = login2.get("token") if st == 200 else None
        check("同账号第二次登录得到第二个会话", bool(tok_a2 and tok_a2 != tok_a1))

        st, _ = call("POST", "/api/auth/change-password", {"old_password": pw1, "new_password": pw2})
        check("修改密码：未登录 -> 401", st == 401, f"status={st}")
        st, _ = call("POST", "/api/auth/change-password", {"old_password": "wrong-old", "new_password": pw2}, token=tok_a1)
        check("修改密码：当前密码错误 -> 401", st == 401, f"status={st}")
        st, _ = call("POST", "/api/auth/change-password", {"old_password": pw1, "new_password": "123"}, token=tok_a1)
        check("修改密码：新密码 <6 位 -> 422", st == 422, f"status={st}")
        st, same_body = call("POST", "/api/auth/change-password", {"old_password": pw1, "new_password": pw1}, token=tok_a1)
        check("修改密码：新旧密码相同 -> 400", st == 400, f"status={st}")
        st, ch = call("POST", "/api/auth/change-password", {"old_password": pw1, "new_password": pw2}, token=tok_a1)
        check("修改密码：正确 -> 200 {ok:true}", st == 200 and isinstance(ch, dict) and ch.get("ok") is True,
              f"status={st}")
        st_me1, me1 = call("GET", "/api/auth/me", token=tok_a1)
        st_me2, _ = call("GET", "/api/auth/me", token=tok_a2)
        check("修改密码后：当前会话仍有效，其他设备会话失效", st_me1 == 200 and st_me2 == 401,
              f"current={st_me1} other={st_me2}")
        st_old, _ = call("POST", "/api/auth/login", {"username": user_a, "password": pw1})
        st_new, login_new = call("POST", "/api/auth/login", {"username": user_a, "password": pw2})
        check("修改密码后：旧密码登录 401、新密码登录 200", st_old == 401 and st_new == 200 and bool(login_new.get("token")),
              f"old={st_old} new={st_new}")
        tok_a3 = login_new.get("token") if st_new == 200 else None

        # ---------- 2. 设置密保问题 ----------
        st, _ = call("PUT", "/api/auth/security-question", {"question": "Q?", "answer": "A"})
        check("设置密保问题：未登录 -> 401", st == 401, f"status={st}")
        st, _ = call("PUT", "/api/auth/security-question", {"question": "   ", "answer": "A"}, token=tok_a1)
        check("设置密保问题：空问题 -> 422", st == 422, f"status={st}")
        st, _ = call("PUT", "/api/auth/security-question", {"question": "Q?", "answer": "   "}, token=tok_a1)
        check("设置密保问题：空答案 -> 422", st == 422, f"status={st}")
        q_text = "我第一只宠物叫什么？"
        a_text = "  My Cat  "
        st, sq = call("PUT", "/api/auth/security-question", {"question": q_text, "answer": a_text}, token=tok_a1)
        sq_text = json.dumps(sq, ensure_ascii=False)
        check("设置密保问题：成功、返回问题且不回显答案/哈希", st == 200 and isinstance(sq, dict)
              and sq.get("ok") is True and sq.get("question") == q_text
              and "answer" not in sq_text and "pbkdf2" not in sq_text and "My Cat" not in sq_text,
              f"status={st} keys={sorted(sq.keys()) if isinstance(sq, dict) else '?'}")
        with appdb.cursor() as cur:
            cur.execute(
                "SELECT security_question, security_answer_hash FROM users WHERE id = %s", (uid_a,)
            )
            row = cur.fetchone()
        ans_hash = row.get("security_answer_hash") or ""
        check("数据库中：密保问题存文本，答案只存 PBKDF2 哈希且不含明文",
              row.get("security_question") == q_text and ans_hash.startswith("pbkdf2$")
              and "My Cat" not in ans_hash and "my cat" not in ans_hash.lower(),
              f"hash_prefix={ans_hash[:10]}...")
        st, me2 = call("GET", "/api/auth/me", token=tok_a1)
        check("GET /me 返回 has_security_question=true 与问题文本，不含答案哈希",
              st == 200 and me2.get("has_security_question") is True and me2.get("security_question") == q_text
              and "security_answer_hash" not in json.dumps(me2, ensure_ascii=False))

        # ---------- 3. 查询密保问题 ----------
        st, qr = call("GET", f"/api/auth/security-question?username={user_a}")
        check("按用户名查询密保问题 -> 200 只返回问题、无答案/哈希",
              st == 200 and isinstance(qr, dict) and qr.get("has_security_question") is True
              and qr.get("question") == q_text and "answer" not in json.dumps(qr, ensure_ascii=False).lower())
        st, qr_no = call("GET", f"/api/auth/security-question?username=v7no_{suffix}")
        check("查询不存在的用户名 -> 404", st == 404, f"status={st}")

        user_b = f"v7b_{suffix}"
        st, reg_b = call("POST", "/api/auth/register", {"username": user_b, "password": "pass-b-" + run_id})
        ok_b = st == 201 and isinstance(reg_b, dict) and reg_b.get("token")
        if ok_b:
            uids.append(int(reg_b["user"]["id"]))
            tok_b = reg_b["token"]
        else:
            tok_b = None
        st, qr_none = call("GET", f"/api/auth/security-question?username={user_b}")
        check("未设置密保的账号查询 -> has_security_question=false、question=null",
              st == 200 and qr_none.get("has_security_question") is False and qr_none.get("question") is None,
              f"status={st}")
        st, reset_none = call(
            "POST", "/api/auth/reset-password",
            {"username": user_b, "answer": "any", "new_password": pw3},
        )
        check("未设置密保的账号重置密码 -> 400", st == 400, f"status={st}")

        # ---------- 4. 用密保答案重置密码 ----------
        st, _ = call(
            "POST", "/api/auth/reset-password",
            {"username": user_a, "answer": "wrong-answer", "new_password": pw3},
        )
        check("密保答案错误 -> 401", st == 401, f"status={st}")
        st, _ = call(
            "POST", "/api/auth/reset-password",
            {"username": user_a, "answer": a_text, "new_password": "123"},
        )
        check("重置密码：新密码 <6 位 -> 422", st == 422, f"status={st}")
        # 答案归一化：大小写、首尾空格、中间多空格都应通过
        st, rs = call(
            "POST", "/api/auth/reset-password",
            {"username": user_a, "answer": "  my   cat  ", "new_password": pw3},
        )
        check("密保答案正确（忽略大小写与多余空白）-> 200 {ok:true}", st == 200 and isinstance(rs, dict) and rs.get("ok") is True,
              f"status={st}")
        st_me_old, _ = call("GET", "/api/auth/me", token=tok_a1)
        st_me_old3, _ = call("GET", "/api/auth/me", token=tok_a3)
        check("重置密码后：该账号所有旧会话失效", st_me_old == 401 and st_me_old3 == 401,
              f"{st_me_old}/{st_me_old3}")
        st_pw2, _ = call("POST", "/api/auth/login", {"username": user_a, "password": pw2})
        st_pw3, login3 = call("POST", "/api/auth/login", {"username": user_a, "password": pw3})
        check("重置密码后：旧密码登录 401、新密码登录 200", st_pw2 == 401 and st_pw3 == 200 and bool(login3.get("token")),
              f"old={st_pw2} new={st_pw3}")

        # 密保问题可更新，更新后旧答案失效、新答案生效
        tok_a4 = login3.get("token")
        st, sq2 = call("PUT", "/api/auth/security-question", {"question": "第二问？", "answer": "second"}, token=tok_a4)
        st, qr2 = call("GET", f"/api/auth/security-question?username={user_a}")
        check("密保问题可更新：新问题生效", st == 200 and sq2.get("ok") is True and qr2.get("question") == "第二问？",
              f"question={qr2.get('question') if isinstance(qr2, dict) else '?'}")

        # ---------- 5. 重置接口失败限流 ----------
        rl_user = f"v7rl_{suffix}"
        last_st = None
        for _ in range(10):
            last_st, _ = call(
                "POST", "/api/auth/reset-password",
                {"username": rl_user, "answer": "x", "new_password": pw3},
            )
        st_rl, _ = call(
            "POST", "/api/auth/reset-password",
            {"username": rl_user, "answer": "x", "new_password": pw3},
        )
        check("重置接口 10 次失败后第 11 次 -> 429", last_st == 401 and st_rl == 429, f"{last_st}/{st_rl}")

        # ---------- 6. 回归：不影响匿名 / 菜品 ----------
        st, dishes = call("GET", "/api/dishes")
        check("菜品列表仍 2000 道", st == 200 and isinstance(dishes, list) and len(dishes) == 2000,
              f"count={len(dishes) if isinstance(dishes, list) else '?'}")
    finally:
        try:
            cleanup_users(uids)
        except Exception as e:
            print("清理测试用户失败:", e)
        try:
            with appdb.cursor() as cur:
                cur.execute("SELECT COUNT(*) c FROM users WHERE username LIKE %s OR username LIKE %s OR username LIKE %s",
                            (f"v7a_{suffix}", f"v7b_{suffix}", f"v7rl_{suffix}"))
                left = int(cur.fetchone()["c"])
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
