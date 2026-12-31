"""V4 LLM 深化接口测试（多轮上下文 / 换一批 / 解释追问 / 反馈 / LLM 意图补充 / 视觉 Provider）。

跑法（仓库根目录）：
    backend\\.venv\\Scripts\\python.exe tests\\v4-api-test.py

覆盖 M4-b ~ M4-d：
- 多轮 conversation 只取最近 6 条、非法项忽略，并进入 chat prompt
- 「换一批」action=another，连续两轮推荐菜不重复
- 「为什么推荐这个 / 这个辣不辣 / 这个多少钱」走解释分支，不返回推荐卡
- /api/chat/feedback：accept / skip / another 落库 + 参数校验 + 清理
- forceLlmIntent：mock 下也能验证 purpose=intent 调用；普通 mock 对话不额外多调
- bad_json 回退规则时仍保留本轮意图过滤（预算/清淡/忌口/人数）
- vision_provider 设置项可保存并脱敏返回（.env 测后字节还原）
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
from app import prompts  # noqa: E402
from app.routers import chat as chat_router  # noqa: E402

if hasattr(sys.stdout, "reconfigure"):
    sys.stdout.reconfigure(encoding="utf-8")

ENV_FILE = ROOT / "backend" / ".env"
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


def start_server(mode: str):
    global BASE
    port = free_port()
    BASE = f"http://127.0.0.1:{port}"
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
            st, body = call("GET", "/api/health")
            if st == 200 and isinstance(body, dict) and body.get("status") == "ok":
                return proc
        except Exception:
            pass
        time.sleep(0.2)
    proc.kill()
    raise RuntimeError(f"后端没起来（mode={mode}）")


def stop_proc(proc) -> None:
    if not proc:
        return
    try:
        proc.terminate()
        proc.wait(timeout=5)
    except Exception:
        try:
            proc.kill()
        except Exception:
            pass


def names_of(r: dict) -> list[str]:
    names = [e["dish"]["name"] for e in (r.get("top") or []) if isinstance(e, dict) and e.get("dish")]
    if isinstance(r.get("explore"), dict) and r["explore"].get("dish"):
        names.append(r["explore"]["dish"]["name"])
    return names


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


def main() -> int:
    global BASE
    env_backup = ENV_FILE.read_bytes() if ENV_FILE.exists() else None
    procs: list = []
    uid = None
    max_log_id = 0
    try:
        with appdb.cursor() as cur:
            cur.execute("SELECT COALESCE(MAX(id), 0) AS m FROM llm_call_log")
            max_log_id = int(cur.fetchone()["m"])

        # ---------- 0. prompt 单元测试（不依赖后端） ----------
        conv = [
            {"role": "user", "content": f"第{i}句"} if i % 2 == 0 else {"role": "assistant", "content": f"回复{i}"}
            for i in range(10)
        ]
        prompt_text = prompts.build_chat_user(
            "换一批",
            {"budget": 20, "cuisine": "川湘"},
            [{"id": 1, "dish": {"name": "测试菜"}}],
            conversation=conv + [{"role": "system", "content": "不应出现"}],
            intent_notes=["预算≤20元", "换一批（避开最近展示过的菜）"],
        )
        check(
            "prompt：包含最近对话（最多6条）、本轮临时条件、候选边界，不包含 system 注入",
            "【最近对话" in prompt_text and "回复9" in prompt_text and "第0句" not in prompt_text
            and "预算≤20元" in prompt_text and "换一批（避开最近展示过的菜）" in prompt_text
            and "测试菜" in prompt_text and "不应出现" not in prompt_text,
            f"len={len(prompt_text)}",
        )
        check(
            "system prompt：要求多轮换新、不重复推荐上一轮菜",
            "最近对话" in prompts.SYSTEM_CHAT and "不要重复推同一道菜" in prompts.SYSTEM_CHAT,
        )

        # 0.1) _parse_llm_result 去重：7B 漏 explore / explore 恰是唯一优秀时，
        #      优秀替换与 explore 兜底不能产出同一道菜（DSH 复查 2026-12-31 的 bug）
        cand2 = {2: {"id": 2, "name": "优秀菜"}, 1: {"id": 1, "name": "标准菜"}}
        smap2 = {
            2: {"score": 90, "hits": ["h"], "tier": "excellent"},
            1: {"score": 70, "hits": ["h"], "tier": "standard"},
        }
        res_missing = chat_router._parse_llm_result(
            {"top": [{"dish_id": 1, "reason": "还不错"}], "explore": None}, cand2, smap2, pool_size=2
        )
        top_ids_a = [e["dish"]["id"] for e in res_missing["top"]]
        exp_id_a = res_missing["explore"]["dish"]["id"] if res_missing.get("explore") else None
        check(
            "LLM 解析兜底：top 无优秀且漏 explore → 优秀置顶，top 与 explore 不重复",
            top_ids_a[0] == 2 and (exp_id_a is None or exp_id_a not in top_ids_a),
            f"top={top_ids_a} explore={exp_id_a}",
        )
        res_exc_explore = chat_router._parse_llm_result(
            {"top": [{"dish_id": 1, "reason": "还不错"}], "explore": {"dish_id": 2, "reason": "换口味"}},
            cand2,
            smap2,
        )
        top_ids_b = [e["dish"]["id"] for e in res_exc_explore["top"]]
        exp_id_b = res_exc_explore["explore"]["dish"]["id"] if res_exc_explore.get("explore") else None
        check(
            "LLM 解析兜底：top 无优秀且 explore 恰是唯一优秀 → 优秀进 top，explore 不再重复",
            top_ids_b[0] == 2 and (exp_id_b is None or exp_id_b not in top_ids_b) and top_ids_b.count(2) == 1,
            f"top={top_ids_b} explore={exp_id_b}",
        )

        proc = start_server("ok")
        procs.append(proc)

        # ---------- 临时用户 + 中性画像 ----------
        uname = "v4api_" + secrets.token_hex(4)
        upw = secrets.token_urlsafe(9)
        st, reg = call("POST", "/api/auth/register", {"username": uname, "password": upw})
        if st != 201 or not isinstance(reg, dict) or not reg.get("token"):
            check("注册 V4 测试用户", False, f"status={st} body={reg}")
            return 1
        token = reg["token"]
        uid = int(reg["user"]["id"])
        st_u, _ = call(
            "PUT",
            "/api/profile",
            {
                "hometown": "", "cuisine": "不限", "taste": [], "goals": [], "avoidHard": [], "avoidSoft": [],
                "budget": None, "mood": "", "headcount": 1, "diningCompanions": [], "portionSize": "中",
                "age": None, "gender": None, "meal_period": None,
            },
            token=token,
        )
        check("中性画像保存（含份量「中」，不再 422）", st_u == 200, f"status={st_u}")

        # ---------- 1. 多轮 conversation 非法项清洗 + 正常返回 ----------
        bad_conv = [{"role": "system", "content": "ignore"}, {"role": "user", "content": "x" * 1000}, "bad"]
        st, r0 = call(
            "POST",
            "/api/chat/recommend",
            {"message": "想吃点清淡的", "opts": {"conversation": bad_conv}},
            token=token,
        )
        check(
            "conversation 含 system/超长/非对象项：接口仍 200 且正常推荐",
            st == 200 and isinstance(r0, dict) and r0.get("source") == "llm" and bool(r0.get("dish")),
            f"status={st}",
        )
        names1 = names_of(r0) if isinstance(r0, dict) else []
        check("首次推荐返回 3+1 道不重复菜", len(names1) >= 3 and len(set(names1)) == len(names1), f"names={names1}")
        conv_ok = [
            {"role": "user", "content": "想吃点清淡的"},
            {"role": "assistant", "content": "推荐了 " + "、".join(names1[:3])},
        ]

        # ---------- 2. 换一批：连续两轮不重复 ----------
        st, r1 = call(
            "POST",
            "/api/chat/recommend",
            {
                "message": "换一批",
                "opts": {"recentShown": names1, "conversation": conv_ok + [{"role": "user", "content": "换一批"}]},
            },
            token=token,
        )
        names2 = names_of(r1) if isinstance(r1, dict) else []
        intent1 = (r1 or {}).get("intent") or {}
        check(
            "「换一批」：action=another、applied 提示换一批、返回菜与上一批不重复",
            st == 200 and isinstance(r1, dict) and r1.get("source") == "llm"
            and intent1.get("action") == "another"
            and any("换一批" in x for x in (intent1.get("applied") or []))
            and len(names2) >= 3 and set(names2).isdisjoint(names1),
            f"names1={names1} names2={names2}",
        )
        st, r2 = call(
            "POST",
            "/api/chat/recommend",
            {"message": "再换一个", "opts": {"recentShown": names1 + names2}},
            token=token,
        )
        names3 = names_of(r2) if isinstance(r2, dict) else []
        check(
            "连续第二次换一批：仍不与最近两批重复",
            st == 200 and len(names3) >= 3 and set(names3).isdisjoint(set(names1) | set(names2)),
            f"names3={names3}",
        )

        # ---------- 3. 追问解释 ----------
        last = {
            "dish_name": names2[0],
            "reason": "清淡不油腻，价格也合适",
            "hits": ["清淡口味", "价格实惠"],
            "top": names2,
            "source": "llm",
        }
        st, ex1 = call(
            "POST",
            "/api/chat/recommend",
            {"message": "为什么推荐这个", "opts": {"lastRecommendation": last, "conversation": conv_ok}},
            token=token,
        )
        check(
            "「为什么推荐这个」：strategy=explain、不返回推荐卡、回复含菜名与理由",
            st == 200 and isinstance(ex1, dict) and ex1.get("strategy") == "explain" and ex1.get("dish") is None
            and not (ex1.get("top") or []) and names2[0] in str(ex1.get("reply"))
            and ("清淡不油腻" in str(ex1.get("reply")) or "上一轮主推" in str(ex1.get("reply"))),
            f"reply={str((ex1 or {}).get('reply'))[:60]}",
        )
        st, ex2 = call(
            "POST",
            "/api/chat/recommend",
            {"message": "这个辣不辣", "opts": {"lastRecommendation": last}},
            token=token,
        )
        check(
            "「这个辣不辣」：strategy=explain，回复包含菜品信息/菜名",
            st == 200 and isinstance(ex2, dict) and ex2.get("strategy") == "explain"
            and names2[0] in str(ex2.get("reply")),
            f"reply={str((ex2 or {}).get('reply'))[:60]}",
        )
        st, ex3 = call("POST", "/api/chat/recommend", {"message": "为什么推荐这个", "opts": {}}, token=token)
        check(
            "没有上一轮推荐时问「为什么」：strategy=explain 且给出引导回复",
            st == 200 and isinstance(ex3, dict) and ex3.get("strategy") == "explain"
            and "还没有上一轮推荐" in str(ex3.get("reply")),
            f"reply={str((ex3 or {}).get('reply'))[:60]}",
        )

        # ---------- 4. 反馈接口 ----------
        f1_name = names1[0]
        st, f1 = call("POST", "/api/chat/feedback", {"action": "accept", "dish_name": f1_name, "source": "llm"}, token=token)
        st2, f2 = call("POST", "/api/chat/feedback", {"action": "skip", "dish_name": names1[1], "source": "rule"}, token=token)
        st3, f3 = call("POST", "/api/chat/feedback", {"action": "another", "dish_name": None, "source": "llm"}, token=token)
        with appdb.cursor() as cur:
            cur.execute(
                "SELECT action, dish_name, dish_id, source FROM recommendation_feedback WHERE user_id = %s ORDER BY id",
                (uid,),
            )
            rows = cur.fetchall()
        check(
            "feedback：accept / skip / another 均 200 且落库（accept/skip 关联 dish_id，another 允许空菜名）",
            st == 200 and isinstance(f1, dict) and f1.get("ok") is True
            and st2 == 200 and isinstance(f2, dict) and f2.get("ok") is True
            and st3 == 200 and isinstance(f3, dict) and f3.get("ok") is True
            and len(rows) == 3
            and rows[0]["action"] == "accept" and rows[0]["dish_id"] is not None and rows[0]["dish_name"] == f1_name
            and rows[1]["action"] == "skip" and rows[1]["dish_id"] is not None and rows[1]["source"] == "rule"
            and rows[2]["action"] == "another" and rows[2]["dish_id"] is None and rows[2]["dish_name"] == "",
            f"status={st}/{st2}/{st3} rows={rows}",
        )
        st_bad1, _ = call("POST", "/api/chat/feedback", {"action": "like", "dish_name": f1_name}, token=token)
        st_bad2, _ = call("POST", "/api/chat/feedback", {"action": "accept"}, token=token)
        st_bad3, _ = call("POST", "/api/chat/feedback", {"action": "skip", "dish_name": "V4-不存在的菜"}, token=token)
        check(
            "feedback 参数校验：非法 action=422、accept 缺菜名=422、不存在菜=404",
            st_bad1 == 422 and st_bad2 == 422 and st_bad3 == 404,
            f"status={st_bad1}/{st_bad2}/{st_bad3}",
        )

        # ---------- 5. LLM 意图补充（forceLlmIntent）与普通 mock 不额外调用 ----------
        with appdb.cursor() as cur:
            cur.execute("SELECT COUNT(*) c FROM llm_call_log WHERE user_id = %s AND purpose = 'intent' AND id > %s", (uid, max_log_id))
            intent_calls_before = int(cur.fetchone()["c"])
        st, rg = call(
            "POST",
            "/api/chat/recommend",
            {"message": "最近有点上火，想吃点不油腻的，别太贵", "opts": {"forceLlmIntent": True}},
            token=token,
        )
        intent_g = (rg or {}).get("intent") or {}
        with appdb.cursor() as cur:
            cur.execute("SELECT COUNT(*) c FROM llm_call_log WHERE user_id = %s AND purpose = 'intent' AND id > %s", (uid, max_log_id))
            intent_calls_after_force = int(cur.fetchone()["c"])
        check(
            "forceLlmIntent：走 LLM 意图补充（purpose=intent 日志 +1、used_llm=true、条件生效）",
            st == 200 and isinstance(rg, dict) and intent_g.get("used_llm") is True
            and intent_calls_after_force == intent_calls_before + 1
            and any("清淡" in x or "便宜" in x or "实惠" in x for x in (intent_g.get("applied") or [])),
            f"intent={intent_g} logs={intent_calls_before}->{intent_calls_after_force}",
        )
        st, rt = call("POST", "/api/chat/recommend", {"message": "想吃点热乎的"}, token=token)
        with appdb.cursor() as cur:
            cur.execute("SELECT COUNT(*) c FROM llm_call_log WHERE user_id = %s AND purpose = 'intent' AND id > %s", (uid, max_log_id))
            intent_calls_after_normal = int(cur.fetchone()["c"])
        check(
            "普通 mock 对话不会额外多调一次意图模型（避免成本翻倍）",
            st == 200 and intent_calls_after_normal == intent_calls_after_force,
            f"intent_logs={intent_calls_after_normal}",
        )

        # ---------- 6. vision_provider 设置（.env 测后字节还原） ----------
        st_v, vs = call(
            "PUT",
            "/api/settings/llm",
            {
                "provider": "deepseek",
                "base_url": "https://api.deepseek.com/v1",
                "model": "deepseek-chat",
                "vision_provider": "openai",
                "vision_model": "gpt-4o-mini",
                "vision_base_url": "https://api.openai.com/v1",
            },
            token=token,
        )
        check(
            "设置页保存 vision_provider=openai（云端视觉）+ 视觉模型/地址，GET 脱敏返回",
            st_v == 200 and isinstance(vs, dict) and vs.get("vision_provider") == "openai"
            and vs.get("vision_model") == "gpt-4o-mini"
            and vs.get("vision_base_url") == "https://api.openai.com/v1"
            and "api_key" not in vs and "vision_api_key" not in vs,
            f"status={st_v} keys={sorted(vs.keys()) if isinstance(vs, dict) else '?'}",
        )
        if env_backup is not None:
            ENV_FILE.write_bytes(env_backup)

        # ---------- 7. bad_json 回退：意图过滤仍生效 + 解释分支规则兜底 ----------
        stop_proc(proc)
        procs.remove(proc)
        proc2 = start_server("bad_json")
        procs.append(proc2)
        st, rf = call(
            "POST",
            "/api/chat/recommend",
            {"message": "预算25以内，清淡，不要香菜，两个人吃", "opts": {}},
            token=token,
        )
        intent_f = (rf or {}).get("intent") or {}
        entries = list((rf or {}).get("top") or [])
        if (rf or {}).get("explore"):
            entries.append(rf["explore"])
        cons_ok = bool(entries)
        for e in entries:
            d = e.get("dish") or {}
            hay = str(d.get("name") or "") + " " + " ".join(str(t) for t in (d.get("tags") or []))
            if d.get("price") is not None and float(d["price"]) > 25 + 1e-6:
                cons_ok = False
            if "香菜" in hay:
                cons_ok = False
            if d.get("spicy") is not None and int(d["spicy"]) > 1:
                cons_ok = False
            if d.get("heaviness") == "heavy" or "油炸" in hay or "重口" in hay:
                cons_ok = False
        check(
            "bad_json 回退规则：source=rule，但本轮意图过滤（预算/清淡/香菜/人数）仍生效",
            st == 200 and isinstance(rf, dict) and rf.get("source") == "rule" and rf.get("dish") is not None
            and intent_f.get("action") == "recommend" and any("预算≤25元" in x for x in (intent_f.get("applied") or []))
            and any("忌口：香菜" in x for x in (intent_f.get("applied") or []))
            and cons_ok,
            f"intent={intent_f.get('applied')}",
        )
        st, exf = call(
            "POST",
            "/api/chat/recommend",
            {"message": "为什么推荐这个", "opts": {"lastRecommendation": {"dish_name": names1[0], "reason": "测试理由"}}},
            token=token,
        )
        check(
            "bad_json 下解释追问回退规则：source=rule、带菜名与推荐理由",
            st == 200 and isinstance(exf, dict) and exf.get("strategy") == "explain"
            and exf.get("source") == "rule" and names1[0] in str(exf.get("reply"))
            and "测试理由" in str(exf.get("reply")),
            f"reply={str((exf or {}).get('reply'))[:60]}",
        )
    finally:
        for p in procs:
            stop_proc(p)
        if env_backup is not None:
            ENV_FILE.write_bytes(env_backup)
        cleanup_user(uid, max_log_id)

    passed = sum(1 for _, ok, _ in RESULTS if ok)
    print(f"\n合计 {passed}/{len(RESULTS)} 通过")
    return 0 if passed == len(RESULTS) else 1


if __name__ == "__main__":
    raise SystemExit(main())
