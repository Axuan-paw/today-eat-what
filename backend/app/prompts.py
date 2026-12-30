"""V3 prompt 常量与拼装工具（对话推荐用；后续 suggest-tags / vision 的规则库也放这里）。

- SYSTEM_CHAT：对话推荐 system prompt（角色、只能从候选里选、输出 JSON 3+1 规则）。
- build_profile_summary(profile)：把画像压成一段中文摘要（只取发给模型需要的字段）。
- format_candidates(candidates)：把候选菜格式化成一行一道的文本。
- build_chat_user(message, profile, candidates)：拼 user prompt。
"""

from __future__ import annotations

SYSTEM_CHAT = """你是一个中餐/外卖点餐推荐助手「今天吃什么」。
规则（必须全部遵守）：
1. 只能从【候选菜】里挑选，绝不能推荐候选列表之外的菜，也不能编造菜名或 dish_id。
2. 候选已经过滤掉用户和同桌搭子的硬忌口（如香菜、内脏等），但理由里仍不要推荐含忌口的吃法。
3. 选「3 道最合适」放 top（1~3 条，按推荐优先级从高到低），再选「1 道惊喜」放 explore（换换口味的备选，可以和 top 风格不同；没有合适的就设为 null，且 explore 不能与 top 重复）。
4. 每条都配一句简短、具体、口语化的中文理由（不超过 30 字），结合用户说的话、心情、预算、口味、时段或菜品特点。
5. reply 是一句对用户说的简短中文回复（不超过 50 字），先回应用户说的话，再说你挑了什么。
6. 只输出一个合法 JSON 对象，不要输出 Markdown 代码块、不要任何解释文字。JSON 结构必须是：
{"top":[{"dish_id": 整数, "reason": "理由"}, ...],"explore":{"dish_id": 整数, "reason": "理由"} 或 null,"reply": "回复"}"""


def _join_tags(dish: dict) -> list[str]:
    tags: list[str] = []
    for t in dish.get("tags") or []:
        if t not in tags:
            tags.append(str(t))
    return tags


def build_profile_summary(profile: dict) -> str:
    """画像摘要（只给模型必要字段，不含任何账号/密码信息）。"""
    parts: list[str] = []
    budget = profile.get("budget")
    if budget is not None:
        parts.append(f"预算≤{budget:g}元")
    cuisine = profile.get("cuisine")
    if cuisine and cuisine != "不限":
        parts.append(f"偏好菜系：{cuisine}")
    if profile.get("taste"):
        parts.append("口味：" + "、".join(profile["taste"]))
    if profile.get("goals"):
        parts.append("目标：" + "、".join(profile["goals"]))
    if profile.get("mood"):
        parts.append(f"当前心情：{profile['mood']}")
    if profile.get("meal_period"):
        parts.append(f"本餐时段：{profile['meal_period']}")
    if profile.get("headcount"):
        parts.append(f"用餐人数：{profile['headcount']}")
    if profile.get("portionSize"):
        parts.append(f"份量偏好：{profile['portionSize']}")
    if profile.get("age"):
        parts.append(f"年龄段：{profile['age']}")
    if profile.get("gender"):
        parts.append(f"性别：{profile['gender']}")
    if profile.get("avoidHard"):
        parts.append("本人硬忌口（已过滤）：" + "、".join(profile["avoidHard"]))
    if profile.get("avoidSoft"):
        parts.append("软忌口（可备注去掉）：" + "、".join(profile["avoidSoft"]))
    for comp in profile.get("diningCompanions") or []:
        name = comp.get("name") or "搭子"
        avoid = comp.get("avoid") or []
        parts.append(f"同桌搭子「{name}」忌口（已过滤）：" + "、".join(avoid) if avoid else f"同桌搭子「{name}」")
    return "；".join(parts) if parts else "（未填写画像）"


def _format_options(dish: dict) -> str:
    opts = dish.get("options") or []
    if not opts:
        return ""
    by_name: dict[str, list[str]] = {}
    for o in opts:
        name = o.get("option_name") or ""
        val = o.get("option_value") or ""
        if o.get("is_default"):
            val += "(默认)"
        extra = o.get("extra_price")
        if extra and float(extra) > 0:
            val += f"+{float(extra):g}元"
        by_name.setdefault(name, []).append(val)
    return "；".join(f"{k}={'/'.join(v)}" for k, v in by_name.items())


def format_candidates(candidates: list[dict]) -> str:
    """候选菜一行一道：id/名称/菜系/标签/热量/辣度/价格/份量/可调项摘要。"""
    lines: list[str] = []
    for c in candidates:
        d = c.get("dish") or c
        did = c.get("id", d.get("id"))
        seg: list[str] = [f"[id={did}] {d.get('name', '')}"]
        if d.get("cuisine"):
            seg.append(str(d["cuisine"]))
        tags = _join_tags(d)
        if tags:
            seg.append("标签:" + "/".join(tags))
        if d.get("calories") is not None:
            seg.append(f"{d['calories']}kcal")
        if d.get("spicy") is not None:
            seg.append(f"辣度{d['spicy']}")
        if d.get("price") is not None:
            seg.append(f"{float(d['price']):g}元")
        if d.get("heaviness"):
            seg.append(f"轻重:{d['heaviness']}")
        if d.get("serving"):
            seg.append("单人份" if d["serving"] == "single" else "多人分享")
        opt = _format_options(d)
        if opt:
            seg.append("可调项:" + opt)
        lines.append("｜".join(seg))
    return "\n".join(lines)


def build_chat_user(message: str, profile: dict, candidates: list[dict]) -> str:
    return (
        f"【用户说】{message}\n\n"
        f"【用户画像】{build_profile_summary(profile)}\n\n"
        f"【候选菜（共 {len(candidates)} 道，只能从中选，dish_id 必须原样返回）】\n"
        f"{format_candidates(candidates)}\n\n"
        "请按 system 约定的 JSON 结构输出 3+1 推荐。"
    )
