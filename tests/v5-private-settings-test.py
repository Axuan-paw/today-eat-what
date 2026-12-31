"""V4.1 模型配置隐私化测试：登录用户私有表隔离 / 匿名 30 分钟内存暂存 / 认领 / Key 不回显。

跑法（仓库根目录）：
    backend\\.venv\\Scripts\\python.exe tests\\v5-private-settings-test.py

覆盖：
1. 匿名保存 Key：只进服务端内存（不写 .env / user_private_settings），GET 不回显 Key，不同 X-Anon-Id 隔离
2. 匿名临时 Key 实际用于模型请求（本地假 OpenAI-compatible HTTP 服务抓 Authorization 头）
3. 匿名立即清理（DELETE /temp）、页面离开 beacon 清理（POST /temp/close）、延长（/temp/extend）、TTL 到期自动清理（测试设 3 秒）
4. 登录用户 A/B：整套配置与 Key 写 user_private_settings（数据库私有表），A/B 隔离，各自请求用各自 Key；无配置用户不回落部署默认 Key
5. 登录认领匿名临时配置：写入账号表、删除匿名桶；账号已有 Key 不覆盖；账号已有配置行但缺 Key 时登录自动补全（不覆盖已有 Key）；无临时配置返回 no_temp
6. Key 不回显 / 不写 llm_call_log；测试结束清理临时用户/日志并验证 .env 字节级不变
退出码 0 = 全过，1 = 有失败。
"""

from __future__ import annotations

import json
import os
import secrets
import socket
import subprocess
import sys
import threading
import time
import urllib.error
import urllib.request
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "backend"))

from app import auth as app_auth  # noqa: E402
from app import db as appdb  # noqa: E402
from app import settings as app_settings  # noqa: E402

if hasattr(sys.stdout, "reconfigure"):
    sys.stdout.reconfigure(encoding="utf-8")

ENV_FILE = ROOT / "backend" / ".env"
RESULTS: list[tuple[str, bool, str]] = []
BASE = ""
FAKE_REQS: list[dict] = []
FAKE_LOCK = threading.Lock()


def check(name: str, cond: bool, note: str = "") -> None:
    RESULTS.append((name, bool(cond), note))
    print(("PASS" if cond else "FAIL") + " | " + name + ((" | " + note) if note else ""))


def free_port() -> int:
    s = socket.socket()
    s.bind(("127.0.0.1", 0))
    port = s.getsockname()[1]
    s.close()
    return port


def call(method: str, path: str, body=None, token: str | None = None, anon: str | None = None, timeout: int = 30):
    data = json.dumps(body, ensure_ascii=False).encode("utf-8") if body is not None else None
    h = {"Content-Type": "application/json"} if body is not None else {}
    if token:
        h["Authorization"] = "Bearer " + token
    if anon:
        h["X-Anon-Id"] = anon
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


class FakeLLMHandler(BaseHTTPRequestHandler):
    def log_message(self, fmt, *args):  # noqa: N802
        return

    def do_POST(self):  # noqa: N802
        n = int(self.headers.get("Content-Length") or 0)
        raw = self.rfile.read(n) if n else b"{}"
        try:
            payload = json.loads(raw.decode("utf-8"))
        except Exception:
            payload = {}
        with FAKE_LOCK:
            FAKE_REQS.append(
                {
                    "path": self.path,
                    "authorization": self.headers.get("Authorization") or "",
                    "model": payload.get("model") or "",
                }
            )
        resp = {
            "id": "chatcmpl-v5-test",
            "object": "chat.completion",
            "choices": [
                {"index": 0, "message": {"role": "assistant", "content": "ok"}, "finish_reason": "stop"}
            ],
            "usage": {"prompt_tokens": 7, "completion_tokens": 1, "total_tokens": 8},
        }
        data = json.dumps(resp, ensure_ascii=False).encode("utf-8")
        self.send_response(200)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)


def last_fake() -> dict:
    with FAKE_LOCK:
        return dict(FAKE_REQS[-1]) if FAKE_REQS else {}


def register(username: str) -> tuple[int, str]:
    st, body = call("POST", "/api/auth/register", {"username": username, "password": "pass123456"})
    assert st in (200, 201) and isinstance(body, dict) and body.get("token"), f"注册失败：{st} {body}"
    return int(body["user"]["id"]), str(body["token"])


def private_count() -> int:
    with appdb.cursor() as cur:
        cur.execute("SELECT COUNT(*) AS c FROM user_private_settings")
        return int(cur.fetchone()["c"])


def cleanup_users(usernames: list[str]) -> None:
    if not usernames:
        return
    with appdb.cursor(commit=True) as cur:
        for name in usernames:
            cur.execute("DELETE FROM users WHERE username = %s", (name,))


def main() -> int:
    global BASE
    env_bytes_before = ENV_FILE.read_bytes() if ENV_FILE.exists() else b""
    run_id = secrets.token_hex(4)
    usernames: list[str] = []
    temp_cleanup: list[tuple[str | None, str]] = []
    max_log_id = 0
    with appdb.cursor() as cur:
        cur.execute("SELECT COALESCE(MAX(id), 0) AS m FROM llm_call_log")
        max_log_id = int(cur.fetchone()["m"])
        cur.execute("SHOW COLUMNS FROM llm_call_log")
        log_cols = [r["Field"].lower() for r in cur.fetchall()]
    baseline_private = private_count()
    check("前置：llm_call_log 不含 key 类字段", not any("key" in c for c in log_cols), str(log_cols))

    fake_port = free_port()
    httpd = ThreadingHTTPServer(("127.0.0.1", fake_port), FakeLLMHandler)
    threading.Thread(target=httpd.serve_forever, daemon=True).start()
    fake_base = f"http://127.0.0.1:{fake_port}/v1"

    port = free_port()
    BASE = f"http://127.0.0.1:{port}"
    env = os.environ.copy()
    for k in (
        "LLM_PROVIDER", "LLM_BASE_URL", "LLM_MODEL", "LLM_API_KEY", "LLM_MOCK_MODE",
        "VISION_PROVIDER", "VISION_MODEL", "VISION_BASE_URL", "VISION_API_KEY",
    ):
        env.pop(k, None)
    env.update(
        {
            "LLM_ANON_KEY_TTL_SECONDS": "3",
            "LLM_RATE_LIMIT_PER_MIN": "1000",
            "LLM_MAX_CONCURRENCY": "8",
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
    try:
        for _ in range(80):
            try:
                st, body = call("GET", "/api/health")
                if st == 200 and isinstance(body, dict) and body.get("status") == "ok":
                    break
            except Exception:
                pass
            time.sleep(0.2)
        else:
            raise RuntimeError("后端没起来")
        check("V4.1 测试后端启动（无环境变量覆盖，TTL=3s 便于验证自动清理）", True)

        # ---------- 1. 匿名临时 Key：只进内存、不写 .env、不写库、不回显、分桶隔离 ----------
        st, body = call("GET", "/api/settings/llm", anon="anon-v5-default-" + run_id)
        check("匿名未保存 Key：GET 默认本地（scope=default / provider=ollama / 部署无 Key）且不回显 Key",
              st == 200 and body.get("scope") == "default" and body.get("provider") == "ollama"
              and body.get("api_key_set") is False and body.get("deployment_provider") == "ollama"
              and body.get("deployment_key_set") is False and "api_key" not in body,
              f"provider={body.get('provider')} dep_key={body.get('deployment_key_set')}")

        anon_x = "anon-v5-x-" + run_id
        anon_y = "anon-v5-y-" + run_id
        temp_cleanup.append((anon_x, "anon"))
        temp_cleanup.append((anon_y, "anon"))
        key_x = "sk-v5-anon-x-" + run_id
        key_y = "sk-v5-anon-y-" + run_id
        st, body = call(
            "PUT", "/api/settings/llm",
            {"provider": "custom", "base_url": fake_base, "model": "fake-anon-x", "api_key": key_x},
            anon=anon_x,
        )
        body_text = json.dumps(body, ensure_ascii=False)
        check("匿名 PUT 保存 Key：只存内存（scope=anonymous）、Key 不回显、TTL≤3 秒",
              st == 200 and body.get("scope") == "anonymous" and body.get("api_key_set") is True
              and isinstance(body.get("expires_in"), int) and 0 < body["expires_in"] <= 3
              and key_x not in body_text,
              f"scope={body.get('scope')} expires_in={body.get('expires_in')}")
        check("匿名保存后：不写 user_private_settings（DB 行数不变）", private_count() == baseline_private,
              f"count={private_count()} baseline={baseline_private}")
        check("匿名保存后：backend/.env 字节未变", (ENV_FILE.read_bytes() if ENV_FILE.exists() else b"") == env_bytes_before)

        st, bx = call("GET", "/api/settings/llm", anon=anon_x)
        st2, by = call("GET", "/api/settings/llm", anon=anon_y)
        check("匿名桶隔离：X 读到自己的临时配置（scope=anonymous/Key set），Y 仍为默认（scope=default）",
              st == 200 and bx.get("scope") == "anonymous" and bx.get("api_key_set") is True
              and bx.get("model") == "fake-anon-x" and "api_key" not in bx
              and st2 == 200 and by.get("scope") == "default",
              f"X={bx.get('scope')}/{bx.get('model')} Y={by.get('scope')}")

        st, btest = call("POST", "/api/settings/llm/test", {}, anon=anon_x)
        lf = last_fake()
        check("匿名临时 Key 实际用于模型请求（Authorization=Bearer 匿名 Key，base_url 生效）",
              st == 200 and btest.get("ok") is True and lf.get("authorization") == "Bearer " + key_x
              and lf.get("model") == "fake-anon-x",
              f"ok={btest.get('ok')} model={lf.get('model')} auth={lf.get('authorization')[:15]}...")

        st, body = call(
            "PUT", "/api/settings/llm",
            {"provider": "custom", "base_url": fake_base, "model": "fake-anon-y", "api_key": key_y},
            anon=anon_y,
        )
        st, btest_y = call("POST", "/api/settings/llm/test", {}, anon=anon_y)
        lf_y = last_fake()
        st, btest_x2 = call("POST", "/api/settings/llm/test", {}, anon=anon_x)
        lf_x2 = last_fake()
        check("匿名 X/Y 各自用自己的 Key（互不串用）",
              btest_y.get("ok") is True and lf_y.get("authorization") == "Bearer " + key_y
              and lf_y.get("model") == "fake-anon-y"
              and lf_x2.get("authorization") == "Bearer " + key_x
              and lf_x2.get("model") == "fake-anon-x",
              f"Y-model={lf_y.get('model')} X-model={lf_x2.get('model')}")

        # 清理 X
        st, bdel = call("DELETE", "/api/settings/llm/temp", anon=anon_x)
        st2, bx_after = call("GET", "/api/settings/llm", anon=anon_x)
        check("匿名「直接关闭」DELETE /temp：立即清理并回到默认",
              st == 200 and bdel.get("ok") is True and st2 == 200 and bx_after.get("scope") == "default",
              f"after_scope={bx_after.get('scope')}")

        # beacon close 清理 Y
        st, bclose = call("POST", "/api/settings/llm/temp/close?anon_id=" + anon_y)
        st2, by_after = call("GET", "/api/settings/llm", anon=anon_y)
        st3, bbad = call("POST", "/api/settings/llm/temp/close?anon_id=bad!id")
        check("页面离开 beacon POST /temp/close?anon_id=... 清理临时配置；非法 anon_id 被拒绝",
              st == 200 and bclose.get("ok") is True and by_after.get("scope") == "default"
              and st3 == 200 and bbad.get("ok") is False,
              f"after_scope={by_after.get('scope')} bad={bbad}")

        # 延长 & TTL 到期
        anon_ttl = "anon-v5-ttl-" + run_id
        temp_cleanup.append((anon_ttl, "anon"))
        st, bttl = call(
            "PUT", "/api/settings/llm",
            {"provider": "custom", "base_url": fake_base, "model": "fake-ttl", "api_key": "sk-v5-ttl-" + run_id},
            anon=anon_ttl,
        )
        st, bext = call("POST", "/api/settings/llm/temp/extend", {}, anon=anon_ttl)
        check("匿名「临时存 30 分钟」extend：TTL 重置（测试 TTL=3s）",
              st == 200 and bext.get("ok") is True and isinstance(bext.get("expires_in"), int)
              and 2 <= bext["expires_in"] <= 3,
              f"expires_in={bext.get('expires_in')}")
        st, b_ttl_now = call("GET", "/api/settings/llm", anon=anon_ttl)
        time.sleep(3.4)
        st, b_ttl_after = call("GET", "/api/settings/llm", anon=anon_ttl)
        st_none, b_ext_none = call("POST", "/api/settings/llm/temp/extend", {}, anon="anon-v5-none-" + run_id)
        check("匿名单个桶到期自动清理：3 秒后 scope 回到 default；无临时配置 extend 返回 no_temp",
              b_ttl_now.get("scope") == "anonymous" and b_ttl_after.get("scope") == "default"
              and b_ext_none.get("ok") is False and b_ext_none.get("reason") == "no_temp",
              f"before={b_ttl_now.get('scope')} after={b_ttl_after.get('scope')}")

        # ---------- 2. 登录用户 A/B 私有表隔离 + 数据库存 Key + 请求用各自 Key ----------
        name_a = f"v5test_a_{run_id}"
        name_b = f"v5test_b_{run_id}"
        name_c = f"v5test_c_{run_id}"
        usernames.extend([name_a, name_b, name_c])
        uid_a, tok_a = register(name_a)
        uid_b, tok_b = register(name_b)
        uid_c, tok_c = register(name_c)
        key_a = "sk-v5-user-a-" + run_id
        key_b = "sk-v5-user-b-" + run_id
        st, ba = call(
            "PUT", "/api/settings/llm",
            {"provider": "custom", "base_url": fake_base, "model": "fake-user-a", "api_key": key_a},
            token=tok_a,
        )
        st, bb = call(
            "PUT", "/api/settings/llm",
            {"provider": "custom", "base_url": fake_base, "model": "fake-user-b", "api_key": key_b},
            token=tok_b,
        )
        check("登录用户 A/B PUT：scope=user、Key 不回显",
              ba.get("scope") == "user" and ba.get("api_key_set") is True and key_a not in json.dumps(ba)
              and bb.get("scope") == "user" and bb.get("api_key_set") is True and key_b not in json.dumps(bb))
        st, ga = call("GET", "/api/settings/llm", token=tok_a)
        st, gb = call("GET", "/api/settings/llm", token=tok_b)
        check("登录用户 A/B 配置隔离：GET 各读各的（不回显 Key）",
              ga.get("scope") == "user" and ga.get("model") == "fake-user-a" and ga.get("base_url") == fake_base
              and gb.get("model") == "fake-user-b" and key_a not in json.dumps(ga) and key_b not in json.dumps(gb))

        with appdb.cursor() as cur:
            cur.execute("SELECT user_id, llm_api_key, llm_model FROM user_private_settings WHERE user_id IN (%s, %s)", (uid_a, uid_b))
            rows = cur.fetchall()
        stored = {int(r["user_id"]): (r["llm_api_key"], r["llm_model"]) for r in rows}
        check("登录用户的 Key 确实存进 user_private_settings（隐私表，A/B 各一行）",
              stored.get(uid_a) == (key_a, "fake-user-a") and stored.get(uid_b) == (key_b, "fake-user-b"),
              f"rows={len(rows)}")

        st, ga_test = call("POST", "/api/settings/llm/test", {}, token=tok_a)
        lf_a = last_fake()
        st, gb_test = call("POST", "/api/settings/llm/test", {}, token=tok_b)
        lf_b = last_fake()
        st, ga_test2 = call("POST", "/api/settings/llm/test", {}, token=tok_a)
        lf_a2 = last_fake()
        check("登录用户 A/B 请求各用各自 Key（A 两次均 Bearer A，B 为 Bearer B，不串用）",
              ga_test.get("ok") is True and ga_test2.get("ok") is True and gb_test.get("ok") is True
              and lf_a.get("authorization") == "Bearer " + key_a
              and lf_a2.get("authorization") == "Bearer " + key_a
              and lf_b.get("authorization") == "Bearer " + key_b
              and lf_a.get("model") == "fake-user-a" and lf_b.get("model") == "fake-user-b",
              f"A={lf_a2.get('model')} B={lf_b.get('model')}")

        # 无配置登录用户 C：GET 默认空 Key；运行时不得回落 .env 的部署 Key
        st, gc = call("GET", "/api/settings/llm", token=tok_c)
        check("无配置登录用户 C：GET scope=user、api_key_set=false、默认本地 ollama 预设",
              gc.get("scope") == "user" and gc.get("api_key_set") is False and gc.get("provider") == "ollama"
              and gc.get("base_url") == "http://127.0.0.1:11434/v1",
              f"scope={gc.get('scope')} provider={gc.get('provider')}")
        saved_env = {}
        for k in ("LLM_PROVIDER", "LLM_BASE_URL", "LLM_MODEL", "LLM_API_KEY", "LLM_MOCK_MODE",
                  "VISION_PROVIDER", "VISION_MODEL", "VISION_BASE_URL", "VISION_API_KEY"):
            if k in os.environ:
                saved_env[k] = os.environ.pop(k)
        ctx_tok = app_auth.current_user_id.set(uid_c)
        try:
            rt_c = app_settings.get_llm_runtime()
        finally:
            app_auth.current_user_id.reset(ctx_tok)
            os.environ.update(saved_env)
        check("登录用户隔离：无私有配置时默认本地 ollama、运行时 api_key 为空，不回落到 .env 部署 Key",
              rt_c.get("scope") == "user" and rt_c.get("api_key") == "" and rt_c.get("provider") == "ollama",
              f"scope={rt_c.get('scope')} provider={rt_c.get('provider')} key_empty={rt_c.get('api_key') == ''}")

        # ---------- 3. 登录认领匿名临时配置 ----------
        name_claim = f"v5test_claim_{run_id}"
        usernames.append(name_claim)
        uid_claim, tok_claim = register(name_claim)
        anon_claim = "anon-v5-claim-" + run_id
        temp_cleanup.append((anon_claim, "anon"))
        key_claim = "sk-v5-claim-" + run_id
        st, bc = call(
            "PUT", "/api/settings/llm",
            {"provider": "custom", "base_url": fake_base, "model": "fake-claim", "api_key": key_claim},
            anon=anon_claim,
        )
        st, bclaim = call("POST", "/api/settings/llm/claim", {}, token=tok_claim, anon=anon_claim)
        check("登录认领：claimed=true，返回账号配置（scope=user/Key 不回显）",
              st == 200 and bclaim.get("claimed") is True and isinstance(bclaim.get("settings"), dict)
              and bclaim["settings"].get("scope") == "user" and bclaim["settings"].get("api_key_set") is True
              and bclaim["settings"].get("model") == "fake-claim"
              and key_claim not in json.dumps(bclaim),
              f"claimed={bclaim.get('claimed')} reason={bclaim.get('reason')}")
        st, g_claim = call("GET", "/api/settings/llm", token=tok_claim)
        st, g_anon_after_claim = call("GET", "/api/settings/llm", anon=anon_claim)
        with appdb.cursor() as cur:
            cur.execute("SELECT llm_api_key, llm_model FROM user_private_settings WHERE user_id = %s", (uid_claim,))
            row_claim = cur.fetchone()
        check("认领后：账号私有表有 Key/模型，匿名桶已删除；数据库确实保存该 Key",
              g_claim.get("scope") == "user" and g_claim.get("model") == "fake-claim" and g_claim.get("api_key_set") is True
              and g_anon_after_claim.get("scope") == "default"
              and row_claim is not None and row_claim["llm_api_key"] == key_claim and row_claim["llm_model"] == "fake-claim",
              f"user_scope={g_claim.get('scope')} anon_after={g_anon_after_claim.get('scope')}")
        st, claim_test = call("POST", "/api/settings/llm/test", {}, token=tok_claim)
        lf_claim = last_fake()
        check("认领后请求使用认领的 Key（Bearer 认领 Key）",
              claim_test.get("ok") is True and lf_claim.get("authorization") == "Bearer " + key_claim
              and lf_claim.get("model") == "fake-claim",
              f"model={lf_claim.get('model')}")

        # 已有账号配置：认领不得覆盖
        anon_other = "anon-v5-other-" + run_id
        temp_cleanup.append((anon_other, "anon"))
        key_other = "sk-v5-other-" + run_id
        call("PUT", "/api/settings/llm",
             {"provider": "custom", "base_url": fake_base, "model": "fake-other", "api_key": key_other},
             anon=anon_other)
        st, bclaim2 = call("POST", "/api/settings/llm/claim", {}, token=tok_a, anon=anon_other)
        st, ga_after = call("GET", "/api/settings/llm", token=tok_a)
        st, g_anon_other = call("GET", "/api/settings/llm", anon=anon_other)
        call("POST", "/api/settings/llm/test", {}, token=tok_a)
        lf_a3 = last_fake()
        check("账号已有配置时认领不覆盖：claimed=false / already_configured；A 仍用原 Key，匿名临时配置保留",
              bclaim2.get("claimed") is False and bclaim2.get("reason") == "already_configured"
              and ga_after.get("model") == "fake-user-a" and lf_a3.get("authorization") == "Bearer " + key_a
              and g_anon_other.get("scope") == "anonymous" and g_anon_other.get("model") == "fake-other",
              f"reason={bclaim2.get('reason')} a_model={ga_after.get('model')}")
        st, claim_none = call("POST", "/api/settings/llm/claim", {}, token=tok_claim)
        check("没有匿名临时配置时认领：claimed=false / no_temp",
              claim_none.get("claimed") is False and claim_none.get("reason") == "no_temp",
              f"reason={claim_none.get('reason')}")

        # V4.7 切换 Provider：未传新 Key 时只停用、不删除；原服务商 Key 留在账号 Key 库，切回自动恢复
        anon_switch = "anon-v5-switch-" + run_id
        key_switch = "sk-v5-switch-" + run_id
        call("PUT", "/api/settings/llm",
             {"provider": "custom", "base_url": fake_base, "model": "fake-switch", "api_key": key_switch},
             anon=anon_switch)
        st, sw_anon = call("PUT", "/api/settings/llm", {"provider": "ollama"}, anon=anon_switch)
        st, sw_anon_back = call("PUT", "/api/settings/llm",
                                {"provider": "custom", "base_url": fake_base, "model": "fake-switch-2"}, anon=anon_switch)
        st, sw_anon_test = call("POST", "/api/settings/llm/test", {}, anon=anon_switch)
        lf_sw_anon = last_fake()
        st, sw_a = call("PUT", "/api/settings/llm", {"provider": "ollama"}, token=tok_a)
        with appdb.cursor() as cur:
            cur.execute("SELECT llm_api_key FROM user_private_settings WHERE user_id = %s", (uid_a,))
            sw_a_row = cur.fetchone()
            cur.execute("SELECT api_key FROM user_api_keys WHERE user_id = %s AND kind = 'llm' AND provider = 'custom'", (uid_a,))
            sw_a_vault = cur.fetchone()
        st, sw_a_back = call("PUT", "/api/settings/llm",
                             {"provider": "custom", "base_url": fake_base, "model": "fake-user-a"}, token=tok_a)
        st, sw_a_test = call("POST", "/api/settings/llm/test", {}, token=tok_a)
        lf_sw_a = last_fake()
        check("切换 Provider 未传新 Key：不发给新服务商、Key 留在账号 Key 库，切回自动恢复原 Key",
              sw_anon.get("api_key_set") is False and sw_anon.get("provider") == "ollama"
              and "custom" in (sw_anon.get("saved_key_providers") or [])
              and sw_anon_back.get("api_key_set") is True and sw_anon_test.get("ok") is True
              and lf_sw_anon.get("authorization") == "Bearer " + key_switch
              and sw_a.get("api_key_set") is False and sw_a.get("provider") == "ollama"
              and "custom" in (sw_a.get("saved_key_providers") or [])
              and sw_a_row is not None and (sw_a_row.get("llm_api_key") or "") == ""
              and sw_a_vault is not None and sw_a_vault.get("api_key") == key_a
              and sw_a_back.get("api_key_set") is True and sw_a_back.get("provider") == "custom"
              and sw_a_test.get("ok") is True and lf_sw_a.get("authorization") == "Bearer " + key_a,
              f"anon={sw_anon.get('api_key_set')} back={sw_anon_back.get('api_key_set')} user_ollama={sw_a.get('api_key_set')} restore={sw_a_back.get('api_key_set')}")
        # 再切回 ollama（激活列为空），供后面「账号缺 Key 时登录自动补全」分支使用
        call("PUT", "/api/settings/llm", {"provider": "ollama"}, token=tok_a)

        # 账号已有配置行但没有 Key（例如切到 ollama 后旧 Key 被清空）：匿名填了 Key 后登录，应自动补全而不是丢弃
        anon_fix = "anon-v5-fix-" + run_id
        temp_cleanup.append((anon_fix, "anon"))
        key_fix = "sk-v5-fix-" + run_id
        call("PUT", "/api/settings/llm",
             {"provider": "custom", "base_url": fake_base, "model": "fake-fix", "api_key": key_fix},
             anon=anon_fix)
        st_login, login_fix = call(
            "POST", "/api/auth/login",
            {"username": name_a, "password": "pass123456"},
            anon=anon_fix,
        )
        login_claim = (login_fix or {}).get("settings_claim") if isinstance(login_fix, dict) else None
        tok_fix = (login_fix or {}).get("token") if st_login == 200 and isinstance(login_fix, dict) else None
        if tok_fix:
            st, gf_fix = call("GET", "/api/settings/llm", token=tok_fix)
        else:
            gf_fix = {}
        st_anon, anon_fix_after = call("GET", "/api/settings/llm", anon=anon_fix)
        with appdb.cursor() as cur:
            cur.execute("SELECT llm_api_key, llm_model FROM user_private_settings WHERE user_id = %s", (uid_a,))
            fix_row = cur.fetchone()
        check("账号缺 Key 时登录自动认领补全：settings_claim.claimed=true/merged=true，账号表写入 Key、匿名桶清理、响应不含 Key",
              st_login == 200 and isinstance(login_claim, dict) and login_claim.get("claimed") is True
              and login_claim.get("merged") is True
              and isinstance(login_claim.get("settings"), dict) and login_claim["settings"].get("api_key_set") is True
              and gf_fix.get("scope") == "user" and gf_fix.get("api_key_set") is True and gf_fix.get("model") == "fake-fix"
              and anon_fix_after.get("scope") == "default"
              and fix_row is not None and fix_row["llm_api_key"] == key_fix and fix_row["llm_model"] == "fake-fix"
              and key_fix not in json.dumps(login_fix, ensure_ascii=False),
              f"status={st_login} claim={login_claim.get('reason') if isinstance(login_claim, dict) else login_claim} merged={login_claim.get('merged') if isinstance(login_claim, dict) else None}")
        if tok_fix:
            st, ftest = call("POST", "/api/settings/llm/test", {}, token=tok_fix)
            lf_fix = last_fake()
            check("补全后的账号请求使用补全的 Key（Bearer 补全 Key）",
                  st == 200 and ftest.get("ok") is True
                  and lf_fix.get("authorization") == "Bearer " + key_fix
                  and lf_fix.get("model") == "fake-fix",
                  f"model={lf_fix.get('model')}")

        # 匿名未登录调用 claim -> 401
        st, unauthorized = call("POST", "/api/settings/llm/claim", {}, anon="anon-v5-x-" + run_id)
        check("未登录调用 claim 返回 401", st == 401, f"status={st}")

        # 无效 provider 422（登录与匿名）
        st_u, _ = call("PUT", "/api/settings/llm", {"provider": "not-a-provider"}, token=tok_a)
        st_a, _ = call("PUT", "/api/settings/llm", {"provider": "not-a-provider"}, anon="anon-v5-bad-" + run_id)
        check("非法 provider 登录/匿名均 422", st_u == 422 and st_a == 422, f"{st_u}/{st_a}")

        # ---------- 4. 日志与收尾 ----------
        with appdb.cursor() as cur:
            cur.execute(
                "SELECT id, user_id, provider, model, purpose, ok, error_code FROM llm_call_log WHERE id > %s ORDER BY id",
                (max_log_id,),
            )
            logs = cur.fetchall()
        logs_text = json.dumps(logs, ensure_ascii=False, default=str)
        check("llm_call_log：测试调用有记录且不含任何 Key 字面量",
              len(logs) >= 4 and key_x not in logs_text and key_a not in logs_text
              and key_b not in logs_text and key_claim not in logs_text and key_fix not in logs_text,
              f"rows={len(logs)}")
        check("全流程 backend/.env 字节未变（匿名与登录配置均不写 .env）",
              (ENV_FILE.read_bytes() if ENV_FILE.exists() else b"") == env_bytes_before)
    finally:
        try:
            proc.terminate()
            proc.wait(timeout=5)
        except Exception:
            try:
                proc.kill()
            except Exception:
                pass
        httpd.shutdown()
        httpd.server_close()
        # 删除测试产生的日志、临时用户（FK 级联删除 user_private_settings/user_sessions）
        with appdb.cursor(commit=True) as cur:
            cur.execute("DELETE FROM llm_call_log WHERE id > %s", (max_log_id,))
        cleanup_users(usernames)

    check("收尾：测试用户与 llm_call_log 已清理，user_private_settings 回到基线",
          private_count() == baseline_private, f"count={private_count()} baseline={baseline_private}")
    check("收尾：backend/.env 仍字节级一致",
          (ENV_FILE.read_bytes() if ENV_FILE.exists() else b"") == env_bytes_before)

    passed = sum(1 for _, ok, _ in RESULTS if ok)
    print(f"\n合计 {passed}/{len(RESULTS)} 通过")
    return 0 if passed == len(RESULTS) else 1


if __name__ == "__main__":
    sys.exit(main())
