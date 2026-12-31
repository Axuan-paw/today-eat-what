"""V3.0 M3-h 统一接口验收测试（零新增依赖，照 v2f-api-test.py 写法）。

跑法（仓库根目录）：
    backend\\.venv\\Scripts\\python.exe tests\\v3-api-test.py

覆盖 docs/02-规划与手册/34-V3执行手册.md §9：
1. /api/settings/llm GET/PUT/test（key 脱敏）
2. /api/system/capabilities
3. /api/chat/recommend（mock ok → source=llm）
4. 回退：LLM_MOCK_MODE=bad_json 另一实例 → source=rule
5. 用户自建菜（simple / include_mine=0 / 默认可见 / 删除清理）
6. /api/dishes/suggest-tags（mock → source=llm；bad_json → source=rule）
7. /api/vision/parse（1x1 png mock → items 数组；非图片/坏内容/超 5MB → 4xx）
8. 收尾：菜品回到基线、无 V3- 残留、.env 字节还原、画像恢复

注意：测试会临时改 backend/.env（PUT /api/settings/llm），测前备份文本、测后恢复；
子进程用 env 传 LLM_PROVIDER=mock，不把 mock 写进 .env。测试产生的 llm_call_log 行也清理。
退出码 0 = 全过，1 = 有失败。
"""

from __future__ import annotations

import base64
import json
import os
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
from app.routers.dishes import VOCAB  # noqa: E402

if hasattr(sys.stdout, "reconfigure"):
    sys.stdout.reconfigure(encoding="utf-8")

ENV_FILE = ROOT / "backend" / ".env"
RESULTS: list[tuple[str, bool, str]] = []
PNG_1X1_B64 = (
    "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+/p9sAAAAASUVORK5CYII="
)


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


def call(method: str, path: str, body=None, headers=None):
    data = json.dumps(body, ensure_ascii=False).encode("utf-8") if body is not None else None
    h = {"Content-Type": "application/json"} if body is not None else {}
    h.update(headers or {})
    req = urllib.request.Request(BASE + path, data=data, method=method, headers=h)
    try:
        with urllib.request.urlopen(req, timeout=20) as r:
            raw = r.read().decode("utf-8")
            try:
                parsed = json.loads(raw) if raw.strip() else None
            except Exception:
                parsed = raw
            return r.status, parsed, dict(r.headers)
    except urllib.error.HTTPError as e:
        raw = e.read().decode("utf-8")
        try:
            return e.code, json.loads(raw), dict(e.headers)
        except Exception:
            return e.code, raw, dict(e.headers)


def start_server(mode: str):
    """起一个临时 uvicorn（随机端口），env 传 mock；返回 (proc, base_url)。"""
    global BASE
    port = free_port()
    base = f"http://127.0.0.1:{port}"
    BASE = base
    env = os.environ.copy()
    env.update(
        {
            "LLM_PROVIDER": "mock",
            "LLM_MOCK_MODE": mode,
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
            st, body, _ = call("GET", "/api/health")
            if st == 200 and isinstance(body, dict) and body.get("status") == "ok":
                return proc, base
        except Exception:
            pass
        time.sleep(0.2)
    proc.kill()
    raise RuntimeError(f"后端没起来（mode={mode}）")


def stop_server(proc) -> None:
    try:
        proc.terminate()
        proc.wait(timeout=5)
    except Exception:
        try:
            proc.kill()
        except Exception:
            pass


def main() -> int:
    global BASE
    env_backup = ENV_FILE.read_bytes() if ENV_FILE.exists() else None
    procs = []
    max_log_id = None
    created_id = None
    baseline_dishes = None
    orig_profile = None
    try:
        with appdb.cursor() as cur:
            cur.execute("SELECT COALESCE(MAX(id), 0) AS m FROM llm_call_log")
            max_log_id = int((cur.fetchone() or {}).get("m") or 0)

        # ---------- 实例 1：mock ok ----------
        proc_ok, BASE = start_server("ok")
        procs.append(proc_ok)

        st, dishes0, _ = call("GET", "/api/dishes")
        baseline_dishes = len(dishes0) if st == 200 and isinstance(dishes0, list) else None
        st, orig_profile, _ = call("GET", "/api/profile")
        profile_before = orig_profile

        # ---------- 1. 设置页脱敏与保存 ----------
        st, s0, _ = call("GET", "/api/settings/llm")
        need_keys = {"provider", "base_url", "model", "api_key_set", "vision_model", "vision_base_url", "vision_api_key_set"}
        check(
            "GET /api/settings/llm 结构完整且不回显 key",
            st == 200
            and isinstance(s0, dict)
            and need_keys.issubset(s0.keys())
            and "api_key" not in s0
            and "vision_api_key" not in s0
            and isinstance(s0.get("api_key_set"), bool)
            and isinstance(s0.get("vision_api_key_set"), bool),
            f"keys={sorted(s0.keys()) if isinstance(s0, dict) else s0}",
        )
        st, s1, _ = call("PUT", "/api/settings/llm", {"provider": "deepseek", "model": "deepseek-chat"})
        check(
            "PUT /api/settings/llm 后 GET 生效且 key 仍脱敏",
            st == 200 and isinstance(s1, dict) and s1.get("provider") == "deepseek" and s1.get("model") == "deepseek-chat"
            and "api_key" not in s1 and isinstance(s1.get("api_key_set"), bool),
            f"status={st} provider={s1.get('provider') if isinstance(s1, dict) else '?'}",
        )
        st, s2, _ = call("GET", "/api/settings/llm")
        check(
            "GET 再次读取配置为刚保存的 deepseek/deepseek-chat",
            st == 200 and isinstance(s2, dict) and s2.get("provider") == "deepseek" and s2.get("model") == "deepseek-chat",
        )
        st, t1, _ = call("POST", "/api/settings/llm/test", None)
        check("POST /api/settings/llm/test（mock）→ ok:true", st == 200 and isinstance(t1, dict) and t1.get("ok") is True, f"body={t1}")

        # ---------- 2. 能力检查 ----------
        st, cap, _ = call("GET", "/api/system/capabilities")
        cap_keys = {"gpu", "vram_gb", "ram_gb", "ollama", "verdict", "reasons"}
        check(
            "GET /api/system/capabilities 结构完整且 verdict 合法",
            st == 200 and isinstance(cap, dict) and cap_keys.issubset(cap.keys())
            and cap.get("verdict") in ("local_ok", "local_limited", "cloud_only")
            and isinstance(cap.get("reasons"), list),
            f"verdict={cap.get('verdict') if isinstance(cap, dict) else '?'}",
        )

        # ---------- 3. 对话推荐（mock → llm） ----------
        st, chat1, _ = call("POST", "/api/chat/recommend", {"message": "想吃点清淡的"})
        top1 = chat1.get("top") if isinstance(chat1, dict) else None
        exp1 = chat1.get("explore") if isinstance(chat1, dict) else None
        dish_names = {d.get("name") for d in (dishes0 or [])}
        ok_top = isinstance(top1, list) and 1 <= len(top1) <= 3 and all(isinstance(x, dict) and isinstance(x.get("dish"), dict) for x in top1)
        ok_exp = exp1 is None or (isinstance(exp1, dict) and isinstance(exp1.get("dish"), dict))
        check(
            "POST /api/chat/recommend（mock ok）→ source=llm 且 top/explore 合法",
            st == 200 and isinstance(chat1, dict) and chat1.get("source") == "llm" and ok_top and ok_exp
            and isinstance(chat1.get("reply"), str) and bool(chat1.get("reply"))
            and isinstance(chat1.get("dish"), dict) and chat1["dish"].get("name") in dish_names,
            f"source={chat1.get('source') if isinstance(chat1, dict) else '?'} top={len(top1) if isinstance(top1, list) else '?'}",
        )
        dbg1 = chat1.get("debug") if isinstance(chat1, dict) and isinstance(chat1.get("debug"), dict) else {}
        check(
            "chat/recommend（llm）debug 与 top[0] 对齐且含 tier/pool_size",
            ok_top and isinstance(dbg1.get("tier"), str) and isinstance(dbg1.get("pool_size"), int)
            and dbg1.get("pool_size") >= 1 and isinstance(chat1.get("dish"), dict)
            and chat1["dish"].get("name") == top1[0]["dish"].get("name"),
            f"debug={dbg1}",
        )

        # ---------- 5. 用户自建菜（匿名=默认用户也可建） ----------
        st, mine, _ = call("POST", "/api/dishes", {
            "name": "V3-测试菜",
            "cuisine": "其他",
            "mode": "simple",
            "tags": ["清淡"],
            "price": 12,
        })
        created_id = mine.get("id") if isinstance(mine, dict) else None
        check(
            "POST /api/dishes（simple）→ 201 且 is_mine/owner_id/tags_complete=0",
            201 <= st < 300 and isinstance(mine, dict) and mine.get("is_mine") is True
            and mine.get("owner_id") is not None and mine.get("tags_complete") == 0,
            f"status={st} name={mine.get('name') if isinstance(mine, dict) else '?'}",
        )
        st, sys_only, _ = call("GET", "/api/dishes?include_mine=0")
        check(
            "GET /api/dishes?include_mine=0 不含自建菜",
            st == 200 and isinstance(sys_only, list) and all(d.get("name") != "V3-测试菜" for d in sys_only),
        )
        st, with_mine, _ = call("GET", "/api/dishes")
        check(
            "GET /api/dishes 默认包含自建菜",
            st == 200 and isinstance(with_mine, list) and any(d.get("name") == "V3-测试菜" for d in with_mine),
        )
        if created_id:
            st, _, _ = call("DELETE", f"/api/dishes/{created_id}")
            created_id = None
            check("DELETE 自建菜 → 200", st == 200, f"status={st}")

        # ---------- 6a. suggest-tags（mock → llm，词表内） ----------
        st, sug, _ = call("POST", "/api/dishes/suggest-tags", {"name": "红烧肉", "cuisine": "江浙"})
        suggestion = sug.get("suggestion") if isinstance(sug, dict) else None
        vocab_ok = isinstance(suggestion, dict)
        if vocab_ok:
            for field in ("cuisine",):
                vocab_ok = vocab_ok and suggestion.get(field) in VOCAB[field]
            for field in ("type",):
                vocab_ok = vocab_ok and suggestion.get(field) in VOCAB[field]
            for field in ("taste", "health", "mood", "meal", "ingredient"):
                vals = suggestion.get(field) or []
                vocab_ok = vocab_ok and isinstance(vals, list) and all(v in VOCAB[field] for v in vals)
        check(
            "POST /api/dishes/suggest-tags（mock）→ source=llm 且词表内",
            st == 200 and isinstance(sug, dict) and sug.get("source") == "llm" and vocab_ok,
            f"source={sug.get('source') if isinstance(sug, dict) else '?'}",
        )

        # ---------- 7. 图片识别（mock） ----------
        st, vis, _ = call("POST", "/api/vision/parse", {"image_base64": PNG_1X1_B64, "mime": "image/png"})
        check(
            "POST /api/vision/parse（mock）→ items 数组",
            st == 200 and isinstance(vis, dict) and isinstance(vis.get("items"), list) and len(vis["items"]) >= 1
            and isinstance(vis["items"][0].get("name"), str),
            f"items={vis.get('items') if isinstance(vis, dict) else vis}",
        )
        st, v_bad_mime, _ = call("POST", "/api/vision/parse", {"image_base64": PNG_1X1_B64, "mime": "text/plain"})
        check("vision 非 image/* mime → 4xx", 400 <= st < 500 and isinstance(v_bad_mime, dict) and bool(v_bad_mime.get("detail")), f"status={st}")
        fake_b64 = base64.b64encode(b"this is not an image").decode()
        st, v_fake, _ = call("POST", "/api/vision/parse", {"image_base64": fake_b64, "mime": "image/png"})
        check("vision 非图片内容（坏魔数）→ 4xx", 400 <= st < 500 and isinstance(v_fake, dict) and bool(v_fake.get("detail")), f"status={st}")
        big_b64 = base64.b64encode(b"\x00" * (5 * 1024 * 1024 + 1)).decode()
        st, v_big, _ = call("POST", "/api/vision/parse", {"image_base64": big_b64, "mime": "image/png"})
        check("vision 超 5MB → 4xx", 400 <= st < 500 and isinstance(v_big, dict) and bool(v_big.get("detail")), f"status={st}")

        # ---------- 4 & 6b. 实例 2：mock bad_json → 规则回退 ----------
        stop_server(proc_ok)
        procs.remove(proc_ok)
        proc_bad, BASE = start_server("bad_json")
        procs.append(proc_bad)

        st, chat2, _ = call("POST", "/api/chat/recommend", {"message": "想吃点清淡的"})
        top2 = chat2.get("top") if isinstance(chat2, dict) else None
        check(
            "POST /api/chat/recommend（bad_json）→ source=rule 且 dish 非空、top 1~3",
            st == 200 and isinstance(chat2, dict) and chat2.get("source") == "rule"
            and isinstance(chat2.get("dish"), dict) and bool(chat2["dish"].get("name"))
            and isinstance(top2, list) and 1 <= len(top2) <= 3,
            f"source={chat2.get('source') if isinstance(chat2, dict) else '?'} top={len(top2) if isinstance(top2, list) else '?'}",
        )
        st, sug2, _ = call("POST", "/api/dishes/suggest-tags", {"name": "红烧肉", "cuisine": "江浙"})
        sug2_body = sug2.get("suggestion") if isinstance(sug2, dict) else None
        check(
            "POST /api/dishes/suggest-tags（bad_json）→ source=rule 且结构合法",
            st == 200 and isinstance(sug2, dict) and sug2.get("source") == "rule"
            and isinstance(sug2_body, dict) and "cuisine" in sug2_body and "type" in sug2_body,
            f"source={sug2.get('source') if isinstance(sug2, dict) else '?'}",
        )

        # 清理：删除自建菜（若还在）、llm_call_log 测试行、兜底清 V3- 残留
        if created_id:
            try:
                call("DELETE", f"/api/dishes/{created_id}")
            except Exception:
                pass
            created_id = None
        with appdb.cursor(commit=True) as cur:
            cur.execute("DELETE FROM dishes WHERE name LIKE 'V3-%'")
            cur.execute("DELETE FROM llm_call_log WHERE id > %s", (max_log_id or 0,))

        # 收尾断言（用实例 2 仍可读）
        st, dishes_end, _ = call("GET", "/api/dishes")
        st_p, profile_after, _ = call("GET", "/api/profile")
        check(
            "收尾：GET /api/dishes 回到基线且无 V3- 残留",
            st == 200 and isinstance(dishes_end, list) and len(dishes_end) == baseline_dishes
            and all(not str(d.get("name", "")).startswith("V3-") for d in dishes_end),
            f"count={len(dishes_end) if isinstance(dishes_end, list) else '?'} baseline={baseline_dishes}",
        )
        check("收尾：画像与测试前一致", st_p == 200 and profile_after == profile_before)
    except Exception as exc:
        check("测试执行未抛异常", False, repr(exc))
    finally:
        for proc in list(procs):
            stop_server(proc)
        procs.clear()
        # 恢复 .env（字节级）
        try:
            if env_backup is None:
                if ENV_FILE.exists():
                    ENV_FILE.unlink()
            else:
                ENV_FILE.write_bytes(env_backup)
        except Exception as exc:
            print("恢复 .env 失败:", exc)
        # 最后兜底清理（即使中途失败）
        try:
            with appdb.cursor(commit=True) as cur:
                cur.execute("DELETE FROM dishes WHERE name LIKE 'V3-%'")
                if max_log_id is not None:
                    cur.execute("DELETE FROM llm_call_log WHERE id > %s", (max_log_id,))
        except Exception:
            pass

    # .env 还原断言放在 finally 之后
    now_env = ENV_FILE.read_bytes() if ENV_FILE.exists() else None
    check("收尾：.env 已字节级还原", now_env == env_backup)

    passed = sum(1 for _, ok, _ in RESULTS if ok)
    print(f"\n合计 {passed}/{len(RESULTS)} 通过")
    return 0 if passed == len(RESULTS) else 1


if __name__ == "__main__":
    sys.exit(main())
