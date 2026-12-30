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
# V3 推荐多样化：达到这条分数线且无硬忌口/硬违规的菜进入「合格池」，从中随机抽取 3+1，
# 不再固定推最高分的 3 道。40 分大致 = 命中 2 条主要偏好（如减脂25+心情15，或菜系20+口味15）。
QUALIFIED_MIN_SCORE = 40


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


def qualified_scored(scored: list[dict]) -> list[dict]:
    """返回「分数合格池」：排除硬忌口命中（rejected），且 score ≥ QUALIFIED_MIN_SCORE。

    如果没有任何菜达到 40 分（例如只选了单一偏好，或完全没设偏好得分为 0），
    退回最高分档随机（best>0 的同分菜；best<=0 则全部非违规菜），避免推荐为空或固定为空。
    """
    valid = [s for s in scored if not s.get("rejected")]
    if not valid:
        return []
    qualified = [s for s in valid if s["score"] >= QUALIFIED_MIN_SCORE]
    if qualified:
        return qualified
    best = max(s["score"] for s in valid)
    if best > 0:
        return [s for s in valid if s["score"] == best]
    return valid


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

    # 2.1 【V3 推荐多样化 · 2026-12-31】先取「合格池」= 非硬忌口且 score ≥ 40；
    #     不够 40 分时退回最高分档。top3 从合格池随机抽（优先没吃过的，仍不足再用吃过的补满），
    #     惊喜 = 合格池里没吃过、且不在本次 top3 的随机一道；不再永远固定最高分的 3 道。
    qualified = qualified_scored(scored)
    random.shuffle(qualified)
    qualified_fresh = [s for s in qualified if s["dish"].get("name") not in history]
    qualified_eaten = [s for s in qualified if s["dish"].get("name") in history]
    top_candidates = qualified_fresh + qualified_eaten
    top_sel = top_candidates[:3]

    def _entry(s: dict, strategy_flag: str) -> dict:
        return {
            "dish": s["dish"],
            "reason": build_reason(s["hits"], strategy_flag),
            "score": s["score"],
            "hits": s["hits"],
        }

    top3 = [_entry(s, "exploit") for s in top_sel]
    top_names = {e["dish"].get("name") for e in top3}
    fresh_remaining = [s for s in qualified_fresh if s["dish"].get("name") not in top_names]
    explore_entry = _entry(random.choice(fresh_remaining), "explore") if fresh_remaining else None

    # 3. 探索分支（掷骰子）
    is_explore = random.random() < explore_rate
    strategy = "exploit"
    chosen: dict | None = None

    if is_explore:
        # 从「合格池且没吃过」里随机，而不是固定取最高分；硬忌口在 filter_dishes 已剔除
        fresh = qualified_fresh
        if fresh:
            chosen = random.choice(fresh)
            strategy = "explore"

    # 4. 没探索或探索失败（都吃过了）→ 利用分支
    #    dish/debug 旧契约仍保留最高分同分随机（界面展示用 top/explore 合格池随机结果）
    #    最高分同分档必然在合格池内（qualified 非空），因此这条分支一定能选出菜
    if chosen is None:
        best = max(s["score"] for s in scored)
        top = [s for s in scored if s["score"] == best]
        chosen = random.choice(top)

    # 5. 返回（dish/strategy 保留旧契约；top/explore 是 3+1 的增量字段）
    return {
        "dish": chosen["dish"],
        "reason": build_reason(chosen["hits"], strategy),
        "source": "rule",
        "strategy": strategy,
        "debug": {"score": chosen["score"], "hits": chosen["hits"]},
        "top": top3,
        "explore": explore_entry,
    }
