"""规则引擎：从 frontend/index.html 的 mergeAvoid / scoreDish / filterDishes / recommend 迁到 Python。

迁移口径：以 V1 前端代码现状为准（8 条规则与权重保持一致）。
新增（docs/01-核心契约/01-设计终稿.md §7.1 决策 7）：profile.meal_period ∈ dish.meal_tags → 加分。
V4.5（2026-12-31）：口味、本餐时段属于「软偏好」——保留字段与加分，但降为低权重；
忌口仍是硬过滤（一票否决），菜系/健康目标/预算仍高于软偏好。

约定：
- 全程纯函数，不依赖数据库 / FastAPI（输入是 dict，输出是 dict）——方便写对照脚本
- dish 的字段口径与 /api/dishes 返回一致：
  name / price / calories / spicy / heaviness / serving / cuisine / suitableMood / meal_tags / tags
- profile 的字段口径与 V1 一致（camelCase），外加 meal_period
"""

from __future__ import annotations

import random

EXPLORE_RATE_DEFAULT = 0.15
# V4.5：口味/本餐时段降级为软偏好（低权重），避免长期口味或时段盖过减脂/增肌/预算/菜系等主条件。
# 忌口仍是硬过滤；软偏好只做轻量加分与同分时排序，不再和主条件平权。
TASTE_BONUS = 5
MEAL_PERIOD_BONUS = 5
SOFT_TASTE_TAGS = ("甜", "酸甜", "鲜")
# V3 推荐分级（2026-12-31）：不再用拍脑袋的固定 40 分，而是按「当前画像理论满分」折算百分比：
#   优秀 >= 85%，标准 >= 75%，合格 >= 60%；3 道主推按槽位概率从各档抽
#   （第1道 100% 优秀→缺则降级；第2道 优秀40/标准50/合格10；第3道 优秀35/标准40/合格25），
#   档内随机且不重复，优秀变多后仍给标准/合格留出曝光。
#   若没有任何菜达到 60%（偏好互相打架/菜品不匹配），退回最高分同分档随机，保证不空推荐。
GRADE_EXCELLENT_PCT = 85
GRADE_STANDARD_PCT = 75
GRADE_PASS_PCT = 60
# 待补全菜（tags_complete=0）的默认保底分：按当前画像理论满分的 65% 估算（合格线 60% 与标准线 75% 之间），
# 避免简略添加的自建菜因缺标签拿不到目标/口味/心情分而永远进不了合格池；只作保底，真实命中分更高时不覆盖。
INCOMPLETE_DEFAULT_PCT = 65
INCOMPLETE_DEFAULT_HIT = "标签待补全，按默认中等匹配暂估"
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

    # 简略添加的待补全菜（tags_complete=0）：只有菜系/价格等真实字段能参与打分；
    # 热量/辣度/轻重/标签都还没补全，不按默认 0 或空值误判「不辣/清淡」，统一在 qualified_scored 给保底分
    incomplete = dish.get("tags_complete") == 0

    if not incomplete:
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
                score += TASTE_BONUS
                hits.append("辣度符合你的口味")
            elif "清淡" in taste and spicy is not None and spicy <= 1:
                score += TASTE_BONUS
                hits.append("清淡口味，符合你的偏好")
            if "重口" in taste and dish.get("heaviness") == "heavy":
                score += TASTE_BONUS
                hits.append("重口菜肴，正合你意")
            if "甜" in taste and "甜" in dish_tags:
                score += TASTE_BONUS
                hits.append("甜口，符合你的偏好")
            if "酸甜" in taste and "酸甜" in dish_tags:
                score += TASTE_BONUS
                hits.append("酸甜口，正合你意")
            if "鲜" in taste and "鲜" in dish_tags:
                score += TASTE_BONUS
                hits.append("鲜味，符合你的偏好")

        # 增肌：要高蛋白、热量够，且不能是油炸/重油（炸鸡 / 炸串这类不因「增肌」加分）
        # 只按 calories>=600 判会把披萨、扬州炒饭判成增肌，验收时被指出「弹炸鸡不合理」就是这个坑
        # V3 优化：按 docs/04-数据与内容/32-菜品标签补全规则库（给模型的提示词）.md 口径补上 heaviness != heavy，避免重油川菜吃满增肌分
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
    if not incomplete and meal_period and meal_period in (dish.get("meal_tags") or []):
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
      菜系20、减脂25/增肌20（二者互斥，取 25）、心情15、预算15，
      软偏好：口味每命中一项 5（辣/清淡二选一、重口可叠加、甜/酸甜/鲜各 5）、时段 5。
    同时考虑 heavy 菜拿不到减脂/增肌/均衡/控糖，取「非重口路线」与「重口路线」的较大值。
    """
    cuisine = 20 if profile.get("cuisine") and profile.get("cuisine") != "不限" else 0
    goals = set(profile.get("goals") or [])
    # 没有任何菜会挂「其他」心情标签；「其他」在画像里等价未选，不计入理论满分
    mood = 15 if profile.get("mood") and profile.get("mood") != "其他" else 0
    budget = 15 if profile.get("budget") is not None else 0
    meal = MEAL_PERIOD_BONUS if profile.get("meal_period") else 0
    taste = set(profile.get("taste") or [])
    light_taste = TASTE_BONUS if ("辣" in taste or "清淡" in taste) else 0
    heavy_taste = TASTE_BONUS if "重口" in taste else 0
    extra_taste = sum(TASTE_BONUS for t in SOFT_TASTE_TAGS if t in taste)

    goal_nonheavy = 0
    if "减脂" in goals:
        goal_nonheavy += 25
    elif "增肌" in goals:
        goal_nonheavy += 20
    if "均衡" in goals:
        goal_nonheavy += 10
    if "控糖" in goals:
        goal_nonheavy += 15

    nonheavy_route = cuisine + mood + budget + meal + goal_nonheavy + light_taste + extra_taste
    heavy_route = cuisine + mood + budget + meal + light_taste + heavy_taste + extra_taste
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

    待补全菜（dish.tags_complete=0）先按 INCOMPLETE_DEFAULT_PCT 给默认保底分（只升不降），
    并在 hits 标注暂估原因；再按分数分级。
    有合格菜时返回 优秀+标准+合格 三档全部（tier/tierRank 标记档位，供上层按档均衡抽取）；
    若没有任何菜达到合格线（或无偏好全 0 分），退回最高分同分档 fallback，避免空推荐。
    """
    valid = [s for s in scored if not s.get("rejected")]
    if not valid:
        return []
    max_score = profile_max_score(profile or {})
    default_floor = int(max_score * INCOMPLETE_DEFAULT_PCT / 100 + 0.5) if max_score > 0 else 0
    adjusted: list[dict] = []
    for s in valid:
        dish = s.get("dish") or {}
        if default_floor > 0 and dish.get("tags_complete") == 0 and s["score"] < default_floor:
            hits = list(s.get("hits") or [])
            if INCOMPLETE_DEFAULT_HIT not in hits:
                hits.insert(0, INCOMPLETE_DEFAULT_HIT)
            adjusted.append({**s, "score": default_floor, "hits": hits, "incompleteDefault": True})
        else:
            adjusted.append(s)
    eligible: list[dict] = []
    for s in adjusted:
        tier = grade_of_score(s["score"], max_score)
        if tier and tier != "fallback":
            eligible.append({**s, "tier": tier, "tierRank": TIER_RANK[tier]})
    if eligible:
        return eligible
    best = max(s["score"] for s in adjusted)
    return [
        {**s, "tier": "fallback", "tierRank": TIER_RANK["fallback"]}
        for s in adjusted
        if s["score"] == best
    ]


def _tier_group(items: list[dict], history: list[str]) -> list[dict]:
    """同一档位内：先随机打乱，再让没吃过的排前面（保持档内随机 + 历史优先避开）。"""
    group = items[:]
    random.shuffle(group)
    fresh = [s for s in group if s["dish"].get("name") not in history]
    eaten = [s for s in group if s["dish"].get("name") in history]
    return fresh + eaten


def _balanced_tier_order(eligible: list[dict], history: list[str], recent_shown: list[str]) -> list[dict]:
    """分档均衡排序：档内随机（未展示/没吃过的优先），档间按 优秀→标准→合格 轮转。

    例：三档都有菜时排成 优1、标1、合1、优2、标2、合2…；
    这样 3 道主推会自然变成 1 优 + 1 标 + 1 合，而不是先把优秀抽完再抽标准；
    某一档没有菜或不足时，其余档自动补齐。最近展示过的菜在各档内排到后面，
    只有该档没新菜时才轮到它。
    """
    recent = set(recent_shown or [])
    groups: dict[int, list[dict]] = {}
    for s in eligible:
        groups.setdefault(s.get("tierRank", TIER_RANK["fallback"]), []).append(s)

    queues: list[list[dict]] = []
    for rank in sorted(groups):
        items = groups[rank]
        unseen = [s for s in items if s["dish"].get("name") not in recent]
        seen = [s for s in items if s["dish"].get("name") in recent]
        queues.append(_tier_group(unseen, history) + _tier_group(seen, history))

    ordered: list[dict] = []
    pos = 0
    while True:
        added = False
        for q in queues:
            if pos < len(q):
                ordered.append(q[pos])
                added = True
        if not added:
            break
        pos += 1
    return ordered


def _ordered_with_recent(eligible: list[dict], history: list[str], recent_shown: list[str]) -> list[dict]:
    """保留旧函数名：返回分档均衡排序后的候选顺序（各档内尽量避开最近展示与吃过的）。"""
    return _balanced_tier_order(eligible, history, recent_shown)


# 3 道主推的档位概率（2026-12-31 晚调整）：第 1 道有优秀必 100% 优秀，无则依次降级；第 2 道 40/50/10（优秀/标准/合格）；第 3 道 35/40/25。
# 某档缺失或被前面槽位抽空时，只在仍可用的档位之间按各自原始权重比例重新归一化
# （例：第2道无优秀 → 标准:合格 = 50:10 = 83.3%:16.7%；第3道无优秀 → 40:25 = 61.5%:38.5%）。
TOP_TIER_WEIGHTS = {
    1: {"excellent": 100, "standard": 0, "pass": 0},
    2: {"excellent": 40, "standard": 50, "pass": 10},
    3: {"excellent": 35, "standard": 40, "pass": 25},
}
EXPLORE_TIER_WEIGHTS = {"excellent": 35, "standard": 40, "pass": 25}
TIER_ORDER = ("excellent", "standard", "pass")


def _build_tier_pools(eligible: list[dict], history: list[str], recent_shown: list[str]) -> dict[str, list[dict]]:
    """按档分池：各档内随机打乱，未在最近展示里的优先，其次没吃过的优先。"""
    recent = set(recent_shown or [])
    pools: dict[str, list[dict]] = {t: [] for t in (*TIER_ORDER, "fallback")}
    for tier in pools:
        items = [s for s in eligible if s.get("tier") == tier]
        if not items:
            continue
        unseen = [s for s in items if s["dish"].get("name") not in recent]
        seen = [s for s in items if s["dish"].get("name") in recent]
        pools[tier] = _tier_group(unseen, history) + _tier_group(seen, history)
    return pools


def _pick_weighted_tier(pools: dict[str, list[dict]], weights: dict[str, float]) -> str | None:
    """按可用档位的原始权重比例选档。

    三档都有菜时直接按原始权重；某档缺菜或已被前面槽位抽空时，剔除该档，剩余档位按
    各自原始权重比例归一化（不是把缺失档权重全推给下一档）。例：第 2 道无优秀时
    标准50:合格10 → 83.3%:16.7%；第 3 道无优秀时 标准40:合格25 → 61.5%:38.5%。
    若可用档位权重全为 0（第 1 道无优秀），按 优秀→标准→合格 顺序取第一个可用档位；
    只剩 fallback 池时返回 fallback。
    """
    available = [t for t in TIER_ORDER if pools.get(t)]
    if not available:
        return "fallback" if pools.get("fallback") else None
    effective = {t: max(0.0, float(weights.get(t, 0) or 0)) for t in available}
    total = sum(effective.values())
    if total <= 0:
        # 第 1 道权重 100/0/0：优秀缺失时按档位顺序降级（标准优先，其次合格）
        return available[0]
    roll = random.random() * total
    for tier in available:
        w = effective[tier]
        if w > 0 and roll < w:
            return tier
        roll -= w
    positives = [t for t in available if effective[t] > 0]
    return positives[-1]


def _pick_for_slot(pools: dict[str, list[dict]], weights: dict[str, float]) -> dict | None:
    """按档位权重抽一道菜（从该档池头弹出：已是随机的，且天然不重复）。"""
    tier = _pick_weighted_tier(pools, weights)
    if tier is None or not pools.get(tier):
        return None
    return pools[tier].pop(0)


def candidate_scored(
    scored: list[dict],
    profile: dict,
    recent_shown: list[str] | None = None,
    history: list[str] | None = None,
    limit: int = 40,
) -> list[dict]:
    """给 /api/chat/recommend 预筛候选：按等级轮转、档内随机、尽量避开最近展示过的菜。"""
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
            # 简略添加的待补全菜若菜系为空或填「其他」，视为菜系未知，不参与菜系硬过滤，
            # 否则它在打分前就被剔除，65% 保底分永远没有机会生效（DSH 复查 2026-12-31）。
            incomplete_unknown_cuisine = d.get("tags_complete") == 0 and (not d.get("cuisine") or d.get("cuisine") == "其他")
            if not incomplete_unknown_cuisine:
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
    #     3 道主推按档位概率抽（第 1 道 100% 优秀→缺则降级；第 2 道 40/50/10；第 3 道 35/40/25），
    #     档内随机且优先未展示/没吃过，档位缺失向下顺延，同一轮不重复；
    #     最近展示过的菜在各档内尽量避开，未展示菜不足时允许重复（前端按 pool_size 提示「菜品不足」）。
    eligible = qualified_scored(scored, profile)
    pools = _build_tier_pools(eligible, history, recent_shown)

    def _entry(s: dict, strategy_flag: str) -> dict:
        return {
            "dish": s["dish"],
            "reason": build_reason(s["hits"], strategy_flag),
            "score": s["score"],
            "hits": s["hits"],
            "tier": s.get("tier"),
        }

    # top 3 按槽位概率从各档池抽；每次弹出即从池中移除，天然避免同轮重复
    top_sel: list[dict] = []
    for slot in (1, 2, 3):
        picked = _pick_for_slot(pools, TOP_TIER_WEIGHTS[slot])
        if picked is None:
            break
        top_sel.append(picked)
    if not top_sel:
        return {
            "dish": None,
            "reason": "菜单是空的，先添加几道菜",
            "source": "none",
            "strategy": "fallback",
        }

    # explore：从抽完 top3 后剩余、且没吃过的菜里按 35/40/25 再抽 1 道，不重复
    fresh_pools = {
        tier: [s for s in items if s["dish"].get("name") not in history]
        for tier, items in pools.items()
    }
    explore_pick = _pick_for_slot(fresh_pools, EXPLORE_TIER_WEIGHTS)

    # explore 掷骰子仍生效：只在 top3 内部把一道没吃过的菜换到主位，不改变档位分布；
    # dish/reason/debug 继续与 top[0] 严格对齐
    strategy = "exploit"
    if explore_rate > 0 and any(s["dish"].get("name") not in history for s in top_sel):
        if random.random() < explore_rate:
            for i, s in enumerate(top_sel):
                if s["dish"].get("name") not in history:
                    if i > 0:
                        top_sel = [s] + top_sel[:i] + top_sel[i + 1:]
                    break
            strategy = "explore"

    top3 = [_entry(top_sel[0], strategy)] + [_entry(s, "exploit") for s in top_sel[1:]]
    explore_entry = _entry(explore_pick, "explore") if explore_pick else None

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
