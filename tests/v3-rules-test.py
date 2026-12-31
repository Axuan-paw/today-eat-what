"""V3 规则引擎验收单测（纯函数，零服务依赖）。

跑法（仓库根目录）：
    backend\\.venv\\Scripts\\python.exe tests\\v3-rules-test.py

覆盖：
- 减脂排除油炸/重口/heavy，且理由带具体 kcal（薯条/羊肉串/麻辣豆干不再「适合减脂」）
- 增肌补上 heaviness != heavy（重油高蛋白不再吃满增肌分）
- 分级：按当前画像理论满分的 85%/75%/60% 分优秀/标准/合格（不再用固定 40 分）
- dish/reason/debug 与 top[0] 对齐；explore 文案/策略保持
- 防重复：opts.recentShown 优先避开最近展示过的菜；菜少重复兜底与 pool_size
- 前后端一致性由 tests\\v2d-parity.py 校验（12000 组 + 理论满分）
退出码 0 = 全过，1 = 有失败。
"""

from __future__ import annotations

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "backend"))

from app import rules  # noqa: E402

if hasattr(sys.stdout, "reconfigure"):
    sys.stdout.reconfigure(encoding="utf-8")

RESULTS: list[tuple[str, bool, str]] = []


def check(name: str, cond: bool, note: str = "") -> None:
    RESULTS.append((name, bool(cond), note))
    print(("PASS" if cond else "FAIL") + " | " + name + ((" | " + note) if note else ""))


def profile(goal: str) -> dict:
    return {
        "cuisine": "不限", "mood": "", "taste": [], "goals": [goal],
        "budget": None, "meal_period": None, "diningCompanions": [],
        "avoidHard": [], "avoidSoft": [],
    }


def score(dish: dict, goal: str) -> dict:
    prof = profile(goal)
    return rules.score_dish(dish, prof, rules.merge_avoid(prof))


def has_reduce_hit(res: dict) -> bool:
    return any("适合减脂" in h for h in res["hits"])


def has_muscle_hit(res: dict) -> bool:
    return any("适合增肌" in h for h in res["hits"])


def main() -> int:
    # 1) 烤红薯：200kcal、非油炸/非重口/light → 应加分且理由带 200kcal
    r = score({
        "name": "烤红薯", "calories": 200, "heaviness": "light", "spicy": 0,
        "tags": ["其他", "清淡", "低脂", "蔬菜", "小食", "早餐", "下午茶", "夜宵"],
        "suitableMood": [], "price": 8,
    }, "减脂")
    check(
        "减脂：烤红薯 200kcal 非油炸/非重口 → 加分且理由带具体热量",
        has_reduce_hit(r) and "热量约200kcal且非油炸，适合减脂" in r["hits"] and r["score"] == 25,
        f"score={r['score']} hits={r['hits']}",
    )

    # 2) 薯条：320kcal 但油炸+重口+medium → 不应给减脂分
    r = score({
        "name": "薯条", "calories": 320, "heaviness": "medium", "spicy": 0,
        "tags": ["西式", "重口", "开心", "下午茶", "夜宵", "油炸", "小食"],
        "suitableMood": [], "price": 12,
    }, "减脂")
    check(
        "减脂：薯条（油炸+重口）→ 不给减脂分、不出现「适合减脂」",
        not has_reduce_hit(r) and r["score"] == 0,
        f"score={r['score']} hits={r['hits']}",
    )

    # 3) 麻辣豆干：160kcal 但带重口+川味+辣 → 不因减脂加分
    r = score({
        "name": "麻辣豆干", "calories": 160, "heaviness": "light", "spicy": 2,
        "tags": ["川湘", "川味", "重口", "辣", "下午茶", "夜宵", "低脂", "小食"],
        "suitableMood": [], "price": 8,
    }, "减脂")
    check(
        "减脂：麻辣豆干（重口）→ 不给减脂分",
        not has_reduce_hit(r) and r["score"] == 0,
        f"score={r['score']} hits={r['hits']}",
    )

    # 4) 羊肉串：260kcal 重口+辣 → 不给减脂分
    r = score({
        "name": "羊肉串", "calories": 260, "heaviness": "medium", "spicy": 2,
        "tags": ["西北", "重口", "辣", "下午茶", "夜宵", "高蛋白", "烧烤"],
        "suitableMood": [], "price": 6,
    }, "减脂")
    check(
        "减脂：羊肉串（重口）→ 不给减脂分",
        not has_reduce_hit(r) and r["score"] == 0,
        f"score={r['score']} hits={r['hits']}",
    )

    # 5) heavy 低热非油炸非重口也不给减脂分（重油川菜等）
    r = score({
        "name": "重油测试菜", "calories": 350, "heaviness": "heavy", "spicy": 0,
        "tags": ["川湘", "辣", "小食"], "suitableMood": [], "price": 20,
    }, "减脂")
    check(
        "减脂：heaviness=heavy → 不给减脂分",
        not has_reduce_hit(r) and r["score"] == 0,
        f"score={r['score']} hits={r['hits']}",
    )

    # 6) 增肌：非油炸高蛋白高热量、非 heavy → +20
    r = score({
        "name": "香煎鸡胸", "calories": 650, "heaviness": "medium", "spicy": 0,
        "tags": ["西式", "高蛋白", "家常菜"], "suitableMood": [], "price": 25,
    }, "增肌")
    check(
        "增肌：高蛋白 650kcal 非油炸非重油 → +20",
        has_muscle_hit(r) and r["score"] == 20,
        f"score={r['score']} hits={r['hits']}",
    )

    # 7) 增肌：heavy 高蛋白高热量（重油川菜/红烧类）→ 不给增肌分
    r = score({
        "name": "重油高蛋白测试菜", "calories": 680, "heaviness": "heavy", "spicy": 0,
        "tags": ["川湘", "高蛋白", "家常菜"], "suitableMood": [], "price": 30,
    }, "增肌")
    check(
        "增肌：heaviness=heavy → 不给增肌分（补上 docs/04-数据与内容/32-菜品标签补全规则库（给模型的提示词）.md 口径）",
        not has_muscle_hit(r) and r["score"] == 0,
        f"score={r['score']} hits={r['hits']}",
    )

    # 8) 增肌：油炸高蛋白 → 不给增肌分（旧回归）
    r = score({
        "name": "炸鸡", "calories": 800, "heaviness": "medium", "spicy": 0,
        "tags": ["西式", "高蛋白", "油炸"], "suitableMood": [], "price": 24,
    }, "增肌")
    check(
        "增肌：油炸高蛋白 → 不给增肌分",
        not has_muscle_hit(r) and r["score"] == 0,
        f"score={r['score']} hits={r['hits']}",
    )

    # ===== V3 分级推荐（2026-12-31）：按当前画像理论满分的 85%/75%/60% 分档 =====
    # 9) 理论满分口径
    base_prof = {"cuisine": "不限", "taste": [], "goals": ["均衡"], "mood": "平静", "budget": None, "meal_period": None}
    prof100 = {
        "cuisine": "西式", "goals": ["增肌"], "mood": "开心", "taste": ["清淡"],
        "budget": 30, "meal_period": "午餐", "avoidHard": [], "avoidSoft": [],
        "diningCompanions": [],
    }
    prof105 = {
        "cuisine": "川湘", "goals": ["减脂"], "mood": "低落", "taste": ["重口", "辣"],
        "budget": 25, "meal_period": "午餐", "avoidHard": [], "avoidSoft": [],
        "diningCompanions": [],
    }
    check(
        "理论满分：均衡10+平静15=25；增肌20+西式20+开心15+清淡5+预算15+午餐5=80；减脂版=85",
        rules.profile_max_score(base_prof) == 25
        and rules.profile_max_score(prof100) == 80
        and rules.profile_max_score(prof105) == 85,
        f"base={rules.profile_max_score(base_prof)} prof100={rules.profile_max_score(prof100)} prof105={rules.profile_max_score(prof105)}",
    )

    # 9.1) mood=其他 没有菜品能命中，等价未选，不计入理论满分，避免把整池打到 fallback
    prof_other = {**base_prof, "mood": "其他"}
    prof_blank = {**base_prof, "mood": ""}
    q_other = rules.qualified_scored([
        {"dish": {"name": "均衡菜", "tags_complete": 1, "tags": [], "meal_tags": [], "suitableMood": []}, "score": 10, "rejected": False},
    ], prof_other)
    check(
        "心情「其他」不计理论满分：与未选同分，10/10 进优秀档而非 fallback",
        rules.profile_max_score(prof_other) == 10
        and rules.profile_max_score(prof_other) == rules.profile_max_score(prof_blank)
        and len(q_other) == 1 and q_other[0]["tier"] == "excellent",
        f"other={rules.profile_max_score(prof_other)} blank={rules.profile_max_score(prof_blank)} q={[(x['dish']['name'], x['tier']) for x in q_other]}",
    )

    # 10) 百分比分档边界（以满分 100 计）
    grades = [rules.grade_of_score(x, 100) for x in (85, 84, 75, 74, 60, 59)]
    check(
        "分档边界：85/84 → 优秀/标准，75/74 → 标准/合格，60/59 → 合格/未达标",
        grades == ["excellent", "standard", "standard", "pass", "pass", None],
        f"grades={grades}",
    )

    # 11) qualified_scored 标记档位；47 分与硬忌口不进池（prof100 理论满分 80：优秀≥68/标准≥60/合格≥48）
    qs = rules.qualified_scored([
        {"dish": {"name": "E100"}, "score": 80, "rejected": False},
        {"dish": {"name": "E75"}, "score": 75, "rejected": False},
        {"dish": {"name": "S64"}, "score": 64, "rejected": False},
        {"dish": {"name": "P56"}, "score": 56, "rejected": False},
        {"dish": {"name": "P48"}, "score": 48, "rejected": False},
        {"dish": {"name": "X47"}, "score": 47, "rejected": False},
        {"dish": {"name": "REJ"}, "score": float("-inf"), "rejected": True},
    ], prof100)
    tier_map = {x["dish"]["name"]: x["tier"] for x in qs}
    check(
        "分级池：80/75 优秀、64 标准、56/48 合格；47 与 hard 不入池",
        tier_map == {"E100": "excellent", "E75": "excellent", "S64": "standard", "P56": "pass", "P48": "pass"},
        f"tiers={tier_map}",
    )

    # 12) 没有菜达到 60% → 退回最高分档；全 0 → 退回全部非违规
    q_fb = rules.qualified_scored([
        {"dish": {"name": "A"}, "score": 40, "rejected": False},
        {"dish": {"name": "B"}, "score": 30, "rejected": False},
        {"dish": {"name": "C"}, "score": 20, "rejected": False},
    ], prof100)
    q_zero = rules.qualified_scored([
        {"dish": {"name": "A"}, "score": 0, "rejected": False},
        {"dish": {"name": "B"}, "score": 0, "rejected": False},
    ], base_prof)
    check(
        "无合格菜兜底：退回最高分档；全 0 退回全部非违规",
        [x["dish"]["name"] for x in q_fb] == ["A"]
        and all(x["tier"] == "fallback" for x in q_fb)
        and [x["dish"]["name"] for x in q_zero] == ["A", "B"],
        f"fb={[(x['dish']['name'], x['tier']) for x in q_fb]} zero={[x['dish']['name'] for x in q_zero]}",
    )

    # 13) recommend 分级优先 + dish/top[0] 对齐
    def grade_dish(name: str, **kw) -> dict:
        base = {
            "name": name, "price": 10, "calories": 700, "spicy": 0,
            "heaviness": "light", "serving": "single", "cuisine": "西式",
            "suitableMood": ["开心"], "meal_tags": ["午餐"], "tags": ["高蛋白"],
        }
        base.update(kw)
        return base

    menu_tier = [
        grade_dish("优秀A"),                                             # 80
        grade_dish("优秀B", meal_tags=[]),                               # 75
        grade_dish("标准A", tags=[], calories=300),                      # 60
        grade_dish("标准B", tags=[], calories=300),                      # 60
        grade_dish("合格A", tags=[], calories=300, meal_tags=[]),        # 55
        grade_dish("合格B", tags=[], calories=300, meal_tags=[]),        # 55
    ]
    res_t = rules.recommend(prof100, menu_tier, {"exploreRate": 0, "history": []})
    tiers_t = [e.get("tier") for e in res_t["top"]]
    explore_t = res_t.get("explore")
    top_names_t = [e["dish"]["name"] for e in res_t["top"]]
    check(
        "概率分档：第 1 道必为优秀；top3 不重复；explore 存在且不与 top 重复",
        len(res_t["top"]) == 3 and tiers_t[0] == "excellent"
        and len(set(top_names_t)) == 3
        and explore_t and explore_t["dish"]["name"] not in top_names_t,
        f"top={[(e['dish']['name'], e.get('tier'), e['score']) for e in res_t['top']]} explore={explore_t and (explore_t['dish']['name'], explore_t.get('tier'))}",
    )

    # 13.1) 三档充足时的槽位概率（第2道 优40/标50/合10；第3道 优35/标40/合25；缺失档按其余档原权重比例归一化）
    from collections import Counter

    menu_dist = (
        [grade_dish(f"分优{i}") for i in range(20)]
        + [grade_dish(f"分标{i}", tags=[], calories=300) for i in range(20)]
        + [grade_dish(f"分合{i}", tags=[], calories=300, meal_tags=[]) for i in range(20)]
    )
    N_DIST = 4000
    c2, c3 = Counter(), Counter()
    bad_first = 0
    dup_round = 0
    for _ in range(N_DIST):
        rr = rules.recommend(prof100, menu_dist, {"exploreRate": 0, "history": []})
        ts = [e.get("tier") for e in rr["top"]]
        if len(ts) < 3 or ts[0] != "excellent":
            bad_first += 1
            continue
        c2[ts[1]] += 1
        c3[ts[2]] += 1
        names = [e["dish"]["name"] for e in rr["top"]]
        if rr.get("explore"):
            names.append(rr["explore"]["dish"]["name"])
        if len(set(names)) != len(names):
            dup_round += 1
    p2 = {k: c2[k] / N_DIST for k in ("excellent", "standard", "pass")}
    p3 = {k: c3[k] / N_DIST for k in ("excellent", "standard", "pass")}
    check(
        "槽位概率（三档充足，N=4000）：第1道 100% 优秀；第2道≈40/50/10；第3道≈35/40/25；同轮不重复",
        bad_first == 0 and dup_round == 0
        and abs(p2["excellent"] - 0.40) <= 0.04 and abs(p2["standard"] - 0.50) <= 0.04 and abs(p2["pass"] - 0.10) <= 0.04
        and abs(p3["excellent"] - 0.35) <= 0.04 and abs(p3["standard"] - 0.40) <= 0.04 and abs(p3["pass"] - 0.25) <= 0.04,
        f"bad_first={bad_first} dup={dup_round} p2={p2} p3={p3}",
    )

    menu_sp = [d for d in menu_dist if not d["name"].startswith("分优")]
    N_SP = 3000
    sp2, sp3 = Counter(), Counter()
    sp_first_std = 0
    for _ in range(N_SP):
        rr = rules.recommend(prof100, menu_sp, {"exploreRate": 0, "history": []})
        ts = [e.get("tier") for e in rr["top"]]
        if len(ts) >= 3:
            if ts[0] == "standard":
                sp_first_std += 1
            sp2[ts[1]] += 1
            sp3[ts[2]] += 1
    sp2_std, sp3_std = sp2["standard"] / N_SP, sp3["standard"] / N_SP
    check(
        "优秀缺失按剩余档位原权重比例归一化（N=3000）：第1道 100% 标准；第2道≈标准83.3/合格16.7；第3道≈标准61.5/合格38.5",
        sp_first_std == N_SP
        and abs(sp2_std - 50 / 60) <= 0.04 and abs(sp3_std - 40 / 65) <= 0.04,
        f"first_std={sp_first_std}/{N_SP} slot2_std={sp2_std:.3f} slot3_std={sp3_std:.3f}",
    )
    check(
        "dish/reason/debug 与 top[0] 三处对齐",
        res_t["dish"]["name"] == res_t["top"][0]["dish"]["name"]
        and res_t["reason"] == res_t["top"][0]["reason"]
        and res_t["debug"]["score"] == res_t["top"][0]["score"]
        and res_t["debug"]["hits"] == res_t["top"][0]["hits"],
        f"dish={res_t['dish']['name']} top0={res_t['top'][0]['dish']['name']}",
    )

    res_ex = rules.recommend(prof100, menu_tier, {"exploreRate": 1, "history": []})
    check(
        "explore 掷骰子仍生效：strategy=explore 且 reason 仍为换换口味文案，dish 对齐 top[0]",
        res_ex["strategy"] == "explore"
        and res_ex["reason"] == "换换口味：你有段时间没吃这个了"
        and res_ex["dish"]["name"] == res_ex["top"][0]["dish"]["name"]
        and res_ex["debug"]["score"] == res_ex["top"][0]["score"],
        f"strategy={res_ex['strategy']} reason={res_ex['reason']}",
    )

    no_exc = [d for d in menu_tier if not d["name"].startswith("优秀")]
    res_s = rules.recommend(prof100, no_exc, {"exploreRate": 0, "history": []})
    no_std = [d for d in menu_tier if d["name"].startswith("合格")]
    res_p = rules.recommend(prof100, no_std, {"exploreRate": 0, "history": []})
    low = [grade_dish("低分菜", cuisine="西式", tags=[], calories=300, price=30,
                      suitableMood=[], meal_tags=[], spicy=2)]  # 20 分 < 60%
    res_low = rules.recommend(prof100, low, {"exploreRate": 0, "history": []})
    check(
        "降级顺序：无优秀→标准；无优秀/标准→合格；都不够 60%→最高分兜底",
        res_s["top"][0].get("tier") == "standard"
        and res_p["top"][0].get("tier") == "pass"
        and res_low["top"][0].get("tier") == "fallback"
        and res_low["debug"]["score"] == 20,
        f" std={res_s['top'][0].get('tier')} pass={res_p['top'][0].get('tier')} low={res_low['top'][0].get('tier')}/{res_low['debug']['score']}",
    )

    # 13.5) 待补全自建菜（tags_complete=0）：不误判清淡，按理论满分 65% 保底进合格池
    incomplete_dish = {
        "name": "自建待补全", "price": None, "calories": None, "spicy": 0,
        "heaviness": None, "serving": "single", "cuisine": "西式",
        "suitableMood": [], "meal_tags": [], "tags": ["家常菜"], "tags_complete": 0,
    }
    inc_scored = rules.score_dish(incomplete_dish, prof100, rules.merge_avoid(prof100))
    inc_pool = rules.qualified_scored([{"dish": incomplete_dish, **inc_scored}], prof100)
    check(
        "待补全菜：不因 spicy=0 被误判清淡；分数保底到理论满分 65%（合格档）并标注暂估",
        inc_scored["score"] == 20
        and "清淡口味，符合你的偏好" not in inc_scored["hits"]
        and len(inc_pool) == 1 and inc_pool[0]["score"] == 52
        and inc_pool[0]["tier"] == "pass"
        and inc_pool[0].get("incompleteDefault") is True
        and any("标签待补全" in h for h in inc_pool[0]["hits"]),
        f"raw={inc_scored} pool={[(x['score'], x['tier'], x['hits']) for x in inc_pool]}",
    )

    # 13.6) 待补全自建菜菜系为空/「其他」：画像限定具体菜系时不被硬过滤踢掉，65% 保底可生效
    from app import intent
    st_other = {**incomplete_dish, "name": "自建其他菜", "cuisine": "其他"}
    st_west = {**incomplete_dish, "name": "自建西式菜", "cuisine": "西式"}
    st_complete_other = {**incomplete_dish, "name": "完整其他菜", "cuisine": "其他", "tags_complete": 1}
    st_cx = {**incomplete_dish, "name": "川湘完整菜", "cuisine": "川湘", "tags_complete": 1}
    prof_cx = {**prof100, "cuisine": "川湘"}
    pool_cx = rules.filter_dishes([st_other, st_west, st_complete_other, st_cx], prof_cx)
    pool_cx_names = [d["name"] for d in pool_cx]
    scored_cx = [{"dish": d, **rules.score_dish(d, prof_cx, rules.merge_avoid(prof_cx))} for d in pool_cx]
    elig_cx = rules.qualified_scored(scored_cx, prof_cx)
    other_entry = next((x for x in elig_cx if x["dish"]["name"] == "自建其他菜"), None)
    intent_pool, intent_eff, intent_relaxed = intent.build_pool(
        [st_other, st_west, st_complete_other, st_cx], {**prof100, "cuisine": "不限"}, {"cuisine": "川湘"}
    )
    rec_cx = rules.recommend(prof_cx, [st_other, st_west, st_complete_other, st_cx], {"exploreRate": 0, "history": []})
    check(
        "待补全菜菜系=其他：画像川湘时仍进池并带 65% 保底/暂估标注；明确菜系/已补全菜不绕过菜系过滤",
        "自建其他菜" in pool_cx_names and "川湘完整菜" in pool_cx_names
        and "自建西式菜" not in pool_cx_names and "完整其他菜" not in pool_cx_names
        and other_entry is not None and other_entry["score"] == 52 and other_entry.get("incompleteDefault") is True
        and any("标签待补全" in h for h in other_entry["hits"])
        and "自建其他菜" in [d["name"] for d in intent_pool] and intent_relaxed == [] and intent_eff.get("cuisine") == "川湘"
        and rec_cx["debug"].get("pool_size") == len(elig_cx) and len(elig_cx) == 1
        and elig_cx[0]["dish"]["name"] == "自建其他菜" and elig_cx[0]["tier"] == "pass",
        f"filter={pool_cx_names} other={other_entry and (other_entry['score'], other_entry['tier'], other_entry['hits'])} "
        f"intent={[d['name'] for d in intent_pool]} relaxed={intent_relaxed} pool_size={rec_cx['debug'].get('pool_size')}",
    )

    # 14) 防重复：最近展示过的菜优先避开；全展示过才允许重复；菜品太少 pool_size=1
    pool8 = [grade_dish(f"优{i}") for i in range(8)]
    recent4 = [f"优{i}" for i in range(4)]
    r_avoid = rules.recommend(prof100, pool8, {"exploreRate": 0, "history": [], "recentShown": recent4})
    names_avoid = [e["dish"]["name"] for e in r_avoid["top"]] + ([r_avoid["explore"]["dish"]["name"]] if r_avoid["explore"] else [])
    check(
        "防重复：最近展示过的 4 道在下一轮不出现（有 4 道新菜可换）",
        len(names_avoid) == 4 and all(n not in recent4 for n in names_avoid),
        f"names={names_avoid}",
    )
    r_repeat = rules.recommend(prof100, pool8, {"exploreRate": 0, "history": [], "recentShown": [f"优{i}" for i in range(8)]})
    names_repeat = [e["dish"]["name"] for e in r_repeat["top"]] + ([r_repeat["explore"]["dish"]["name"]] if r_repeat["explore"] else [])
    check(
        "防重复兜底：全部最近展示过时允许重复，不会空推荐",
        len(r_repeat["top"]) == 3 and len(names_repeat) == 4,
        f"names={names_repeat}",
    )
    r_small = rules.recommend(prof100, [pool8[0]], {"exploreRate": 0, "history": []})
    check(
        "菜品不足：单菜菜单 top 只有 1 张、explore 为空、debug.pool_size=1（供 UI 提示）",
        len(r_small["top"]) == 1 and r_small["explore"] is None
        and r_small["debug"].get("pool_size") == 1,
        f"top={len(r_small['top'])} explore={r_small['explore']} pool_size={r_small['debug'].get('pool_size')}",
    )

    # 15) 硬忌口仍然绝对不进池
    menu_hard = pool8[:4] + [grade_dish("海鲜优等菜")]
    prof_hard = {**prof100, "avoidHard": ["海鲜"]}
    bad_hard = 0
    for _ in range(30):
        rh = rules.recommend(prof_hard, menu_hard, {"exploreRate": 0.5, "history": []})
        if any(e["dish"]["name"] == "海鲜优等菜" for e in rh["top"] + ([rh["explore"]] if rh["explore"] else [])):
            bad_hard += 1
        if rh["dish"]["name"] == "海鲜优等菜":
            bad_hard += 1
    rh2 = rules.recommend(prof_hard, menu_hard, {"exploreRate": 0.5, "history": []})
    check(
        "硬忌口：含「海鲜」的菜被过滤，不进 top/explore/dish",
        "海鲜优等菜" not in [e["dish"]["name"] for e in rh2["top"] + ([rh2["explore"]] if rh2["explore"] else [])]
        and rh2["dish"]["name"] != "海鲜优等菜" and bad_hard == 0,
        f"dish={rh2['dish']['name']} bad={bad_hard}",
    )

    failed = [r for r in RESULTS if not r[1]]
    print(f"\n{len(RESULTS) - len(failed)}/{len(RESULTS)} 通过")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
