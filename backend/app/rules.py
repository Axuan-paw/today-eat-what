"""规则引擎：从 frontend/index.html 的 mergeAvoid / scoreDish / filterDishes / recommend 迁到 Python。

迁移口径：以 V1 前端代码现状为准（8 条规则与权重保持一致）。
新增（docs/01 §7.1 决策 7）：profile.meal_period ∈ dish.meal_tags → +15（MEAL_PERIOD_BONUS）。

约定：
- 全程纯函数，不依赖数据库 / FastAPI（输入是 dict，输出是 dict）——方便写对照脚本
- dish 的字段口径与 /api/dishes 返回一致：
  name / price / calories / spicy / heaviness / serving / cuisine / suitableMood / meal_tags / tags
- profile 的字段口径与 V1 一致（camelCase），外加 meal_period
"""

from __future__ import annotations

import random

EXPLORE_RATE_DEFAULT = 0.15
MEAL_PERIOD_BONUS = 15
# V3 推荐分级（2026-12-31）：不再用拍脑袋的固定 40 分，而是按「当前画像理论满分」折算百分比：
#   优秀 >= 85%，标准 >= 75%，合格 >= 60%；优先从优秀池随机，不足依次降级到标准/合格。
#   若没有任何菜达到 60%（偏好互相打架/菜品不匹配），退回最高分同分档随机，保证不空推荐。
GRADE_EXCELLENT_PCT = 85
GRADE_STANDARD_PCT = 75
GRADE_PASS_PCT = 60
TIER_RANK = {"excellent": 0, "standard": 1, "pass": 2, "fallback": 3}
# 前端 / 对话接口防重复：最近展示过的菜名列表由调用方通过 opts.recentShown 传入（最多保留约 3 批）


def merge_avoid(profile: dict) -> dict[str, list[str]]:
    """把本人硬忌口 + 所有搭子的忌口合并成一份（搭子一律按硬约束处理）。"""
    hard: list[str] = list(profile.get("avoidHard") or [])
    for companion in profile.get("diningCompanions") or []:
        hard.extend(companion.get("avoid") or [])
    soft: list[str] = list(profile.get("avoidSoft") or [])
    return {"hard": hard, "soft": soft}


def score_dish(dish: dict, profile: dict, avoid: dict) -> dict:
    """给一道菜打分。返回 {score, hits, rejected}；硬忌口命中时 rejected=True、score=-inf。"""
    score = 0
    hits: list[str] = []

    hay = (dish.get("name") or "") + " " + " ".join(dish.get("tags") or [])
    if any(w in hay for w in avoid["hard"]):
        return {"score": float("-inf"), "hits": [], "rejected": True}

    cuisine = profile.get("cuisine")
    if cuisine and cuisine != "不限" and dish.get("cuisine") == cuisine:
        score += 20
        hits.append("符合你偏好的" + cuisine + "口味")

    goals = profile.get("goals") or []
    calories = dish.get("calories")
    dish_tags = dish.get("tags") or []

    # 减脂：热量 ≤400，且排除油炸/重口/heavy —— 避免把薯条、羊肉串、麻辣豆干
    # 说成「热量较低，适合减脂」；理由里带具体千卡，方便自查
    if (
        "减脂" in goals
        and calories is not None
        and calories <= 400
        and "油炸" not in dish_tags
        and "重口" not in dish_tags
        and dish.get("heaviness") != "heavy"
    ):
        score += 25
        hits.append(f"热量约{int(calories)}kcal且非油炸，适合减脂")

    mood = profile.get("mood")
    if mood and dish.get("suitableMood") and mood in dish["suitableMood"]:
        score += 15
        hits.append("适合你现在" + mood + "的状态")

    taste = profile.get("taste") or []
    if taste:
        spicy = dish.get("spicy")
        if "辣" in taste and spicy is not None and spicy >= 3:
            score += 15
            hits.append("辣度符合你的口味")
        elif "清淡" in taste and spicy is not None and spicy <= 1:
            score += 15
            hits.append("清淡口味，符合你的偏好")
        if "重口" in taste and dish.get("heaviness") == "heavy":
            score += 15
            hits.append("重口菜肴，正合你意")

    # 增肌：要高蛋白、热量够，且不能是油炸/重油（炸鸡 / 炸串这类不因「增肌」加分）
    # 只按 calories>=600 判会把披萨、扬州炒饭判成增肌，验收时被指出「弹炸鸡不合理」就是这个坑
    # V3 优化：按 docs/32 口径补上 heaviness != heavy，避免重油川菜吃满增肌分
    if (
        "增肌" in goals
        and calories is not None
        and calories >= 600
        and "高蛋白" in dish_tags
        and "油炸" not in dish_tags
        and dish.get("heaviness") != "heavy"
    ):
        score += 20
        hits.append("高蛋白且热量充足，适合增肌")

    # 均衡：非油炸且非重口 → +10（旧规则里「均衡」没有任何对应项，等于白选）
    if "均衡" in goals and "油炸" not in dish_tags and dish.get("heaviness") != "heavy":
        score += 10
        hits.append("清淡不油腻，营养更均衡")

    if "控糖" in goals and dish.get("heaviness") == "light":
        score += 15
        hits.append("清淡少油，适合控糖")

    budget = profile.get("budget")
    price = dish.get("price")
    if budget is not None and price is not None and price <= budget * 0.8:
        score += 15
        hits.append("价格实惠")

    # 【决策 7】用餐时段匹配
    meal_period = profile.get("meal_period")
    if meal_period and meal_period in (dish.get("meal_tags") or []):
        score += MEAL_PERIOD_BONUS
        hits.append("这个时段吃正合适")

    soft_hit = next((w for w in avoid["soft"] if w in hay), None)
    if soft_hit:
        hits.append("温馨提示：菜品含" + soft_hit + "，点单时可备注去掉")

    return {"score": score, "hits": hits, "rejected": False}


def build_reason(hits: list[str], strategy: str) -> str:
    if strategy == "explore":
        return "换换口味：你有段时间没吃这个了"
    if not hits:
        return "随机为你挑选，试试新口味"
    return "；".join(hits[:3])


def profile_max_score(profile: dict) -> int:
    """当前画像下「单道菜理论可拿到的最高分」（用于 60/75/85 百分比分级）。

    各项权重与 score_dish 完全一致：
      菜系20、减脂25/增肌20（二者互斥，取 25）、心情15、口味15（辣或清淡二选一）
      + 重口另15、均衡10、控糖15、预算15、时段15。
    同时考虑 heavy 菜拿不到减脂/增肌/均衡/控糖，取「非重口路线」与「重口路线」的较大值。
    """
    cuisine = 20 if profile.get("cuisine") and profile.get("cuisine") != "不限" else 0
    goals = set(profile.get("goals") or [])
    mood = 15 if profile.get("mood") else 0
    budget = 15 if profile.get("budget") is not None else 0
    meal = 15 if profile.get("meal_period") else 0
    taste = set(profile.get("taste") or [])
    light_taste = 15 if ("辣" in taste or "清淡" in taste) else 0
    heavy_taste = 15 if "重口" in taste else 0

    goal_nonheavy = 0
    if "减脂" in goals:
        goal_nonheavy += 25
    elif "增肌" in goals:
        goal_nonheavy += 20
    if "均衡" in goals:
        goal_nonheavy += 10
    if "控糖" in goals:
        goal_nonheavy += 15

    nonheavy_route = cuisine + mood + budget + meal + goal_nonheavy + light_taste
    heavy_route = cuisine + mood + budget + meal + light_taste + heavy_taste
    return max(nonheavy_route, heavy_route)


def grade_of_score(score: int, max_score: int) -> str | None:
    """把原始分映射到等级：excellent(>=85%) / standard(>=75%) / pass(>=60%) / None。"""
    if max_score <= 0:
        return "fallback"
    if score * 100 >= GRADE_EXCELLENT_PCT * max_score:
        return "excellent"
    if score * 100 >= GRADE_STANDARD_PCT * max_score:
        return "standard"
    if score * 100 >= GRADE_PASS_PCT * max_score:
        return "pass"
    return None


def qualified_scored(scored: list[dict], profile: dict | None = None) -> list[dict]:
    """返回分级后的候选池（排除硬忌口 rejected）。

    有合格菜时返回 优秀+标准+合格 三档全部（tier/tierRank 标记档位，供上层按档优先随机）；
    若没有任何菜达到合格线（或无偏好全 0 分），退回最高分同分档 fallback，避免空推荐。
    """
    valid = [s for s in scored if not s.get("rejected")]
    if not valid:
        return []
    max_score = profile_max_score(profile or {})
    eligible: list[dict] = []
    for s in valid:
        tier = grade_of_score(s["score"], max_score)
        if tier and tier != "fallback":
            eligible.append({**s, "tier": tier, "tierRank": TIER_RANK[tier]})
    if eligible:
        return eligible
    best = max(s["score"] for s in valid)
    return [
        {**s, "tier": "fallback", "tierRank": TIER_RANK["fallback"]}
        for s in valid
        if s["score"] == best
    ]


def _tiered_order(items: list[dict], history: list[str]) -> list[dict]:
    """按档位优先、档内随机；同档内没吃过的优先于吃过的。"""
    groups: dict[int, list[dict]] = {}
    for s in items:
        groups.setdefault(s.get("tierRank", TIER_RANK["fallback"]), []).append(s)
    ordered: list[dict] = []
    for rank in sorted(groups):
        group = groups[rank][:]
        random.shuffle(group)
        fresh = [s for s in group if s["dish"].get("name") not in history]
        eaten = [s for s in group if s["dish"].get("name") in history]
        ordered.extend(fresh + eaten)
    return ordered


def _ordered_with_recent(eligible: list[dict], history: list[str], recent_shown: list[str]) -> list[dict]:
    """最近展示过的菜尽量排到后面：有未展示菜时先用新的，不足时再允许重复。"""
    recent = set(recent_shown or [])
    unseen = [s for s in eligible if s["dish"].get("name") not in recent]
    if unseen:
        ordered = _tiered_order(unseen, history)
        seen_names = {s["dish"].get("name") for s in ordered}
        rest = [s for s in eligible if s["dish"].get("name") not in seen_names]
        if rest:
            ordered.extend(_tiered_order(rest, history))
        return ordered
    return _tiered_order(eligible, history)


def candidate_scored(
    scored: list[dict],
    profile: dict,
    recent_shown: list[str] | None = None,
    history: list[str] | None = None,
    limit: int = 40,
) -> list[dict]:
    """给 /api/chat/recommend 预筛候选：按等级优先、档内随机、尽量避开最近展示过的菜。"""
    eligible = qualified_scored(scored, profile)
    if not eligible:
        return []
    ordered = _ordered_with_recent(eligible, history or [], recent_shown or [])
    return ordered[:limit]


def filter_dishes(dishes: list[dict], profile: dict) -> list[dict]:
    """统一过滤：硬忌口 / 菜系（非"不限"时）/ 预算。"""
    hard = merge_avoid(profile)["hard"]
    cuisine = profile.get("cuisine")
    budget = profile.get("budget")
    out: list[dict] = []
    for d in dishes:
        hay = (d.get("name") or "") + " " + " ".join(d.get("tags") or [])
        if any(w in hay for w in hard):
            continue
        if cuisine and cuisine != "不限" and d.get("cuisine") != cuisine:
            continue
        price = d.get("price")
        if budget is not None and price is not None and price > budget:
            continue
        out.append(d)
    return out


def recommend(profile: dict, dishes: list[dict], opts: dict | None = None) -> dict:
    """推荐主流程，返回结构与 §3.1 一致：{dish, reason, source, strategy, debug?}。"""
    opts = opts or {}
    avoid = merge_avoid(profile)
    history = opts.get("history") or []
    recent_shown = opts.get("recentShown") or opts.get("recent_shown") or []
    explore_rate = opts.get("exploreRate")
    if explore_rate is None:
        explore_rate = EXPLORE_RATE_DEFAULT

    # 1. 过滤（带预算放宽机制）
    pool = filter_dishes(dishes, profile)
    if not pool:
        relaxed = dict(profile)
        relaxed["budget"] = None
        pool = filter_dishes(dishes, relaxed)
    if not pool:
        return {
            "dish": None,
            "reason": "菜单是空的，先添加几道菜",
            "source": "none",
            "strategy": "fallback",
        }

    # 2. 打分
    scored = [{"dish": d, **score_dish(d, profile, avoid)} for d in pool]

    # 2.1 【V3 推荐分级 · 2026-12-31】按当前画像理论满分的 85%/75%/60% 分优秀/标准/合格；
    #     优先从优秀池随机抽，优秀不够再依次降级到标准/合格；最近展示过的菜尽量避开，
    #     未展示菜不足时允许重复（前端按 pool_size 提示「菜品不足」）。
    eligible = qualified_scored(scored, profile)
    ordered = _ordered_with_recent(eligible, history, recent_shown)
    fresh_ordered = [s for s in ordered if s["dish"].get("name") not in history]

    strategy = "exploit"
    chosen: dict
    if explore_rate > 0 and fresh_ordered and random.random() < explore_rate:
        chosen = fresh_ordered[0]
        strategy = "explore"
    else:
        chosen = ordered[0]

    def _entry(s: dict, strategy_flag: str) -> dict:
        return {
            "dish": s["dish"],
            "reason": build_reason(s["hits"], strategy_flag),
            "score": s["score"],
            "hits": s["hits"],
            "tier": s.get("tier"),
        }

    # top[0] 就是本次旧字段 dish；按档位优先取满 3 张，档内随机、不按分数排序
    top_sel = [chosen]
    top_names = {chosen["dish"].get("name")}
    for s in ordered:
        name = s["dish"].get("name")
        if name in top_names:
            continue
        top_sel.append(s)
        top_names.add(name)
        if len(top_sel) >= 3:
            break
    top3 = [_entry(chosen, strategy)] + [_entry(s, "exploit") for s in top_sel[1:]]

    fresh_remaining = [s for s in ordered if s["dish"].get("name") not in history and s["dish"].get("name") not in top_names]
    explore_entry = _entry(fresh_remaining[0], "explore") if fresh_remaining else None

    # 5. 返回（dish/reason/debug 与 top[0] 严格对齐；strategy 仍由 explore 掷骰子决定）
    first = top3[0]
    return {
        "dish": first["dish"],
        "reason": first["reason"],
        "source": "rule",
        "strategy": strategy,
        "debug": {
            "score": first["score"],
            "hits": first["hits"],
            "tier": first.get("tier"),
            "pool_size": len(eligible),
        },
        "top": top3,
        "explore": explore_entry,
    }
