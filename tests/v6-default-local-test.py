"""V6 默认本地模型与规则降级测试（未接 Key 默认 Ollama，本地不可用回退规则并提示接入 Key）。

跑法（仓库根目录）：
    backend\\.venv\\Scripts\\python.exe tests\\v6-default-local-test.py

前提：backend/.env 已按本轮要求设为 LLM_PROVIDER=ollama、LLM_API_KEY 为空。
覆盖：
1. 匿名未保存配置：GET /api/settings/llm 默认本地 ollama、无 Key
2. 匿名临时切到不可达本地 Ollama：对话回退规则推荐，source=rule、fallback_reason=local_unavailable，reply 带“规则引擎”和“接入 API Key”
3. 匿名临时切到云端 provider 但未填 Key：对话回退规则推荐，fallback_reason=not_configured，reply 提示接入 Key 或切本地
4. 设置页测试连接：本地 Ollama 不可达时返回 ok=false 且 detail 提示可接入 API Key
5. 无私有配置登录用户：默认本地 ollama、运行时 api_key 为空、不回落到 .env
6. 收尾清理临时用户/日志，.env 字节级不变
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

from app import auth as app_auth  # noqa: E402
from app import db as appdb  # noqa: E402
from app import settings as app_settings  # noqa: E402

if hasattr(sys.stdout, "reconfigure"):
    sys.stdout.reconfigure(encoding="utf-8")

ENV_FILE = ROOT / "backend" / ".env"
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


def call(method: str, path: str, body=None, token: str | None = None, anon: str | None = None, timeout: int = 40):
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
    a_uid = 0
    a_tok = ""
    max_log_id = 0
    with appdb.cursor() as cur:
        cur.execute("SELECT COALESCE(MAX(id), 0) AS m FROM llm_call_log")
        max_log_id = int(cur.fetchone()["m"])

    port = free_port()
    BASE = f"http://127.0.0.1:{port}"
    env = os.environ.copy()
    for k in ("LLM_PROVIDER", "LLM_BASE_URL", "LLM_MODEL", "LLM_API_KEY", "LLM_MOCK_MODE"):
        env.pop(k, None)
    env.update({"LLM_MAX_RETRIES": "0", "LLM_RATE_LIMIT_PER_MIN": "1000", "PYTHONUTF8": "1"})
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
        check("V6 测试后端启动（无 LLM_* 环境变量覆盖，读取 backend/.env）", True)

        anon = "anon-v6-default-" + run_id
        st, s0 = call("GET", "/api/settings/llm", anon=anon)
        check("匿名默认：scope=default、provider=ollama、api_key_set=false、deployment_key_set=false",
              st == 200 and isinstance(s0, dict) and s0.get("scope") == "default"
              and s0.get("provider") == "ollama"
              and s0.get("base_url") == "http://127.0.0.1:11434/v1"
              and s0.get("api_key_set") is False and s0.get("deployment_provider") == "ollama"
              and s0.get("deployment_key_set") is False and "api_key" not in s0,
              f"provider={s0.get('provider') if isinstance(s0, dict) else '?'} key={s0.get('api_key_set') if isinstance(s0, dict) else '?'}")

        # 1) 本地不可达 -> 规则推荐 + local_unavailable + 提示接入 Key
        bad_base = "http://127.0.0.1:1/v1"
        st, put_bad = call(
            "PUT", "/api/settings/llm",
            {"provider": "ollama", "base_url": bad_base, "model": "qwen2.5:7b-instruct", "api_key": ""},
            anon=anon,
        )
        check("匿名临时设置不可达本地 Ollama 成功（scope=anonymous、key=false）",
              st == 200 and isinstance(put_bad, dict) and put_bad.get("scope") == "anonymous"
              and put_bad.get("provider") == "ollama" and put_bad.get("api_key_set") is False,
              f"status={st}")

        st, tr = call("POST", "/api/chat/recommend", {"message": "随便推荐点清淡的"}, anon=anon)
        reply = str(tr.get("reply") if isinstance(tr, dict) else "")
        entries = list((tr or {}).get("top") or []) if isinstance(tr, dict) else []
        if isinstance(tr, dict) and tr.get("explore"):
            entries.append(tr["explore"])
        check("本地不可达：回退规则推荐（source=rule、fallback_reason=local_unavailable）并返回菜品",
              st == 200 and isinstance(tr, dict) and tr.get("source") == "rule"
              and tr.get("fallback_reason") == "local_unavailable"
              and tr.get("dish") is not None and len(entries) >= 3,
              f"source={tr.get('source') if isinstance(tr, dict) else '?'} reason={tr.get('fallback_reason') if isinstance(tr, dict) else '?'}")
        check("本地不可达提示：包含“本地模型未启动或连接失败”“规则引擎”“接入 API Key”“Ollama”",
              "本地模型未启动或连接失败" in reply and "规则引擎" in reply
              and "接入 API Key" in reply and "Ollama" in reply,
              f"reply={reply[:100]}")

        st, test_bad = call("POST", "/api/settings/llm/test", {}, anon=anon)
        detail = str(test_bad.get("detail") if isinstance(test_bad, dict) else "")
        check("设置页测试连接：不可达本地 Ollama 返回 ok=false 且提示可接入 API Key",
              st == 200 and isinstance(test_bad, dict) and test_bad.get("ok") is False
              and "接入 API Key" in detail,
              f"detail={detail[:100]}")

        # 2) 切到云端 provider 但无 Key -> not_configured 提示
        st, put_ds = call(
            "PUT", "/api/settings/llm",
            {"provider": "deepseek", "base_url": "https://api.deepseek.com/v1", "model": "deepseek-chat", "api_key": ""},
            anon=anon,
        )
        st, tr2 = call("POST", "/api/chat/recommend", {"message": "中午吃什么"}, anon=anon)
        reply2 = str(tr2.get("reply") if isinstance(tr2, dict) else "")
        check("云端未配置 Key：回退规则推荐（source=rule、fallback_reason=not_configured）",
              st == 200 and isinstance(tr2, dict) and tr2.get("source") == "rule"
              and tr2.get("fallback_reason") == "not_configured" and tr2.get("dish") is not None,
              f"reason={tr2.get('fallback_reason') if isinstance(tr2, dict) else '?'}")
        check("云端未配置 Key 提示：包含“当前模型未配置 API Key”“规则引擎”“接入 Key”“本地 Ollama”",
              "当前模型未配置 API Key" in reply2 and "规则引擎" in reply2
              and "接入 Key" in reply2 and "本地 Ollama" in reply2,
              f"reply={reply2[:100]}")

        st, bdel = call("DELETE", "/api/settings/llm/temp", anon=anon)
        check("匿名临时配置清理成功", st == 200 and isinstance(bdel, dict) and bdel.get("ok") is True)

        # 3) 登录用户无私有配置：默认本地、无 Key、不回落 .env
        uname = f"v6test_{run_id}"
        usernames.append(uname)
        st, reg = call("POST", "/api/auth/register", {"username": uname, "password": "pass123456"})
        ok_reg = st in (200, 201) and isinstance(reg, dict) and reg.get("token")
        check("注册临时登录用户成功", bool(ok_reg), f"status={st}")
        if ok_reg:
            a_uid = int(reg["user"]["id"])
            a_tok = str(reg["token"])
        st, g = call("GET", "/api/settings/llm", token=a_tok)
        check("无私有配置登录用户：scope=user、provider=ollama、api_key_set=false",
              st == 200 and isinstance(g, dict) and g.get("scope") == "user"
              and g.get("provider") == "ollama" and g.get("api_key_set") is False
              and g.get("base_url") == "http://127.0.0.1:11434/v1",
              f"provider={g.get('provider') if isinstance(g, dict) else '?'}")
        ctx_tok = app_auth.current_user_id.set(a_uid)
        try:
            rt = app_settings.get_llm_runtime()
        finally:
            app_auth.current_user_id.reset(ctx_tok)
        check("无私有配置登录用户运行时：provider=ollama、api_key 为空、不回落部署 Key",
              rt.get("scope") == "user" and rt.get("provider") == "ollama"
              and rt.get("api_key") == "" and rt.get("model") == "qwen2.5:7b-instruct",
              f"scope={rt.get('scope')} provider={rt.get('provider')} key_empty={rt.get('api_key') == ''}")

        # 4) 日志不含 key 字面量（本轮未使用真实 key，校验日志仅记录 model/provider 等）
        with appdb.cursor() as cur:
            cur.execute(
                "SELECT id, user_id, provider, model, purpose, ok, error_code FROM llm_call_log WHERE id > %s ORDER BY id",
                (max_log_id,),
            )
            logs = cur.fetchall()
        logs_text = json.dumps(logs, ensure_ascii=False, default=str)
        check("降级调用写入 llm_call_log 且无 sk- 类 Key 字面量",
              "sk-" not in logs_text and len(logs) >= 1,
              f"rows={len(logs)}")
        check("全流程 backend/.env 字节未变", (ENV_FILE.read_bytes() if ENV_FILE.exists() else b"") == env_bytes_before)
    finally:
        try:
            proc.terminate()
            proc.wait(timeout=5)
        except Exception:
            try:
                proc.kill()
            except Exception:
                pass
        with appdb.cursor(commit=True) as cur:
            cur.execute("DELETE FROM llm_call_log WHERE id > %s", (max_log_id,))
        cleanup_users(usernames)

    check("收尾：backend/.env 字节仍一致", (ENV_FILE.read_bytes() if ENV_FILE.exists() else b"") == env_bytes_before)
    passed = sum(1 for _, ok, _ in RESULTS if ok)
    print(f"\n合计 {passed}/{len(RESULTS)} 通过")
    return 0 if passed == len(RESULTS) else 1


if __name__ == "__main__":
    sys.exit(main())
