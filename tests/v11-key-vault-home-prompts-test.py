"""V4.7 测试：账号内按服务商保留 Key（切模型/服务商不丢）+ 首页随机日常问题（大模型生成池/本地回退）。

跑法（仓库根目录，需先准备 DB_* 环境变量/本机私有配置）：
    backend\\.venv\\Scripts\\python.exe tests\\v11-key-vault-home-prompts-test.py

覆盖：
1. 账号 Key 库：登录用户保存 custom / deepseek 两家不同 Key，切换服务商不丢、不串发；切回自动恢复；
   显式传 api_key="" 才删除对应服务商记录；旧 user_private_settings 行激活 Key 自动回填 Key 库
2. 账号隔离：A 的 Key 库服务商列表不回显给 B；任何响应与 llm_call_log 不含 Key 字面量
3. 匿名临时 Key 库：切换 provider 保留旧 Key、切回恢复；清理匿名桶后失效
4. 首页快捷问题：有可用模型时由模型生成一批（purpose=home_prompts 记日志），缓存池随机抽取；
   模型返回坏 JSON 时回退本地题库；无模型/不可达时回退本地题库；请求超限校验 422
5. 收尾：测试用户/Key 库/调用日志清干净，backend/.env 字节级不变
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
from app import home_prompts  # noqa: E402

if hasattr(sys.stdout, "reconfigure"):
    sys.stdout.reconfigure(encoding="utf-8")

ENV_FILE = ROOT / "backend" / ".env"
RESULTS: list[tuple[str, bool, str]] = []
BASE = ""
FAKE_REQS: list[dict] = []
FAKE_LOCK = threading.Lock()

GOOD_HOME_ITEMS = [
    {"label": "下班太累", "text": "下班太累了，想吃点简单热乎的"},
    {"label": "想吃清淡", "text": "这两天吃腻了，想吃清淡一点的"},
    {"label": "一个人吃", "text": "一个人吃，简单实惠就行"},
    {"label": "中午带饭", "text": "中午想带饭，有没有不容易坨的"},
    {"label": "朋友聚餐", "text": "朋友来聚餐，想点几道好分享的"},
    {"label": "想吃汤面", "text": "今天想吃碗热汤面，暖和一点"},
    {"label": "减脂晚餐", "text": "晚饭想减脂，有没有低脂高蛋白的"},
    {"label": "下午茶", "text": "下午有点困，想点个不太甜的下午茶"},
    # 故意塞入异常条目，验证清洗逻辑会丢掉
    {"label": "<b>x</b>", "text": "含 HTML 标签的坏条目"},
    {"label": "太长了太长了太长了", "text": "这是一条标签过长的坏条目"},
    "这条字符串没有 label 但可以尝试生成",
]


def check(name: str, cond: bool, note: str = "") -> None:
    RESULTS.append((name, bool(cond), note))
    print(("PASS" if cond else "FAIL") + " | " + name + ((" | " + note) if note else ""))


def free_port() -> int:
    s = socket.socket()
    s.bind(("127.0.0.1", 0))
    port = s.getsockname()[1]
    s.close()
    return port


def call(method: str, path: str, body=None, token: str | None = None, anon: str | None = None, timeout: int = 35):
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
        model = payload.get("model") or ""
        with FAKE_LOCK:
            FAKE_REQS.append(
                {
                    "path": self.path,
                    "authorization": self.headers.get("Authorization") or "",
                    "model": model,
                    "messages": payload.get("messages") or [],
                }
            )
        if model == "fake-home":
            content = json.dumps({"items": GOOD_HOME_ITEMS}, ensure_ascii=False)
        elif model == "fake-bad-home":
            content = "这不是 JSON，只是一段坏输出"
        else:
            content = "ok"
        resp = {
            "id": "chatcmpl-v11-test",
            "object": "chat.completion",
            "choices": [
                {"index": 0, "message": {"role": "assistant", "content": content}, "finish_reason": "stop"}
            ],
            "usage": {"prompt_tokens": 9, "completion_tokens": 5, "total_tokens": 14},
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


def fake_count() -> int:
    with FAKE_LOCK:
        return len(FAKE_REQS)


def register(username: str) -> tuple[int, str]:
    st, body = call("POST", "/api/auth/register", {"username": username, "password": "pass123456"})
    assert st in (200, 201) and isinstance(body, dict) and body.get("token"), f"注册失败：{st} {body}"
    return int(body["user"]["id"]), str(body["token"])


def vault_count() -> int:
    home_prompts.clear_cache()
    with appdb.cursor() as cur:
        cur.execute("SELECT COUNT(*) AS c FROM user_api_keys")
        return int(cur.fetchone()["c"])


def main() -> int:
    global BASE
    home_prompts.clear_cache()
    env_bytes_before = ENV_FILE.read_bytes() if ENV_FILE.exists() else b""
    run_id = secrets.token_hex(4)
    usernames: list[str] = []
    anons: list[str] = []
    with appdb.cursor() as cur:
        cur.execute("SELECT COALESCE(MAX(id), 0) AS m FROM llm_call_log")
        max_log_id = int(cur.fetchone()["m"])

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
            "LLM_ANON_KEY_TTL_SECONDS": "60",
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
        check("V4.7 测试后端启动", True)

        # ---------- 1. 账号 Key 库：按服务商保留、切回自动恢复 ----------
        name_a = f"v11_a_{run_id}"
        name_b = f"v11_b_{run_id}"
        usernames.extend([name_a, name_b])
        uid_a, tok_a = register(name_a)
        uid_b, tok_b = register(name_b)
        key_custom = "sk-v11-custom-" + run_id
        key_ds = "sk-v11-deepseek-" + run_id

        st, put_c = call(
            "PUT", "/api/settings/llm",
            {"provider": "custom", "base_url": fake_base, "model": "fake-call", "api_key": key_custom},
            token=tok_a,
        )
        rtxt = json.dumps(put_c, ensure_ascii=False)
        check("账号保存第一个服务商 Key：api_key_set=true、saved_key_providers 含 custom、不回显 Key",
              st == 200 and put_c.get("scope") == "user" and put_c.get("api_key_set") is True
              and "custom" in (put_c.get("saved_key_providers") or []) and key_custom not in rtxt,
              f"status={st} saved={put_c.get('saved_key_providers')}")

        st, put_d = call(
            "PUT", "/api/settings/llm",
            {"provider": "deepseek", "base_url": fake_base, "model": "fake-ds", "api_key": key_ds},
            token=tok_a,
        )
        check("账号保存第二个服务商 Key：Key 库同时记住 custom 与 deepseek",
              st == 200 and set(put_d.get("saved_key_providers") or []) >= {"custom", "deepseek"}
              and key_ds not in json.dumps(put_d, ensure_ascii=False)
              and key_custom not in json.dumps(put_d, ensure_ascii=False),
              f"saved={put_d.get('saved_key_providers')}")

        st, to_ollama = call("PUT", "/api/settings/llm", {"provider": "ollama"}, token=tok_a)
        check("切到本地 Ollama（不传 Key）：当前激活 Key 为空但不删除 Key 库，切回云端不用重填",
              st == 200 and to_ollama.get("provider") == "ollama" and to_ollama.get("api_key_set") is False
              and set(to_ollama.get("saved_key_providers") or []) >= {"custom", "deepseek"},
              f"provider={to_ollama.get('provider')} key_set={to_ollama.get('api_key_set')} saved={to_ollama.get('saved_key_providers')}")

        st, back_custom = call("PUT", "/api/settings/llm",
                               {"provider": "custom", "base_url": fake_base, "model": "fake-call"}, token=tok_a)
        st, test_custom = call("POST", "/api/settings/llm/test", {}, token=tok_a)
        lf_c = last_fake()
        check("切回 custom 自动恢复 custom 的 Key（请求 Bearer 为 custom Key，不串用 deepseek Key）",
              back_custom.get("api_key_set") is True and test_custom.get("ok") is True
              and lf_c.get("authorization") == "Bearer " + key_custom,
              f"restored={back_custom.get('api_key_set')} model={lf_c.get('model')}")

        st, back_ds = call("PUT", "/api/settings/llm",
                           {"provider": "deepseek", "base_url": fake_base, "model": "fake-ds"}, token=tok_a)
        st, test_ds = call("POST", "/api/settings/llm/test", {}, token=tok_a)
        lf_d = last_fake()
        check("切回 deepseek 自动恢复 deepseek 的 Key（各服务商 Key 分开保存、互不串用）",
              back_ds.get("api_key_set") is True and test_ds.get("ok") is True
              and lf_d.get("authorization") == "Bearer " + key_ds,
              f"restored={back_ds.get('api_key_set')} model={lf_d.get('model')}")

        # 同服务商只改模型名：Key 不变
        st, change_model = call("PUT", "/api/settings/llm",
                                {"provider": "deepseek", "base_url": fake_base, "model": "fake-ds-2"}, token=tok_a)
        st, test_model = call("POST", "/api/settings/llm/test", {}, token=tok_a)
        lf_m = last_fake()
        check("同服务商只改模型名：Key 保留且仍用原 Key",
              change_model.get("api_key_set") is True and test_model.get("ok") is True
              and lf_m.get("authorization") == "Bearer " + key_ds and lf_m.get("model") == "fake-ds-2",
              f"model={lf_m.get('model')}")

        # 显式清空当前服务商 Key：只删 deepseek，custom 仍在
        st, cleared = call("PUT", "/api/settings/llm", {"provider": "deepseek", "api_key": ""}, token=tok_a)
        check("显式传 api_key=\"\"：只清空当前 deepseek 的 Key，custom 仍保留在账号 Key 库",
              st == 200 and cleared.get("api_key_set") is False
              and "deepseek" not in (cleared.get("saved_key_providers") or [])
              and "custom" in (cleared.get("saved_key_providers") or []),
              f"saved={cleared.get('saved_key_providers')}")

        # 旧账号迁移回填：B 直接在 user_private_settings 写一行旧格式（只有 llm_api_key），GET 后自动回填
        key_legacy = "sk-v11-legacy-" + run_id
        with appdb.cursor(commit=True) as cur:
            cur.execute(
                "INSERT INTO user_private_settings "
                "(user_id, llm_provider, llm_base_url, llm_model, llm_api_key) "
                "VALUES (%s, %s, %s, %s, %s) "
                "ON DUPLICATE KEY UPDATE llm_provider=VALUES(llm_provider), llm_base_url=VALUES(llm_base_url), "
                "llm_model=VALUES(llm_model), llm_api_key=VALUES(llm_api_key)",
                (uid_b, "custom", fake_base, "fake-call", key_legacy),
            )
        st, gb = call("GET", "/api/settings/llm", token=tok_b)
        st, b_to_ollama = call("PUT", "/api/settings/llm", {"provider": "ollama"}, token=tok_b)
        st, b_back = call("PUT", "/api/settings/llm",
                          {"provider": "custom", "base_url": fake_base, "model": "fake-call"}, token=tok_b)
        st, b_test = call("POST", "/api/settings/llm/test", {}, token=tok_b)
        lf_b = last_fake()
        check("旧账号迁移：旧行里的激活 Key 自动回填进 Key 库，切走再切回仍恢复原 Key；且 A/B 隔离",
              gb.get("api_key_set") is True and "custom" in (gb.get("saved_key_providers") or [])
              and key_legacy not in json.dumps(gb, ensure_ascii=False)
              and b_to_ollama.get("api_key_set") is False
              and b_back.get("api_key_set") is True and b_test.get("ok") is True
              and lf_b.get("authorization") == "Bearer " + key_legacy,
              f"B_saved={gb.get('saved_key_providers')} restore={b_back.get('api_key_set')}")
        st, ga_now = call("GET", "/api/settings/llm", token=tok_a)
        check("账号隔离：B 的旧 Key 不会出现在 A 的配置/Key 库，A 的 custom Key 仍只属于 A",
              "custom" in (ga_now.get("saved_key_providers") or [])
              and key_legacy not in json.dumps(ga_now, ensure_ascii=False)
              and key_custom not in json.dumps(ga_now, ensure_ascii=False))

        # 旧行回填只补空位：Key 库已有该服务商新 Key 时，不能被旧 user_private_settings 行覆盖
        key_newer = "sk-v11-newer-" + run_id
        with appdb.cursor(commit=True) as cur:
            cur.execute(
                "UPDATE user_api_keys SET api_key = %s WHERE user_id = %s AND kind = 'llm' AND provider = 'custom'",
                (key_newer, uid_b),
            )
            cur.execute(
                "UPDATE user_private_settings SET llm_api_key = %s WHERE user_id = %s",
                (key_legacy, uid_b),
            )
        st, gb_again = call("GET", "/api/settings/llm", token=tok_b)
        with appdb.cursor() as cur:
            cur.execute(
                "SELECT api_key FROM user_api_keys WHERE user_id = %s AND kind = 'llm' AND provider = 'custom'",
                (uid_b,),
            )
            vault_after_legacy = (cur.fetchone() or {}).get("api_key") or ""
        check("旧行回填只补空位：Key 库已有新 Key 时不被旧配置行覆盖",
              st == 200 and gb_again.get("api_key_set") is True
              and vault_after_legacy == key_newer
              and key_newer not in json.dumps(gb_again, ensure_ascii=False),
              f"kept_newer={vault_after_legacy == key_newer}")

        # 视觉 Key 也按服务商保留：独立 openai 视觉 Key 切走再切回可恢复
        st, v_save = call(
            "PUT", "/api/settings/llm",
            {"provider": "custom", "vision_provider": "openai", "vision_model": "fake-v",
             "vision_base_url": fake_base, "vision_api_key": "sk-v11-vision-" + run_id},
            token=tok_a,
        )
        st, v_away = call("PUT", "/api/settings/llm", {"provider": "custom", "vision_provider": ""}, token=tok_a)
        st, v_back = call("PUT", "/api/settings/llm", {"provider": "custom", "vision_provider": "openai"}, token=tok_a)
        check("视觉 Key：切走 vision_provider 不丢，切回 openai 自动恢复",
              v_save.get("vision_api_key_set") is True and v_away.get("vision_api_key_set") is False
              and v_back.get("vision_api_key_set") is True
              and "openai" in (v_back.get("saved_vision_key_providers") or []),
              f"away={v_away.get('vision_api_key_set')} back={v_back.get('vision_api_key_set')}")

        # ---------- 2. 匿名临时 Key 库 ----------
        anon = "anon-v11-" + run_id
        anons.append(anon)
        key_anon_custom = "sk-v11-anon-" + run_id
        st, an1 = call("PUT", "/api/settings/llm",
                       {"provider": "custom", "base_url": fake_base, "model": "fake-call", "api_key": key_anon_custom}, anon=anon)
        st, an2 = call("PUT", "/api/settings/llm", {"provider": "ollama"}, anon=anon)
        st, an3 = call("PUT", "/api/settings/llm",
                       {"provider": "custom", "base_url": fake_base, "model": "fake-call"}, anon=anon)
        st, an_test = call("POST", "/api/settings/llm/test", {}, anon=anon)
        lf_an = last_fake()
        check("匿名临时 Key 库：切到 Ollama 不丢，切回 custom 自动恢复并使用原 Key",
              an1.get("api_key_set") is True and an2.get("api_key_set") is False
              and an3.get("api_key_set") is True and an_test.get("ok") is True
              and lf_an.get("authorization") == "Bearer " + key_anon_custom,
              f"away={an2.get('api_key_set')} back={an3.get('api_key_set')}")

        # ---------- 3. 首页快捷问题 ----------
        home_prompts.clear_cache()
        # A 当前是 custom + 视觉 openai，但文本仍 fake-call；改成 fake-home 模型调假模型生成
        call("PUT", "/api/settings/llm",
             {"provider": "custom", "base_url": fake_base, "model": "fake-home", "api_key": key_custom},
             token=tok_a)
        before = fake_count()
        st, hp1 = call("GET", "/api/chat/home-prompts?limit=6", token=tok_a)
        reqs_after_first = fake_count() - before
        items1 = hp1.get("items") if isinstance(hp1, dict) else []
        labels1 = [x.get("label") for x in items1 or []]
        texts1 = [x.get("text") for x in items1 or []]
        # 假模型请求：模型收到的是 home_prompts 任务，响应里异常条目被清洗
        with FAKE_LOCK:
            home_reqs = [r for r in FAKE_REQS if r.get("model") == "fake-home"]
            last_home = home_reqs[-1] if home_reqs else {}
            last_home_all = list(home_reqs)
        check("首页快捷问题（有模型）：走大模型生成，返回 6 条、来源 llm、条目非空且已清洗异常内容",
              st == 200 and isinstance(hp1, dict) and hp1.get("source") == "llm"
              and len(items1 or []) == 6
              and all(isinstance(x.get("label"), str) and x.get("label").strip() for x in items1)
              and all(isinstance(x.get("text"), str) and x.get("text").strip() for x in items1)
              and all("<b>" not in t and "http" not in t for t in texts1)
              and reqs_after_first == 1 and last_home.get("authorization") == "Bearer " + key_custom,
              f"status={st} source={hp1.get('source') if isinstance(hp1, dict) else '?'} n={len(items1 or [])} reqs={reqs_after_first}")
        st, hp2 = call("GET", "/api/chat/home-prompts?limit=6", token=tok_a)
        check("首页快捷问题（缓存池）：第二次打开不重复调用模型（缓存命中），仍返回 6 条",
              st == 200 and isinstance(hp2, dict) and hp2.get("source") == "llm"
              and len(hp2.get("items") or []) == 6 and (fake_count() - before) == 1,
              f"reqs_total={fake_count() - before}")

        # 模型返回坏 JSON -> 回退本地题库
        home_prompts.clear_cache()
        call("PUT", "/api/settings/llm",
             {"provider": "custom", "base_url": fake_base, "model": "fake-bad-home"},
             token=tok_a)
        st, hp_bad = call("GET", "/api/chat/home-prompts?limit=6", token=tok_a)
        items_bad = hp_bad.get("items") if isinstance(hp_bad, dict) else []
        curated_labels = {x["label"] for x in home_prompts.CURATED}
        check("首页快捷问题（模型返回坏 JSON）：回退本地日常题库，仍返回 6 条有效问题",
              st == 200 and hp_bad.get("source") == "curated" and len(items_bad or []) == 6
              and all(x.get("label") in curated_labels for x in items_bad),
              f"source={hp_bad.get('source') if isinstance(hp_bad, dict) else '?'} n={len(items_bad or [])}")

        # 无模型/不可达 -> 回退本地题库
        anon_none = "anon-v11-none-" + run_id
        anons.append(anon_none)
        call("PUT", "/api/settings/llm",
             {"provider": "ollama", "base_url": "http://127.0.0.1:1/v1", "model": "no-such-model"},
             anon=anon_none)
        home_prompts.clear_cache()
        st, hp_none = call("GET", "/api/chat/home-prompts?limit=6", anon=anon_none)
        items_none = hp_none.get("items") if isinstance(hp_none, dict) else []
        check("首页快捷问题（模型不可达/未配 Key）：快速回退本地日常题库，返回 6 条",
              st == 200 and hp_none.get("source") == "curated" and len(items_none or []) == 6
              and all(x.get("label") in curated_labels for x in items_none),
              f"source={hp_none.get('source') if isinstance(hp_none, dict) else '?'} n={len(items_none or [])}")

        # 参数边界：limit=9 (>MAX_LIMIT=8) -> 422
        st_bad, _ = call("GET", "/api/chat/home-prompts?limit=9", anon=anon_none)
        st_zero, _ = call("GET", "/api/chat/home-prompts?limit=0", anon=anon_none)
        check("首页快捷问题参数校验：limit 超出 1~8 返回 422", st_bad == 422 and st_zero == 422, f"{st_bad}/{st_zero}")

        # 匿名清理后临时 Key 库失效
        call("DELETE", "/api/settings/llm/temp", anon=anon)
        st, an_after = call("GET", "/api/settings/llm", anon=anon)
        check("匿名清理后：临时 Key 库一起清掉（回到默认 scope，不回显任何 Key）",
              an_after.get("scope") == "default" and not (an_after.get("saved_key_providers") or []),
              f"scope={an_after.get('scope')}")

        # ---------- 4. 日志与 Key 不泄露 ----------
        with appdb.cursor() as cur:
            cur.execute(
                "SELECT id, user_id, provider, model, purpose, ok, error_code FROM llm_call_log WHERE id > %s ORDER BY id",
                (max_log_id,),
            )
            logs = cur.fetchall()
        logs_text = json.dumps(logs, ensure_ascii=False, default=str)
        purposes = {r.get("purpose") for r in logs}
        all_keys = [key_custom, key_ds, key_legacy, key_newer, key_anon_custom, "sk-v11-vision-" + run_id]
        check("llm_call_log：记录 home_prompts 调用且不含任何 Key 字面量",
              "home_prompts" in purposes and len(logs) >= 4 and all(k not in logs_text for k in all_keys),
              f"purpose_has_home={'home_prompts' in purposes} rows={len(logs)}")
        check("全流程 backend/.env 字节未变（Key 只存账号 Key 库/匿名内存，不写 .env）",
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
        with appdb.cursor(commit=True) as cur:
            cur.execute("DELETE FROM llm_call_log WHERE id > %s", (max_log_id,))
            for name in usernames:
                cur.execute("DELETE FROM users WHERE username = %s", (name,))

    # 收尾：确认测试用户的私有配置与 Key 库记录已随用户级联清理
    with appdb.cursor() as cur:
        cur.execute("SELECT COUNT(*) AS c FROM user_api_keys WHERE user_id IN (%s, %s)", (uid_a, uid_b))
        leftover_vault = int(cur.fetchone()["c"])
        cur.execute("SELECT COUNT(*) AS c FROM user_private_settings WHERE user_id IN (%s, %s)", (uid_a, uid_b))
        leftover_cfg = int(cur.fetchone()["c"])
    check("收尾：测试用户与其私有配置/Key 库记录已清理干净",
          leftover_vault == 0 and leftover_cfg == 0, f"vault={leftover_vault} cfg={leftover_cfg}")
    check("收尾：backend/.env 仍字节级一致",
          (ENV_FILE.read_bytes() if ENV_FILE.exists() else b"") == env_bytes_before)

    passed = sum(1 for _, ok, _ in RESULTS if ok)
    print(f"\n合计 {passed}/{len(RESULTS)} 通过")
    return 0 if passed == len(RESULTS) else 1


if __name__ == "__main__":
    sys.exit(main())
