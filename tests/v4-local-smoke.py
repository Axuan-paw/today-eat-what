"""V4 本地 Ollama 真实模型冒烟（需要本机 Ollama 已启动且模型已 pull）。

跑法（仓库根目录，默认 qwen2.5:7b-instruct）：
    backend\\.venv\\Scripts\\python.exe tests\\v4-local-smoke.py
可用环境变量覆盖：
    LOCAL_MODEL=qwen2.5:7b-instruct  LOCAL_BASE=http://127.0.0.1:11434/v1
说明：不改 backend/.env；只通过子进程环境变量把后端临时切到 ollama。
覆盖：Ollama /api/tags 有模型 → 设置页「测试连接」→ 真实对话推荐（中文正文、意图过滤、3+1、
      延迟）→ 「换一批」不重复 → 解释追问「为什么推荐这个」→ 清理临时用户/日志。
退出码 0 = 全过（模型不存在会明确 SKIP/FAIL），1 = 有失败。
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
LOCAL_BASE = os.environ.get("LOCAL_BASE", "http://127.0.0.1:11434/v1")
LOCAL_MODEL = os.environ.get("LOCAL_MODEL", "qwen2.5:7b-instruct")
OLLAMA_ROOT = LOCAL_BASE.rsplit("/v1", 1)[0]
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


def call(base: str, method: str, path: str, body=None, token: str | None = None, timeout: int = 120):
    data = json.dumps(body, ensure_ascii=False).encode("utf-8") if body is not None else None
    h = {"Content-Type": "application/json"} if body is not None else {}
    if token:
        h["Authorization"] = "Bearer " + token
    req = urllib.request.Request(base + path, data=data, method=method, headers=h)
    try:
        with urllib.request.urlopen(req, timeout=timeout) as r:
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


def names_of(r: dict) -> list[str]:
    out = [e["dish"]["name"] for e in (r.get("top") or []) if isinstance(e, dict) and e.get("dish")]
    if isinstance(r.get("explore"), dict) and r["explore"].get("dish"):
        out.append(r["explore"]["dish"]["name"])
    return out


def main() -> int:
    env_backup = ENV_FILE.read_bytes() if ENV_FILE.exists() else None
    proc = None
    uid = None
    max_log_id = 0
    try:
        # 1. 模型是否已就绪
        try:
            with urllib.request.urlopen(OLLAMA_ROOT + "/api/tags", timeout=8) as r:
                tags = json.loads(r.read().decode("utf-8"))
            models = [m.get("name", "") for m in (tags.get("models") or [])]
            has_model = any(m == LOCAL_MODEL or m.split(":")[0] == LOCAL_MODEL.split(":")[0] and ":" not in LOCAL_MODEL for m in models)
            check(f"Ollama 已就绪且存在模型 {LOCAL_MODEL}", has_model, f"已装模型={models}")
            if not has_model:
                return 1
        except Exception as exc:
            check("Ollama 服务可访问", False, str(exc))
            return 1

        with appdb.cursor() as cur:
            cur.execute("SELECT COALESCE(MAX(id), 0) m FROM llm_call_log")
            max_log_id = int(cur.fetchone()["m"])

        port = free_port()
        base = f"http://127.0.0.1:{port}"
        env = os.environ.copy()
        env.update(
            {
                "LLM_PROVIDER": "ollama",
                "LLM_BASE_URL": LOCAL_BASE,
                "LLM_MODEL": LOCAL_MODEL,
                "LLM_API_KEY": "",
                "LLM_RATE_LIMIT_PER_MIN": "1000",
                "LLM_MAX_CONCURRENCY": "2",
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
        for _ in range(100):
            try:
                st, body = call(base, "GET", "/api/health", timeout=5)
                if st == 200 and isinstance(body, dict) and body.get("status") == "ok":
                    ready = True
                    break
            except Exception:
                pass
            time.sleep(0.2)
        check("本地后端启动（provider=ollama，环境变量覆盖，未改 .env）", ready)
        if not ready:
            return 1

        # 2. 设置页测试连接（真实发一条最小请求）
        t0 = time.monotonic()
        st, test_res = call(
            base,
            "POST",
            "/api/settings/llm/test",
            {"provider": "ollama", "base_url": LOCAL_BASE, "model": LOCAL_MODEL},
            timeout=110,
        )
        test_ms = int((time.monotonic() - t0) * 1000)
        check(
            "设置页「测试连接」对本地 Ollama 返回 ok",
            st == 200 and isinstance(test_res, dict) and test_res.get("ok") is True,
            f"{test_ms}ms detail={str((test_res or {}).get('detail') if isinstance(test_res, dict) else test_res)[:80]}",
        )

        # 临时用户 + 中性画像
        uname = "local_" + secrets.token_hex(4)
        upw = secrets.token_urlsafe(9)
        st, reg = call(base, "POST", "/api/auth/register", {"username": uname, "password": upw})
        token = reg.get("token") if isinstance(reg, dict) else None
        uid = int(reg["user"]["id"]) if token else None
        check("注册真实模型冒烟临时用户", st == 201 and bool(token), f"user={uname}")
        if not token:
            return 1
        st, _ = call(
            base,
            "PUT",
            "/api/profile",
            {
                "hometown": "", "cuisine": "不限", "taste": [], "goals": [], "avoidHard": [], "avoidSoft": [],
                "budget": None, "mood": "", "headcount": 1, "diningCompanions": [], "portionSize": "中",
                "age": None, "gender": None, "meal_period": None,
            },
            token=token,
        )
        check("中性画像保存成功", st == 200, f"status={st}")

        # 3. 真实对话推荐：预算30以内、清淡、不要香菜
        t0 = time.monotonic()
        st, r1 = call(
            base,
            "POST",
            "/api/chat/recommend",
            {"message": "预算30以内，想吃清淡一点，不要香菜", "opts": {"history": []}},
            token=token,
            timeout=120,
        )
        ms1 = int((time.monotonic() - t0) * 1000)
        n1 = names_of(r1) if isinstance(r1, dict) else []
        entries1 = list((r1 or {}).get("top") or [])
        if (r1 or {}).get("explore"):
            entries1.append(r1["explore"])
        ok_cons = bool(entries1)
        for e in entries1:
            d = e.get("dish") or {}
            hay = str(d.get("name") or "") + " " + " ".join(str(t) for t in (d.get("tags") or []))
            if d.get("price") is not None and float(d["price"]) > 30 + 1e-6:
                ok_cons = False
            if "香菜" in hay:
                ok_cons = False
            if d.get("spicy") is not None and int(d["spicy"]) > 1:
                ok_cons = False
            if d.get("heaviness") == "heavy" or "油炸" in hay or "重口" in hay:
                ok_cons = False
        check(
            "本地真模型首轮推荐：HTTP 200、source=llm、返回 3+1（或 3 道）、非空中文理由、满足预算/清淡/无忌口",
            st == 200 and isinstance(r1, dict) and r1.get("source") == "llm"
            and r1.get("dish") is not None and len(n1) >= 3 and len(set(n1)) == len(n1)
            and bool(str(r1.get("reply") or "").strip()) and ok_cons
            and all(isinstance(e.get("reason"), str) and len(e["reason"].strip()) >= 2 for e in (r1.get("top") or [])),
            f"{ms1}ms names={n1} explore={bool((r1 or {}).get('explore'))} reply={str((r1 or {}).get('reply'))[:50]}",
        )
        check("本地真模型：返回菜品都来自候选/系统菜（dish==top[0]）",
            isinstance(r1, dict) and r1.get("dish") and (r1.get("top") or []) and r1["dish"]["name"] == r1["top"][0]["dish"]["name"],
            f"dish={((r1 or {}).get('dish') or {}).get('name')}")
        intent1 = (r1 or {}).get("intent") or {}
        check("本地 7B：规则意图解析生效（预算≤30、清淡、香菜忌口）",
            any("预算≤30元" in x for x in (intent1.get("applied") or []))
            and any("清淡" in x for x in (intent1.get("applied") or []))
            and any("香菜" in x for x in (intent1.get("applied") or [])),
            f"applied={intent1.get('applied')}")

        # 4. 换一批：真实模型 + 多轮
        t0 = time.monotonic()
        conv = [
            {"role": "user", "content": "预算30以内，想吃清淡一点，不要香菜"},
            {"role": "assistant", "content": str(r1.get("reply") or "") + "（推荐了：" + "、".join(n1) + "）"},
            {"role": "user", "content": "换一批"},
        ]
        st, r2 = call(
            base,
            "POST",
            "/api/chat/recommend",
            {"message": "换一批", "opts": {"recentShown": n1, "conversation": conv}},
            token=token,
            timeout=120,
        )
        ms2 = int((time.monotonic() - t0) * 1000)
        n2 = names_of(r2) if isinstance(r2, dict) else []
        intent2 = (r2 or {}).get("intent") or {}
        check(
            "本地真模型「换一批」：action=another、返回新一批、不与上一批重复",
            st == 200 and isinstance(r2, dict) and r2.get("source") == "llm"
            and intent2.get("action") == "another" and len(n2) >= 3
            and set(n2).isdisjoint(n1),
            f"{ms2}ms names={n2}",
        )

        # 5. 追问解释
        last = {
            "dish_name": n2[0],
            "reason": (r2.get("top") or [{}])[0].get("reason", ""),
            "hits": (r2.get("debug") or {}).get("hits") or [],
            "top": n2,
            "source": "llm",
        }
        t0 = time.monotonic()
        st, ex = call(
            base,
            "POST",
            "/api/chat/recommend",
            {"message": "为什么推荐这个", "opts": {"lastRecommendation": last, "conversation": conv}},
            token=token,
            timeout=120,
        )
        ms3 = int((time.monotonic() - t0) * 1000)
        reply = str((ex or {}).get("reply") or "")
        check(
            "本地真模型追问「为什么推荐这个」：strategy=explain、source=llm、回复含菜名且不是模板降级",
            st == 200 and isinstance(ex, dict) and ex.get("strategy") == "explain" and ex.get("dish") is None
            and ex.get("source") == "llm" and n2[0] in reply and len(reply) >= 8,
            f"{ms3}ms reply={reply[:80]}",
        )
        print(f"本地模型延迟参考：首推 {ms1}ms / 换一批 {ms2}ms / 解释 {ms3}ms")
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
        with appdb.cursor(commit=True) as cur:
            if uid:
                cur.execute("DELETE FROM recommendation_feedback WHERE user_id = %s", (uid,))
                cur.execute("DELETE FROM pick_history WHERE user_id = %s", (uid,))
                cur.execute("DELETE FROM user_sessions WHERE user_id = %s", (uid,))
                cur.execute("DELETE FROM user_preference_tags WHERE user_id = %s", (uid,))
                cur.execute("DELETE FROM dining_companions WHERE user_id = %s", (uid,))
                cur.execute("DELETE FROM user_profiles WHERE user_id = %s", (uid,))
                cur.execute("DELETE FROM users WHERE id = %s", (uid,))
            cur.execute("DELETE FROM llm_call_log WHERE id > %s", (max_log_id,))

    passed = sum(1 for _, ok, _ in RESULTS if ok)
    print(f"\n合计 {passed}/{len(RESULTS)} 通过")
    return 0 if passed == len(RESULTS) else 1


if __name__ == "__main__":
    raise SystemExit(main())
