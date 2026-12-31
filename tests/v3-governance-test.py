"""V3-e 调用治理接口测试（零依赖：标准库 + venv 里的 fastapi/uvicorn/pymysql）。

跑法（仓库根目录）：
    backend\\.venv\\Scripts\\python.exe tests\\v3-governance-test.py

覆盖 docs/02-规划与手册/37-企业级要素补充-调用治理与配置隔离.md §二 验收 1~5：
1) mock 连调 /api/chat/recommend 3 次 → usage calls/ok_calls +3、latency 有值、tokens 与成本按价目算对、by_model 有项
2) LLM_MOCK_MODE=bad_json 调一次 → source="rule"，failed_calls +1、ok_calls 不变
3) LLM_RATE_LIMIT_PER_MIN=2 连调 3 次 → 第 1/2 次 llm，第 3 次 source="rule" 且 reply 含「限流」，进程不挂
4) 本地假 HTTP 服务：第 1 次 500、第 2 次 200 → 重试 1 次成功（请求计数=2）；401 不重试（计数=1）
5) mock 下 POST /api/settings/llm/test → ok:true，且 llm_call_log 多一行 purpose="test"
附加：带 token 的调用按 user_id 记日志，/api/settings/llm/usage 带 token 只统计本人；匿名=全局。
收尾：只删除本次测试新增的 llm_call_log 行（id > 起始 max id），不动旧数据；backend/.env 字节级不变；临时用户删除。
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


def start_backend(env_overrides: dict[str, str]) -> tuple[subprocess.Popen, str]:
    port = free_port()
    base = f"http://127.0.0.1:{port}"
    env = os.environ.copy()
    env.update(env_overrides)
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
            st, _ = call(base, "GET", "/api/health")
            if st == 200:
                ready = True
                break
        except Exception:
            pass
        time.sleep(0.2)
    if not ready:
        proc.terminate()
        raise RuntimeError(f"后端没起来（port={port}）")
    return proc, base


def stop_proc(proc: subprocess.Popen | None) -> None:
    if proc is None:
        return
    try:
        proc.terminate()
        proc.wait(timeout=5)
    except Exception:
        try:
            proc.kill()
        except Exception:
            pass


def get_usage(base: str, token: str | None = None) -> dict:
    st, u = call(base, "GET", "/api/settings/llm/usage?days=7", token=token)
    if st != 200 or not isinstance(u, dict):
        raise AssertionError(f"GET usage 失败: status={st} body={u}")
    return u


def model_row(usage: dict, model: str) -> dict:
    for row in usage.get("by_model") or []:
        if row.get("model") == model:
            return row
    return {"model": model, "calls": 0, "tokens": 0, "cost": 0.0}


def max_log_id() -> int:
    with appdb.cursor() as cur:
        cur.execute("SELECT COALESCE(MAX(id), 0) AS m FROM llm_call_log")
        return int(cur.fetchone()["m"])


# ----- 本地假 HTTP 模型服务（验收 4：重试 / 401 不重试） -----
_FAKE_STATE = {"mode": "500_then_200", "count": 0}


class FakeLLMHandler(BaseHTTPRequestHandler):
    def do_POST(self):
        length = int(self.headers.get("Content-Length") or 0)
        if length:
            self.rfile.read(length)
        _FAKE_STATE["count"] += 1
        mode = _FAKE_STATE["mode"]
        if mode == "500_then_200":
            if _FAKE_STATE["count"] == 1:
                self.send_response(500)
                self.end_headers()
                self.wfile.write(b"temporary failure")
                return
            payload = {
                "choices": [{"message": {"content": "ok-retry"}}],
                "usage": {"prompt_tokens": 11, "completion_tokens": 7},
            }
            raw = json.dumps(payload).encode("utf-8")
            self.send_response(200)
            self.send_header("Content-Type", "application/json")
            self.send_header("Content-Length", str(len(raw)))
            self.end_headers()
            self.wfile.write(raw)
            return
        if mode == "401":
            self.send_response(401)
            self.end_headers()
            self.wfile.write(b"unauthorized")

    def log_message(self, *args):  # 不打印请求日志
        pass


def test_retry_with_fake_http() -> None:
    # 直接进程内导入 llm 测真实 HTTP 路径（不走 mock）
    os.environ["LLM_MAX_RETRIES"] = "1"
    os.environ["LLM_RATE_LIMIT_PER_MIN"] = "100"
    os.environ["LLM_MAX_CONCURRENCY"] = "2"
    os.environ["LLM_PRICE_JSON"] = ""
    from app import llm  # noqa: E402

    port = free_port()
    httpd = ThreadingHTTPServer(("127.0.0.1", port), FakeLLMHandler)
    th = threading.Thread(target=httpd.serve_forever, daemon=True)
    th.start()
    secret_key = "fake-key-for-retry-test"
    try:
        llm.reset_governance_state()
        _FAKE_STATE.update(mode="500_then_200", count=0)
        content = llm.chat(
            [{"role": "user", "content": "hi"}],
            timeout=3,
            model="fake-model",
            base_url=f"http://127.0.0.1:{port}/v1",
            api_key=secret_key,
            provider="custom",
        )
        check(
            "假 HTTP：第 1 次 500 第 2 次 200 -> 重试 1 次成功（请求计数=2）",
            content == "ok-retry" and _FAKE_STATE["count"] == 2,
            f"count={_FAKE_STATE['count']}",
        )

        llm.reset_governance_state()
        _FAKE_STATE.update(mode="401", count=0)
        err = None
        try:
            llm.chat(
                [{"role": "user", "content": "hi"}],
                timeout=3,
                model="fake-model",
                base_url=f"http://127.0.0.1:{port}/v1",
                api_key=secret_key,
                provider="custom",
            )
        except llm.LLMError as exc:
            err = exc
        check(
            "假 HTTP：401 不重试（请求计数=1）且错误信息不含 API Key",
            err is not None and err.error_code == "http_401"
            and _FAKE_STATE["count"] == 1 and secret_key not in str(err),
            f"count={_FAKE_STATE['count']} code={getattr(err, 'error_code', None)}",
        )
    finally:
        httpd.shutdown()
        httpd.server_close()


def main() -> int:
    env_before = (ROOT / "backend" / ".env").read_bytes() if (ROOT / "backend" / ".env").exists() else b""
    start_max_id = max_log_id()
    procs: list[subprocess.Popen] = []
    test_uids: list[int] = []
    token = None
    try:
        # ===== 验收 1：mock 连调 3 次用量 + 价格 =====
        env_a = {
            "LLM_PROVIDER": "mock",
            "LLM_MOCK_MODE": "ok",
            "LLM_MODEL": "deepseek-chat",
            "LLM_MAX_RETRIES": "1",
            "LLM_RATE_LIMIT_PER_MIN": "100",
            "LLM_MAX_CONCURRENCY": "2",
            "LLM_PRICE_JSON": '{"deepseek-chat":{"in":0.000002,"out":0.000008}}',
        }
        proc_a, base_a = start_backend(env_a)
        procs.append(proc_a)
        before = get_usage(base_a)

        # OpenAPI 有没有 /llm/usage
        st_spec, spec = call(base_a, "GET", "/openapi.json")
        paths = set((spec or {}).get("paths", {}).keys())
        check(
            "OpenAPI 含 GET /api/settings/llm/usage",
            st_spec == 200 and "/api/settings/llm/usage" in paths,
        )

        results = []
        for _ in range(3):
            st, r = call(base_a, "POST", "/api/chat/recommend", {"message": "想吃点热乎的"})
            results.append((st, r))
        check(
            "mock 连调 /api/chat/recommend 3 次均 200 且 source=llm",
            all(st == 200 and isinstance(r, dict) and r.get("source") == "llm" for st, r in results),
            "sources=" + ",".join(str((r or {}).get("source")) for _, r in results),
        )
        after = get_usage(base_a)
        check(
            "usage：calls +3、ok_calls +3、failed_calls 不变",
            after["calls"] - before["calls"] == 3
            and after["ok_calls"] - before["ok_calls"] == 3
            and after["failed_calls"] == before["failed_calls"],
            f"delta calls={after['calls'] - before['calls']} ok={after['ok_calls'] - before['ok_calls']} "
            f"failed={after['failed_calls'] - before['failed_calls']}",
        )
        check(
            "usage：tokens +360/+180、预估成本按 LLM_PRICE_JSON 算对（+0.00216 元）",
            after["prompt_tokens"] - before["prompt_tokens"] == 360
            and after["completion_tokens"] - before["completion_tokens"] == 180
            and abs((after["estimated_cost"] - before["estimated_cost"]) - 0.00216) < 1e-4,
            f"pt={after['prompt_tokens'] - before['prompt_tokens']} "
            f"ct={after['completion_tokens'] - before['completion_tokens']} "
            f"cost_delta={round(after['estimated_cost'] - before['estimated_cost'], 6)}",
        )
        check(
            "usage：avg_latency_ms 有值、by_model 有 deepseek-chat 且 calls/tokens/cost 对上",
            isinstance(after.get("avg_latency_ms"), int)
            and after["avg_latency_ms"] >= 0
            and model_row(after, "deepseek-chat")["calls"] - model_row(before, "deepseek-chat")["calls"] == 3
            and model_row(after, "deepseek-chat")["tokens"] - model_row(before, "deepseek-chat")["tokens"] == 540
            and abs((model_row(after, "deepseek-chat")["cost"] - model_row(before, "deepseek-chat")["cost"]) - 0.00216) < 1e-4,
            f"avg_latency_ms={after.get('avg_latency_ms')} by_model={after.get('by_model')}",
        )

        # ===== 验收 5：mock 下 POST /api/settings/llm/test 也记日志 purpose="test" =====
        with appdb.cursor() as cur:
            cur.execute("SELECT COUNT(*) c FROM llm_call_log WHERE purpose = 'test' AND id > %s", (start_max_id,))
            test_before = int(cur.fetchone()["c"])
        st_t, body_t = call(base_a, "POST", "/api/settings/llm/test")
        with appdb.cursor() as cur:
            cur.execute("SELECT COUNT(*) c FROM llm_call_log WHERE purpose = 'test' AND id > %s", (start_max_id,))
            test_after = int(cur.fetchone()["c"])
        check(
            "mock 下 POST /api/settings/llm/test -> ok:true 且 llm_call_log 多一行 purpose=test",
            st_t == 200 and isinstance(body_t, dict) and body_t.get("ok") is True
            and "mock" in str(body_t.get("detail", ""))
            and test_after - test_before == 1,
            f"status={st_t} test_rows={test_after - test_before} detail={body_t.get('detail') if isinstance(body_t, dict) else body_t}",
        )

        # ===== 附加：带 token 调用按用户记日志；usage 带 token 只统计本人 =====
        suffix = secrets.token_hex(4)
        uname = f"v3e_{suffix}"
        upw = secrets.token_urlsafe(9)
        st_r, reg = call(base_a, "POST", "/api/auth/register", {"username": uname, "password": upw})
        if st_r == 201 and isinstance(reg, dict) and reg.get("token"):
            token = reg["token"]
            test_uids.append(int(reg["user"]["id"]))
            st_c, r_c = call(base_a, "POST", "/api/chat/recommend", {"message": "想吃辣的"}, token=token)
            u_user = get_usage(base_a, token=token)
            check(
                "带 token 调模型：usage 按当前用户过滤（calls=1、ok=1、tokens=180、by_model 1 项）",
                st_c == 200 and isinstance(r_c, dict) and r_c.get("source") == "llm"
                and u_user["calls"] == 1 and u_user["ok_calls"] == 1 and u_user["failed_calls"] == 0
                and u_user["prompt_tokens"] == 120 and u_user["completion_tokens"] == 60
                and len(u_user.get("by_model") or []) == 1,
                f"user_usage={u_user}",
            )
            call(base_a, "POST", "/api/auth/logout", token=token)
        else:
            check("附加：注册测试用户用于 usage 隔离验证", False, f"status={st_r}")

        # ===== 验收 2：bad_json 一次 -> source=rule，failed+1、ok 不变 =====
        stop_proc(proc_a)
        procs.remove(proc_a)

        env_b = dict(env_a)
        env_b["LLM_MOCK_MODE"] = "bad_json"
        proc_b, base_b = start_backend(env_b)
        procs.append(proc_b)
        before_b = get_usage(base_b)
        st_b, r_b = call(base_b, "POST", "/api/chat/recommend", {"message": "想吃点热乎的"})
        after_b = get_usage(base_b)
        check(
            "bad_json 一次 -> 200 source=rule、failed_calls +1、ok_calls 不变",
            st_b == 200 and isinstance(r_b, dict) and r_b.get("source") == "rule"
            and after_b["calls"] - before_b["calls"] == 1
            and after_b["failed_calls"] - before_b["failed_calls"] == 1
            and after_b["ok_calls"] == before_b["ok_calls"],
            f"source={(r_b or {}).get('source')} delta_calls={after_b['calls'] - before_b['calls']} "
            f"delta_failed={after_b['failed_calls'] - before_b['failed_calls']} "
            f"delta_ok={after_b['ok_calls'] - before_b['ok_calls']}",
        )
        with appdb.cursor() as cur:
            cur.execute(
                "SELECT ok, error_code, purpose, provider FROM llm_call_log WHERE id > %s "
                "AND ok = 0 ORDER BY id DESC LIMIT 1",
                (start_max_id,),
            )
            badrow = cur.fetchone()
        check(
            "bad_json 失败日志 error_code=bad_json、purpose=chat、provider=mock",
            bool(badrow) and badrow["error_code"] == "bad_json"
            and badrow["purpose"] == "chat" and badrow["provider"] == "mock",
            str(badrow),
        )
        stop_proc(proc_b)
        procs.remove(proc_b)

        # ===== 验收 3：LLM_RATE_LIMIT_PER_MIN=2 连调 3 次 → 第 3 次 rule 且含限流 =====
        env_c = dict(env_a)
        env_c["LLM_RATE_LIMIT_PER_MIN"] = "2"
        proc_c, base_c = start_backend(env_c)
        procs.append(proc_c)
        before_c = get_usage(base_c)
        res_c = []
        for _ in range(3):
            st, r = call(base_c, "POST", "/api/chat/recommend", {"message": "想吃点热乎的"})
            res_c.append((st, r))
        st_h, health = call(base_c, "GET", "/api/health")
        after_c = get_usage(base_c)
        third_st, third_r = res_c[2]
        check(
            "限流（2 次/分钟）：前 2 次 source=llm，第 3 次 200 source=rule 且 reply 含「限流」",
            res_c[0][0] == 200 and res_c[0][1].get("source") == "llm"
            and res_c[1][0] == 200 and res_c[1][1].get("source") == "llm"
            and third_st == 200 and isinstance(third_r, dict) and third_r.get("source") == "rule"
            and "限流" in str(third_r.get("reply", "")),
            f"3rd_source={(third_r or {}).get('source')} reply={str((third_r or {}).get('reply', ''))[:60]}",
        )
        check(
            "限流后进程仍健康（/api/health 200），且 usage calls +3 / ok +2 / failed +1",
            st_h == 200 and health == {"status": "ok"}
            and after_c["calls"] - before_c["calls"] == 3
            and after_c["ok_calls"] - before_c["ok_calls"] == 2
            and after_c["failed_calls"] - before_c["failed_calls"] == 1,
            f"health={health} delta_calls={after_c['calls'] - before_c['calls']} "
            f"delta_ok={after_c['ok_calls'] - before_c['ok_calls']} "
            f"delta_failed={after_c['failed_calls'] - before_c['failed_calls']}",
        )
        with appdb.cursor() as cur:
            cur.execute(
                "SELECT ok, error_code FROM llm_call_log WHERE id > %s AND ok = 0 ORDER BY id DESC LIMIT 1",
                (start_max_id,),
            )
            rlrow = cur.fetchone()
        check(
            "限流失败日志 error_code=rate_limited",
            bool(rlrow) and rlrow["error_code"] == "rate_limited",
            str(rlrow),
        )
        stop_proc(proc_c)
        procs.remove(proc_c)

        # ===== 验收 4：本地假 HTTP 重试 / 401 不重试 =====
        test_retry_with_fake_http()

    finally:
        for p in procs:
            stop_proc(p)
        # 清理测试用户（会话 + 用户；llm_call_log.user_id 会 ON DELETE SET NULL）
        if test_uids:
            try:
                with appdb.cursor(commit=True) as cur:
                    for uid in test_uids:
                        cur.execute("DELETE FROM user_sessions WHERE user_id = %s", (uid,))
                        cur.execute("DELETE FROM users WHERE id = %s", (uid,))
            except Exception as e:
                print("清理测试用户失败:", e)
        # 只清理本次测试新增的 llm_call_log 行
        try:
            with appdb.cursor(commit=True) as cur:
                cur.execute("DELETE FROM llm_call_log WHERE id > %s", (start_max_id,))
                deleted = cur.rowcount
            print(f"清理检查：删除本次测试 llm_call_log 行 {deleted} 条（保留旧行 id <= {start_max_id}）")
        except Exception as e:
            print("清理 llm_call_log 失败:", e)

    env_after = (ROOT / "backend" / ".env").read_bytes() if (ROOT / "backend" / ".env").exists() else b""
    check("backend/.env 未被测试修改（字节级一致）", env_before == env_after)

    passed = sum(1 for _, ok, _ in RESULTS if ok)
    print(f"\n合计 {passed}/{len(RESULTS)} 通过")
    return 0 if passed == len(RESULTS) else 1


if __name__ == "__main__":
    sys.exit(main())
