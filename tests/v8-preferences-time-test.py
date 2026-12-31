"""V4.5 验收：软偏好降权 + 本机时间自动时段 + 临时口味/汤类关键词。

跑法（仓库根目录）：
    backend\\.venv\\Scripts\\python.exe tests\\v8-preferences-time-test.py

覆盖：
1) 口味/本餐时段权重降为 5，减脂等主条件仍高于软偏好；硬忌口仍过滤
2) 本机时间 → 早餐/午餐/下午茶/晚餐/夜宵 边界
3) 临时关键词：甜/酸甜/鲜/汤；不误判「甜不甜」「汤面」；临时口味覆盖长期口味且不写回画像
4) 无结果逐级放宽；有结果严格筛选
5) /api/chat/recommend：clock 返回、auto_applied、显式时段/手选时段优先级、甜/汤候选约束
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
from app import db as appdb, intent, rules  # noqa: E402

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
        with urllib.request.urlopen(req, timeout=35) as r:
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


def unit_checks() -> None:
    check(
        "软偏好权重：口味/时段均为 5 分（不是 15；忌口仍是硬过滤）",
        rules.TASTE_BONUS == 5 and rules.MEAL_PERIOD_BONUS == 5,
        f"taste={rules.TASTE_BONUS} meal={rules.MEAL_PERIOD_BONUS}",
    )

    prof = {
        "cuisine": "不限", "taste": ["辣"], "goals": ["减脂"], "mood": "",
        "budget": None, "meal_period": "午餐", "avoidHard": [], "avoidSoft": [],
    }
    # 减脂 25 ＞ 口味 5 + 时段 5；长期爱吃辣也不能盖过减脂目标
    goal_dish = {
        "name": "白灼青菜", "calories": 220, "spicy": 0, "heaviness": "light",
        "tags": ["清淡", "蔬菜"], "meal_tags": ["午餐"], "tags_complete": 1,
    }
    spicy_dish = {
        "name": "辣子鸡", "calories": 620, "spicy": 4, "heaviness": "heavy",
        "tags": ["辣", "重口"], "meal_tags": ["午餐"], "tags_complete": 1,
    }
    avoid = rules.merge_avoid(prof)
    r_goal = rules.score_dish(goal_dish, prof, avoid)
    r_spicy = rules.score_dish(spicy_dish, prof, avoid)
    check(
        "减脂目标高于软偏好：减脂菜 30 > 只有辣/时段的辣子鸡 10",
        r_goal["score"] == 30 and r_spicy["score"] == 10
        and rules.profile_max_score(prof) == 35,
        f"goal={r_goal['score']} spicy={r_spicy['score']} max={rules.profile_max_score(prof)}",
    )

    hard_prof = {**prof, "avoidHard": ["辣子鸡"]}
    hard_res = rules.score_dish(spicy_dish, hard_prof, rules.merge_avoid(hard_prof))
    check("硬忌口仍一票否决（哪怕口味命中也不进池）", hard_res["rejected"] is True, str(hard_res))

    b = {
        (4, 59): "夜宵", (5, 0): "早餐", (9, 59): "早餐", (10, 0): "午餐",
        (14, 29): "午餐", (14, 30): "下午茶", (16, 59): "下午茶",
        (17, 0): "晚餐", (20, 59): "晚餐", (21, 0): "夜宵",
    }
    bad_b = [f"{h:02d}:{m:02d}->{intent.meal_period_for_clock(h, m)}" for (h, m), want in b.items()
             if intent.meal_period_for_clock(h, m) != want]
    check("本机时间时段边界（10 个边界点）", not bad_b, f"bad={bad_b}")

    c = intent.parse_local_clock({"localClock": "17:32"})
    c_bad = intent.parse_local_clock({"localClock": "25:99"})
    check(
        "本机时间解析：合法 HH:MM 用 browser；非法回退 server",
        c == {"time": "17:32", "meal_period": "晚餐", "source": "browser"}
        and c_bad["source"] == "server" and len(c_bad["time"]) == 5,
        f"ok={c} bad={c_bad}",
    )

    cases = [
        ("今天想吃点甜的", {"taste": ["甜"]}, {}),
        ("想吃酸甜的", {"taste": ["酸甜"]}, {}),
        ("想喝点汤", {"type": "汤"}, {}),
        ("喝汤", {"type": "汤"}, {}),
        ("想喝点鲜味的", {"taste": ["鲜"]}, {}),
        ("今天想吃点清淡的，甜的，汤的", {"taste": ["清淡", "甜"], "type": "汤", "max_spicy": 1, "exclude_heavy": True}, {}),
        ("这个甜不甜", {"action": "explain"}, {"taste": []}),
        ("想吃汤面", {"action": "recommend"}, {"type": None}),
        ("想吃海鲜", {"action": "recommend"}, {"taste": []}),
    ]
    bad_cases = []
    for msg, want, absent in cases:
        p = intent.parse_intent(msg)
        ok = all(p.get(k) == v for k, v in want.items())
        ok = ok and all(p.get(k) == v for k, v in absent.items())
        if not ok:
            bad_cases.append(f"{msg}: {p}")
    check("临时关键词：甜/酸甜/鲜/汤；不误判甜不甜、汤面、海鲜", not bad_cases, f"bad={bad_cases}")

    # 临时口味覆盖长期口味，不改原画像
    base_prof = {
        "cuisine": "不限", "taste": ["辣"], "goals": [], "mood": "", "budget": None,
        "meal_period": None, "avoidHard": [], "avoidSoft": [], "diningCompanions": [],
    }
    parsed_light = intent.parse_intent("今天想吃点清淡的")
    eff = intent.apply_to_profile(base_prof, parsed_light)
    check(
        "临时清淡覆盖长期辣口味，且不写回原画像",
        eff.get("taste") == ["清淡"] and base_prof.get("taste") == ["辣"],
        f"eff={eff.get('taste')} base={base_prof.get('taste')}",
    )

    dishes = [
        {"id": 1, "name": "甜豆浆", "cuisine": "其他", "price": 8, "calories": 150, "spicy": 0,
         "heaviness": "light", "tags": ["甜", "饮品", "清淡"], "meal_tags": ["早餐"], "suitableMood": [], "tags_complete": 1},
        {"id": 2, "name": "辣子鸡", "cuisine": "川湘", "price": 38, "calories": 620, "spicy": 4,
         "heaviness": "heavy", "tags": ["辣", "重口", "油炸"], "meal_tags": ["午餐"], "suitableMood": [], "tags_complete": 1},
        {"id": 3, "name": "紫菜蛋花汤", "cuisine": "其他", "price": 10, "calories": 90, "spicy": 0,
         "heaviness": "light", "tags": ["汤", "清淡"], "meal_tags": ["午餐", "晚餐"], "suitableMood": [], "tags_complete": 1},
        {"id": 4, "name": "番茄蛋汤", "cuisine": "其他", "price": 12, "calories": 120, "spicy": 0,
         "heaviness": "light", "tags": ["汤", "酸甜"], "meal_tags": ["午餐", "晚餐"], "suitableMood": [], "tags_complete": 1},
    ]
    pool_sweet, _, rel_sweet = intent.build_pool(dishes, base_prof, intent.parse_intent("今天想吃点甜的"))
    pool_sour, _, rel_sour = intent.build_pool(dishes, base_prof, intent.parse_intent("想吃酸甜的"))
    pool_soup, _, rel_soup = intent.build_pool(dishes, base_prof, intent.parse_intent("想喝点汤"))
    check(
        "临时筛选：甜→甜豆浆；酸甜→番茄蛋汤；汤→两道汤；不放宽",
        [d["name"] for d in pool_sweet] == ["甜豆浆"]
        and [d["name"] for d in pool_sour] == ["番茄蛋汤"]
        and sorted(d["name"] for d in pool_soup) == sorted(["紫菜蛋花汤", "番茄蛋汤"])
        and not rel_sweet and not rel_sour and not rel_soup,
        f"sweet={[d['name'] for d in pool_sweet]} sour={[d['name'] for d in pool_sour]} soup={[d['name'] for d in pool_soup]} relaxed={rel_sweet + rel_sour + rel_soup}",
    )

    only_spicy = [dishes[1]]
    pool_rel, _, rel_notes = intent.build_pool(only_spicy, base_prof, intent.parse_intent("想喝点汤"))
    check(
        "汤类无结果时逐级放宽，不空推荐，并记录放宽原因",
        [d["name"] for d in pool_rel] == ["辣子鸡"] and any("汤类限制" in x for x in rel_notes),
        f"pool={[d['name'] for d in pool_rel]} relaxed={rel_notes}",
    )


def api_checks() -> int:
    env_file = ROOT / "backend" / ".env"
    env_backup = env_file.read_bytes() if env_file.exists() else None
    proc = None
    uid = None
    max_log_id = 0
    try:
        with appdb.cursor() as cur:
            cur.execute("SELECT COALESCE(MAX(id), 0) m FROM llm_call_log")
            max_log_id = int(cur.fetchone()["m"])
        port = free_port()
        base = f"http://127.0.0.1:{port}"
        env = os.environ.copy()
        env.update({
            "LLM_PROVIDER": "mock",
            "LLM_MOCK_MODE": "ok",
            "LLM_RATE_LIMIT_PER_MIN": "1000",
            "LLM_MAX_CONCURRENCY": "4",
            "LLM_MAX_RETRIES": "0",
            "PYTHONUTF8": "1",
        })
        proc = subprocess.Popen(
            [sys.executable, "-m", "uvicorn", "main:app", "--host", "127.0.0.1", "--port", str(port)],
            cwd=str(ROOT / "backend"), env=env,
            stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
        )
        ready = False
        for _ in range(80):
            try:
                st, body = call(base, "GET", "/api/health")
                if st == 200 and isinstance(body, dict) and body.get("status") == "ok":
                    ready = True
                    break
            except Exception:
                pass
            time.sleep(0.2)
        if not ready:
            check("V4.5 验收后端启动（mock 模式）", False)
            return 1

        uname = "v8_" + secrets.token_hex(4)
        upw = secrets.token_urlsafe(9)
        st, reg = call(base, "POST", "/api/auth/register", {"username": uname, "password": upw})
        token = reg.get("token") if isinstance(reg, dict) else None
        uid = int(reg["user"]["id"]) if token else None
        check("注册 V4.5 临时用户", st == 201 and bool(token), f"status={st} user={uname}")
        if not token:
            return 1

        patch = {
            "hometown": "", "cuisine": "不限", "taste": [], "goals": [], "avoidHard": [], "avoidSoft": [],
            "budget": None, "mood": "", "headcount": 1, "diningCompanions": [], "portionSize": "中",
            "age": None, "gender": None, "meal_period": None,
        }
        st_u, _ = call(base, "PUT", "/api/profile", patch, token=token)
        check("初始化临时用户画像（meal_period=None）", st_u == 200, f"status={st_u}")

        # 1) 自动本机时间时段（14:32 → 下午茶）
        st, r = call(base, "POST", "/api/chat/recommend", {"message": "推荐点好吃的", "opts": {"localClock": "14:32"}}, token=token)
        clk = (r or {}).get("clock") if isinstance(r, dict) else None
        ic = ((r or {}).get("intent") or {}).get("constraints") if isinstance(r, dict) else {}
        check(
            "chat 自动时段：14:32 → 下午茶，auto_applied=true，不写进临时条件",
            st == 200 and isinstance(r, dict) and r.get("dish") is not None
            and clk == {"time": "14:32", "meal_period": "下午茶", "source": "browser", "auto_applied": True}
            and "meal_period" not in (ic or {}),
            f"status={st} clock={clk} constraints={ic}",
        )
        st_p, prof_after = call(base, "GET", "/api/profile", token=token)
        check(
            "自动时段不写回长期画像",
            st_p == 200 and isinstance(prof_after, dict) and prof_after.get("meal_period") is None,
            f"meal_period={prof_after.get('meal_period') if isinstance(prof_after, dict) else '?'}",
        )

        # 2) 本轮明确说早餐，优先于本机时间 17:30
        st, r2 = call(base, "POST", "/api/chat/recommend", {"message": "明天早餐吃什么", "opts": {"localClock": "17:30"}}, token=token)
        clk2 = (r2 or {}).get("clock") if isinstance(r2, dict) else None
        ic2 = ((r2 or {}).get("intent") or {}).get("constraints") if isinstance(r2, dict) else {}
        check(
            "本轮明说早餐覆盖本机时间 17:30，clock 仍返回 17:30/晚餐且 auto_applied=false",
            st == 200 and clk2 == {"time": "17:30", "meal_period": "晚餐", "source": "browser", "auto_applied": False}
            and (ic2 or {}).get("meal_period") == "早餐",
            f"status={st} clock={clk2} constraints={ic2}",
        )

        # 3) 长期画像手选晚餐，优先于本机时间 08:00
        st_m, _ = call(base, "PUT", "/api/profile", {**patch, "meal_period": "晚餐"}, token=token)
        st, r3 = call(base, "POST", "/api/chat/recommend", {"message": "推荐点好吃的", "opts": {"localClock": "08:00"}}, token=token)
        clk3 = (r3 or {}).get("clock") if isinstance(r3, dict) else None
        ic3 = ((r3 or {}).get("intent") or {}).get("constraints") if isinstance(r3, dict) else {}
        check(
            "画像手选本餐时段优先于本机时间 08:00（auto_applied=false，不写入临时条件）",
            st_m == 200 and st == 200 and clk3 == {"time": "08:00", "meal_period": "早餐", "source": "browser", "auto_applied": False}
            and "meal_period" not in (ic3 or {}),
            f"status={st} clock={clk3} constraints={ic3}",
        )
        call(base, "PUT", "/api/profile", patch, token=token)

        # 4) 临时口味：甜 → 返回的菜都带「甜」标签（2000 道库里有 224 道，足够严格筛选）
        st, r4 = call(base, "POST", "/api/chat/recommend", {"message": "今天想吃点甜的", "opts": {"localClock": "14:32"}}, token=token)
        ic4 = ((r4 or {}).get("intent") or {}).get("constraints") if isinstance(r4, dict) else {}
        entries4 = list((r4 or {}).get("top") or [])
        if (r4 or {}).get("explore"):
            entries4.append(r4["explore"])
        sweet_ok = bool(entries4) and all("甜" in (e.get("dish") or {}).get("tags", []) for e in entries4)
        check(
            "临时想吃甜：constraints.taste=['甜']，3+1 全部带「甜」标签",
            st == 200 and (ic4 or {}).get("taste") == ["甜"] and sweet_ok,
            f"status={st} taste={(ic4 or {}).get('taste')} names={[e['dish']['name'] for e in entries4]}",
        )

        # 5) 临时汤类：type=汤 → 返回的菜都带「汤」标签（库里有 93 道）
        st, r5 = call(base, "POST", "/api/chat/recommend", {"message": "想喝点汤", "opts": {"localClock": "14:32"}}, token=token)
        ic5 = ((r5 or {}).get("intent") or {}).get("constraints") if isinstance(r5, dict) else {}
        entries5 = list((r5 or {}).get("top") or [])
        if (r5 or {}).get("explore"):
            entries5.append(r5["explore"])
        soup_ok = bool(entries5) and all("汤" in (e.get("dish") or {}).get("tags", []) for e in entries5)
        check(
            "临时想喝汤：constraints.type='汤'，3+1 全部带「汤」标签",
            st == 200 and (ic5 or {}).get("type") == "汤" and soup_ok,
            f"status={st} type={(ic5 or {}).get('type')} names={[e['dish']['name'] for e in entries5]}",
        )
        return 0 if all(x[1] for x in RESULTS) else 1
    finally:
        if proc is not None:
            proc.terminate()
            try:
                proc.wait(timeout=5)
            except Exception:
                proc.kill()
        if uid:
            try:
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
            except Exception as e:
                print("清理临时用户失败：", e)
        if env_backup is not None and env_file.exists():
            env_file.write_bytes(env_backup)


def main() -> int:
    unit_checks()
    api_checks()
    failed = [r for r in RESULTS if not r[1]]
    print(f"\n{len(RESULTS) - len(failed)}/{len(RESULTS)} 通过")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
