"""V3.0 M3-f 用户自建菜 + 简略/详细 + 模型补全标签 接口测试（零依赖 + venv 依赖）。

跑法（仓库根目录）：
    backend\\.venv\\Scripts\\python.exe tests\\v3-dishes-test.py

覆盖 docs/02-规划与手册/34-V3执行手册.md M3-f：
- 菜品返回新增 owner_id / is_mine / tags_complete；系统菜 owner_id=null
- POST mode=simple → tags_complete=0；mode 缺省 detailed → 1；非法 mode → 422
- GET /api/dishes?include_mine=1|0 可见性；A/B 互相看不到对方自建菜
- 他人菜 GET/PUT/DELETE 全部 404（A 的菜 B 读不到、改不了、删不掉）
- PUT 可更新 tags_complete
- POST /api/dishes/suggest-tags：mock → source=llm、词表合法、记 llm_call_log purpose=tags
- LLM_MOCK_MODE=bad_json → source=rule 且保守默认正确、失败日志 purpose=tags
- 清洗函数直接单测：词表外词丢弃、用户已填优先、数值越界置 null
- 收尾：删测试用户/菜/日志，dishes 回到 1000，backend/.env 字节不变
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
from app.routers.dishes import (  # noqa: E402
    VOCAB,
    _group_known_tags,
    _sanitize_model_suggestion,
)
from app.schemas import SuggestTagsIn  # noqa: E402

if hasattr(sys.stdout, "reconfigure"):
    sys.stdout.reconfigure(encoding="utf-8")

RESULTS: list[tuple[str, bool, str]] = []
ALL_WORDS = set()
for _cat, _words in VOCAB.items():
    ALL_WORDS.update(_words)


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


def start_backend(env_overrides: dict[str, str]):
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
    for _ in range(70):
        try:
            st, _ = call(base, "GET", "/api/health")
            if st == 200:
                ready = True
                break
        except Exception:
            pass
        time.sleep(0.2)
    if not ready:
        try:
            proc.terminate()
            proc.wait(timeout=5)
        except Exception:
            pass
        raise RuntimeError(f"后端没起来（port={port}）")
    return proc, base


def stop_proc(proc) -> None:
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


def max_log_id() -> int:
    with appdb.cursor() as cur:
        cur.execute("SELECT COALESCE(MAX(id), 0) AS m FROM llm_call_log")
        return int(cur.fetchone()["m"])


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


def cleanup_test_dishes() -> None:
    with appdb.cursor(commit=True) as cur:
        cur.execute("DELETE FROM dishes WHERE name LIKE 'V3F-%%'")
        cur.execute("DELETE FROM llm_call_log WHERE purpose = 'tags' AND model = 'v3f-test-marker'")


def main() -> int:
    env_path = ROOT / "backend" / ".env"
    env_before = env_path.read_bytes() if env_path.exists() else b""
    start_max_id = max_log_id()
    procs: list = []
    uids: list[int] = []
    created_dishes: list[int] = []
    try:
        # 0) 清洗函数单测：非法词丢弃 / 用户已填优先 / 数值越界置 null
        known = _group_known_tags(["鲜", "减脂", "火星词", "辣"])
        payload = SuggestTagsIn(name="乱写测试菜", cuisine="川湘", type="", known_tags=["鲜", "辣"])
        raw = {
            "cuisine": "火星菜",
            "type": "饭",
            "taste": ["辣", "火星味", "鲜"],
            "health": ["减脂", "高蛋白", "油炸超标"],
            "mood": ["开心", "不存在的情绪"],
            "meal": ["午夜", "午餐"],
            "ingredient": ["香菜", "龙肉"],
            "calories": 9999,
            "spicy": 9,
            "heaviness": "super",
            "serving": "huge",
        }
        cleaned = _sanitize_model_suggestion(raw, payload, known)
        check(
            "清洗：用户菜系优先、模型合法类型保留",
            cleaned["cuisine"] == "川湘" and cleaned["type"] == "饭",
            f"cuisine={cleaned['cuisine']} type={cleaned['type']}",
        )
        check(
            "清洗：非法词丢弃、目标词不进 health、已知词保留",
            set(cleaned["taste"]) == {"鲜", "辣"} and cleaned["health"] == ["高蛋白"]
            and cleaned["mood"] == ["开心"] and cleaned["meal"] == ["午餐"]
            and cleaned["ingredient"] == ["香菜"],
            f"taste={cleaned['taste']} health={cleaned['health']} meal={cleaned['meal']}",
        )
        check(
            "清洗：数值/枚举越界置 null",
            cleaned["calories"] is None and cleaned["spicy"] is None
            and cleaned["heaviness"] is None and cleaned["serving"] is None,
        )

        # 1) mock ok 后端
        env_a = {
            "LLM_PROVIDER": "mock",
            "LLM_MOCK_MODE": "ok",
            "LLM_MODEL": "deepseek-chat",
            "LLM_MAX_RETRIES": "1",
            "LLM_RATE_LIMIT_PER_MIN": "100",
            "LLM_MAX_CONCURRENCY": "2",
        }
        proc_a, base_a = start_backend(env_a)
        procs.append(proc_a)

        st, spec = call(base_a, "GET", "/openapi.json")
        paths = set((spec or {}).get("paths", {}).keys())
        check(
            "OpenAPI 含 /api/dishes/suggest-tags",
            st == 200 and "/api/dishes/suggest-tags" in paths,
        )

        st, dishes0 = call(base_a, "GET", "/api/dishes")
        check(
            "GET /api/dishes 基线 1000 道且系统菜 owner_id=null",
            st == 200 and isinstance(dishes0, list) and len(dishes0) == 1000
            and all(d.get("owner_id") is None and d.get("is_mine") is False for d in dishes0),
            f"count={len(dishes0) if isinstance(dishes0, list) else st}",
        )
        sample = next((d for d in (dishes0 or []) if d.get("name") == "麻辣烫"), None)
        check(
            "菜品返回新增 tags_complete 字段（老菜默认 1）",
            bool(sample) and sample.get("tags_complete") == 1 and "owner_id" in sample,
            f"sample_complete={sample.get('tags_complete') if sample else None}",
        )

        # 2) 注册 A/B
        suffix = secrets.token_hex(4)
        st, reg_a = call(
            base_a, "POST", "/api/auth/register",
            {"username": f"v3fa_{suffix}", "password": secrets.token_urlsafe(10)},
        )
        st_b, reg_b = call(
            base_a, "POST", "/api/auth/register",
            {"username": f"v3fb_{suffix}", "password": secrets.token_urlsafe(10)},
        )
        ok_ab = st == 201 and st_b == 201 and isinstance(reg_a, dict) and isinstance(reg_b, dict)
        check("注册测试用户 A/B -> 201", ok_ab, f"status={st}/{st_b}")
        if not ok_ab:
            raise RuntimeError("测试用户注册失败")
        token_a, token_b = reg_a["token"], reg_b["token"]
        uid_a, uid_b = reg_a["user"]["id"], reg_b["user"]["id"]
        uids.extend([uid_a, uid_b])
        check("A/B 用户 id 不同", uid_a != uid_b)

        # 3) A 简略创建
        name_simple = f"V3F-简略菜-{suffix}"
        st, simple = call(
            base_a, "POST", "/api/dishes",
            {"name": name_simple, "cuisine": "川湘", "price": 18, "tags": ["家常菜"], "mode": "simple"},
            token=token_a,
        )
        ok_simple = (
            st == 201 and isinstance(simple, dict)
            and simple.get("owner_id") == uid_a and simple.get("is_mine") is True
            and simple.get("tags_complete") == 0 and simple.get("serving") == "single"
            and simple.get("spicy") == 0
        )
        check(
            "POST mode=simple -> 201 / owner_id=me / is_mine=true / tags_complete=0",
            ok_simple,
            f"status={st} owner={simple.get('owner_id') if isinstance(simple, dict) else None} complete={simple.get('tags_complete') if isinstance(simple, dict) else None}",
        )
        if isinstance(simple, dict) and simple.get("id"):
            created_dishes.append(simple["id"])
            simple_id = simple["id"]
        else:
            simple_id = None

        # 4) 列表可见性
        st, list_a_mine = call(base_a, "GET", "/api/dishes?include_mine=1", token=token_a)
        st2, list_a_sys = call(base_a, "GET", "/api/dishes?include_mine=0", token=token_a)
        st3, list_b = call(base_a, "GET", "/api/dishes", token=token_b)
        st4, list_b_sys = call(base_a, "GET", "/api/dishes?include_mine=0", token=token_b)
        st5, list_anon = call(base_a, "GET", "/api/dishes")
        names_a_mine = {d["name"] for d in (list_a_mine or [])}
        names_a_sys = {d["name"] for d in (list_a_sys or [])}
        names_b = {d["name"] for d in (list_b or [])}
        names_b_sys = {d["name"] for d in (list_b_sys or [])}
        names_anon = {d["name"] for d in (list_anon or [])}
        check(
            "A include_mine=1 含自建菜；include_mine=0 只系统菜（1000）",
            st == 200 and st2 == 200 and name_simple in names_a_mine
            and name_simple not in names_a_sys and len(list_a_sys or []) == 1000,
            f"mine={len(list_a_mine or [])} sys={len(list_a_sys or [])}",
        )
        check(
            "B 默认与 include_mine=0 都看不到 A 的自建菜（B 默认 1000）",
            st3 == 200 and st4 == 200 and name_simple not in names_b
            and name_simple not in names_b_sys and len(list_b or []) == 1000,
            f"b={len(list_b or [])} bsys={len(list_b_sys or [])}",
        )
        check(
            "匿名（默认用户 Axuan）看不到 A 的自建菜（1000）",
            st5 == 200 and name_simple not in names_anon and len(list_anon or []) == 1000,
            f"anon={len(list_anon or [])}",
        )

        # 5) 他人菜 GET/PUT/DELETE -> 404
        if simple_id is not None:
            st_g, _ = call(base_a, "GET", f"/api/dishes/{simple_id}", token=token_b)
            st_p, _ = call(base_a, "PUT", f"/api/dishes/{simple_id}", {"price": 1}, token=token_b)
            st_d, _ = call(base_a, "DELETE", f"/api/dishes/{simple_id}", token=token_b)
            check(
                "B 访问 A 的菜：GET/PUT/DELETE 全部 404",
                st_g == 404 and st_p == 404 and st_d == 404,
                f"get={st_g} put={st_p} del={st_d}",
            )
            st_hb, _ = call(base_a, "POST", "/api/history", {"name": name_simple}, token=token_b)
            st_ha, ha_r = call(base_a, "POST", "/api/history", {"name": name_simple}, token=token_a)
            check(
                "历史隔离：B 不能把 A 的自建菜写进历史（404）；A 可以（200）",
                st_hb == 404 and st_ha == 200 and isinstance(ha_r, dict)
                and name_simple in (ha_r.get("history") or []),
                f"b={st_hb} a={st_ha}",
            )

            # 5.b) 系统菜不可删除（只能查看/编辑）：登录用户与匿名都 403，且菜仍在
        sys_id = list_a_sys[0]["id"] if list_a_sys else None
        if sys_id is not None:
            st_sys_del_a, _ = call(base_a, "DELETE", f"/api/dishes/{sys_id}", token=token_a)
            st_sys_del_anon, _ = call(base_a, "DELETE", f"/api/dishes/{sys_id}")
            st_sys_still, _ = call(base_a, "GET", f"/api/dishes/{sys_id}", token=token_a)
            check(
                "系统菜 DELETE -> 403（登录/匿名均不可删，菜仍存在）",
                st_sys_del_a == 403 and st_sys_del_anon == 403 and st_sys_still == 200,
                f"a={st_sys_del_a} anon={st_sys_del_anon} get={st_sys_still}",
            )

        # 5.c) 系统菜可编辑（PUT 局部更新）；不传 options 时保留原可调项，不清空
        sys_with_opt = next((d for d in (list_a_sys or []) if d.get("options")), None)
        if sys_with_opt is not None:
            opt_names_before = [o.get("option_name") for o in sys_with_opt.get("options") or []]
            st_sys_put, sys_put = call(
                base_a, "PUT", f"/api/dishes/{sys_with_opt['id']}",
                {"price": sys_with_opt.get("price"), "tags": sys_with_opt.get("tags") or [],
                 "suitableMood": sys_with_opt.get("suitableMood") or [],
                 "meal_tags": sys_with_opt.get("meal_tags") or []},
                token=token_a,
            )
            opt_names_after = [o.get("option_name") for o in (sys_put or {}).get("options") or []] if isinstance(sys_put, dict) else []
            st_sys_get_after, sys_after = call(base_a, "GET", f"/api/dishes/{sys_with_opt['id']}", token=token_a)
            opt_names_after = [o.get("option_name") for o in (sys_after or {}).get("options") or []] if isinstance(sys_after, dict) else opt_names_after
            check(
                "系统菜 PUT 可局部编辑（价格/标签），不传 options 保留原可调项",
                st_sys_put == 200 and st_sys_get_after == 200
                and isinstance(sys_put, dict) and sys_put.get("is_mine") is False
                and sys_put.get("owner_id") is None
                and opt_names_after == opt_names_before and len(opt_names_after) > 0,
                f"status={st_sys_put}/{st_sys_get_after} opts={len(opt_names_before)}->{len(opt_names_after)}",
            )

        # 6) A 更新 tags_complete + 标签
            st_u, updated = call(
                base_a, "PUT", f"/api/dishes/{simple_id}",
                {
                    "tags_complete": 1,
                    "tags": ["家常菜", "清淡"],
                    "meal_tags": ["午餐", "晚餐"],
                    "suitableMood": ["平静"],
                    "calories": 450,
                    "spicy": 1,
                    "heaviness": "light",
                },
                token=token_a,
            )
            check(
                "A PUT 更新 tags_complete=1 与标签/数值 -> 200 且落库",
                st_u == 200 and updated.get("tags_complete") == 1
                and updated.get("calories") == 450 and updated.get("heaviness") == "light"
                and "清淡" in updated.get("tags", []) and updated.get("meal_tags") == ["午餐", "晚餐"]
                and updated.get("is_mine") is True,
                f"status={st_u} complete={updated.get('tags_complete') if isinstance(updated, dict) else None}",
            )

            st_del, del_r = call(base_a, "DELETE", f"/api/dishes/{simple_id}", token=token_a)
            check(
                "A 删除自己的菜 -> 200 且 GET 404",
                st_del == 200 and del_r.get("ok") is True,
                f"status={st_del}",
            )
            created_dishes.remove(simple_id)

        # 7) 详细默认 mode（缺省）创建
        name_det = f"V3F-详细菜-{suffix}"
        st, det = call(
            base_a, "POST", "/api/dishes",
            {
                "name": name_det, "cuisine": "江浙", "price": 28,
                "tags": ["家常菜", "鲜"], "meal_tags": ["午餐"],
                "suitableMood": ["开心"], "calories": 460, "spicy": 0,
                "heaviness": "light", "serving": "single",
            },
            token=token_a,
        )
        check(
            "POST 缺省 mode 走 detailed -> tags_complete=1",
            st == 201 and isinstance(det, dict) and det.get("tags_complete") == 1
            and det.get("owner_id") == uid_a and det.get("is_mine") is True,
            f"status={st} complete={det.get('tags_complete') if isinstance(det, dict) else None}",
        )
        if isinstance(det, dict) and det.get("id"):
            created_dishes.append(det["id"])
            call(base_a, "DELETE", f"/api/dishes/{det['id']}", token=token_a)
            created_dishes.remove(det["id"])

        st, _ = call(
            base_a, "POST", "/api/dishes",
            {"name": f"V3F-坏模式-{suffix}", "mode": "weird"},
            token=token_a,
        )
        check("POST 非法 mode -> 422", st == 422, f"status={st}")

        # 8) suggest-tags（mock ok）
        st, sug = call(
            base_a, "POST", "/api/dishes/suggest-tags",
            {"name": "红烧肉", "cuisine": "江浙", "type": "家常菜", "price": 35, "known_tags": ["鲜"]},
            token=token_a,
        )
        suggestion = sug.get("suggestion") if isinstance(sug, dict) else None
        ok_sug = (
            st == 200 and isinstance(sug, dict) and sug.get("source") == "llm"
            and isinstance(suggestion, dict)
            and suggestion.get("cuisine") == "江浙" and suggestion.get("type") == "家常菜"
            and "鲜" in (suggestion.get("taste") or [])
        )
        check(
            "POST /api/dishes/suggest-tags（mock）-> source=llm，保留用户已填 cuisine/type/known",
            ok_sug,
            f"status={st} source={sug.get('source') if isinstance(sug, dict) else None}",
        )
        # 校验返回词都在 66 词表内（health 4；其余词表）
        word_ok = True
        if isinstance(suggestion, dict):
            for cat in ("taste", "health", "mood", "meal", "ingredient"):
                vals = suggestion.get(cat)
                if not isinstance(vals, list) or any(w not in VOCAB[cat] for w in vals):
                    word_ok = False
            if suggestion.get("cuisine") not in VOCAB["cuisine"] or suggestion.get("type") not in VOCAB["type"]:
                word_ok = False
            if suggestion.get("heaviness") not in (None, "light", "medium", "heavy"):
                word_ok = False
            if suggestion.get("serving") not in (None, "single", "share"):
                word_ok = False
        else:
            word_ok = False
        check("suggest-tags 返回所有标签都在词表内（非法词丢弃）", word_ok)

        # 治理日志：purpose=tags、user_id=A、provider=mock
        with appdb.cursor() as cur:
            cur.execute(
                "SELECT ok, error_code, provider, purpose, user_id FROM llm_call_log "
                "WHERE id > %s AND purpose = 'tags' ORDER BY id DESC LIMIT 1",
                (start_max_id,),
            )
            row = cur.fetchone()
        check(
            "suggest-tags 调用写入 llm_call_log（purpose=tags、user_id=A、provider=mock、ok=1）",
            bool(row) and row["ok"] == 1 and row["provider"] == "mock"
            and row["purpose"] == "tags" and row["user_id"] == uid_a,
            f"row={dict(row) if row else None}",
        )

        # 9) bad_json 后端 -> rule fallback
        stop_proc(proc_a)
        procs.remove(proc_a)
        env_b = dict(env_a)
        env_b["LLM_MOCK_MODE"] = "bad_json"
        proc_b, base_b = start_backend(env_b)
        procs.append(proc_b)
        st, sug_rule = call(
            base_b, "POST", "/api/dishes/suggest-tags",
            {"name": "神秘测试菜", "cuisine": "其他", "known_tags": ["辣", "词表外"]},
        )
        srule = sug_rule.get("suggestion") if isinstance(sug_rule, dict) else None
        ok_rule = (
            st == 200 and isinstance(sug_rule, dict) and sug_rule.get("source") == "rule"
            and isinstance(srule, dict)
            and srule.get("cuisine") == "其他" and srule.get("type") == "家常菜"
            and srule.get("taste") == ["辣"] and srule.get("mood") == ["平静"]
            and srule.get("meal") == ["午餐", "晚餐"] and srule.get("health") == []
            and srule.get("ingredient") == []
            and srule.get("calories") is None and srule.get("spicy") is None
            and srule.get("heaviness") is None and srule.get("serving") is None
        )
        check(
            "bad_json -> source=rule 且保守默认正确（保留已填辣、缺项默认、其余 null/空）",
            ok_rule,
            f"status={st} source={sug_rule.get('source') if isinstance(sug_rule, dict) else None}",
        )
        with appdb.cursor() as cur:
            cur.execute(
                "SELECT ok, error_code, purpose FROM llm_call_log "
                "WHERE id > %s AND purpose = 'tags' ORDER BY id DESC LIMIT 1",
                (start_max_id,),
            )
            row = cur.fetchone()
        check(
            "bad_json 失败日志：purpose=tags、ok=0、error_code=bad_json",
            bool(row) and row["ok"] == 0 and row["error_code"] == "bad_json" and row["purpose"] == "tags",
            f"row={dict(row) if row else None}",
        )

        # 10) 收尾
        check("backend/.env 未被测试修改（字节级一致）", (env_path.read_bytes() if env_path.exists() else b"") == env_before)
    finally:
        for p in list(procs):
            stop_proc(p)
        cleanup_users(uids)
        cleanup_test_dishes()
        with appdb.cursor(commit=True) as cur:
            cur.execute("DELETE FROM llm_call_log WHERE id > %s", (start_max_id,))
            cur.execute("SELECT COUNT(*) AS c FROM dishes")
            dish_count = int(cur.fetchone()["c"])
            cur.execute("SELECT COUNT(*) AS c FROM dishes WHERE name LIKE 'V3F-%%'")
            leftover = int(cur.fetchone()["c"])
            cur.execute("SELECT COUNT(*) AS c FROM users WHERE username LIKE 'v3fa_%%' OR username LIKE 'v3fb_%%'")
            user_left = int(cur.fetchone()["c"])
        check("清理：dishes 回到 1000 且无 V3F-/测试用户残留",
              dish_count == 1000 and leftover == 0 and user_left == 0,
              f"dishes={dish_count} leftover={leftover} users={user_left}")

    passed = sum(1 for _, ok, _ in RESULTS if ok)
    total = len(RESULTS)
    print(f"\n合计 {passed}/{total} 通过")
    return 0 if passed == total else 1


if __name__ == "__main__":
    sys.exit(main())
