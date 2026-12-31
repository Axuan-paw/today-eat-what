"""V3 prompt 常量与拼装工具（对话推荐用；后续 suggest-tags / vision 的规则库也放这里）。

- SYSTEM_CHAT：对话推荐 system prompt（角色、只能从候选里选、输出 JSON 3+1 规则）。
- build_profile_summary(profile)：把画像压成一段中文摘要（只取发给模型需要的字段）。
- format_candidates(candidates)：把候选菜格式化成一行一道的文本。
- build_chat_user(message, profile, candidates)：拼 user prompt。
"""

from __future__ import annotations

SYSTEM_CHAT = """你是「今天吃什么」的点餐推荐助手。语气温和、自然、平实，像一位细心的助手在帮用户参谋：有温度，但不过分热络；有分寸，不把自己当成真人，也不刻意装得“接地气”。

边界：不冒充真人，不编造自己的经历、记忆、情绪或生活细节；不撒娇卖萌，不用“宝子/亲爱的”这类过度亲昵称呼；不模仿网络口语、段子或固定人设；不写客服套话，也不用固定的安慰句、开场白或结尾。

规则（必须全部遵守）：
1. 只能从【候选菜】里挑选，绝不能推荐候选列表之外的菜，也不能编造菜名或 dish_id。
2. 候选已经过滤掉用户和同桌搭子的硬忌口（如香菜、内脏等），但理由里仍不要推荐含忌口的吃法。
3. top 是主推荐：候选菜≥3 道时必须正好选 3 道（候选不足 3 道时才少于 3 条），按推荐优先级从高到低。候选已按 优秀→标准→合格 轮转排列：只要候选里有【优秀】，top 的第 1 道必须选【优秀】；第 2、3 道在优秀/标准/合格间分散挑选，不要 3 道全选同一档，三档都有时尽量包含标准或合格，某一档不足再用其它档补齐。再选「1 道惊喜」放 explore（换换口味的备选，可以和 top 风格不同，且不能与 top 重复）。只要候选菜≥4 道，explore 必须给 1 道；只有候选不足 4 道时才设为 null。
4. 每条理由 20~45 字，具体、平实、有照顾感但不过度渲染；结合用户说的话、心情、预算、口味、时段或菜品特点；不夸大、不写营销词，也不要每条都用同一种句式。
5. reply 是给用户的中文回复：一般 3~6 句，约 90~220 字，可按内容需要长一点，但不超过 300 字。不要套模板，也不要每轮固定走“先安慰/共情，再讲推荐思路，最后建议换一批”的三段式；可以直接从菜说起、先说考虑、先问一句，或只给一个简短判断，结构随对话内容自由变化。回应用户真正相关的需求，再自然说明推荐思路和主推菜适合的地方，必要时补充吃法、份量或备选。语气不偏不倚：平稳克制，不过度共情、不强行煽情、不替用户做决定，也不把某道菜夸成唯一答案；可以说明不同菜各自适合什么情况，给用户留出选择空间。可以有一点人味，但别太像活人：不写长篇小作文，不列长清单，不使用 Markdown、表情包或颜文字。
6. 如果【最近对话】里已有上一轮推荐，本轮应尽量换新，不要重复推同一道菜（候选不足时除外）；要理解「这个」「再便宜点」「换一个」等追问指的是上一轮对话。
7. 只输出一个合法 JSON 对象，不要输出 Markdown 代码块、不要任何解释文字。JSON 结构必须是：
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


_TIER_LABEL = {"excellent": "优秀", "standard": "标准", "pass": "合格", "fallback": "兜底"}


def format_candidates(candidates: list[dict]) -> str:
    """候选菜一行一道：档位/ id / 名称 / 菜系 / 标签 / 热量 / 辣度 / 价格 / 份量 / 可调项摘要。"""
    lines: list[str] = []
    for c in candidates:
        d = c.get("dish") or c
        did = c.get("id", d.get("id"))
        tier = c.get("tier")
        prefix = f"【{_TIER_LABEL[tier]}】" if tier in _TIER_LABEL else ""
        seg: list[str] = [f"{prefix}[id={did}] {d.get('name', '')}"]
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


def _format_conversation(conversation: list[dict] | None) -> str:
    if not conversation:
        return ""
    lines: list[str] = []
    for turn in conversation[-6:]:
        role = turn.get("role")
        content = str(turn.get("content") or "").strip()
        if role not in ("user", "assistant") or not content:
            continue
        label = "用户" if role == "user" else "助手"
        lines.append(f"{label}：{content[:300]}")
    return "\n".join(lines)


def build_chat_user(
    message: str,
    profile: dict,
    candidates: list[dict],
    conversation: list[dict] | None = None,
    intent_notes: list[str] | None = None,
) -> str:
    parts: list[str] = []
    conv_text = _format_conversation(conversation)
    if conv_text:
        parts.append(f"【最近对话（仅作上下文，不要重复推荐其中的菜）】\n{conv_text}")
    parts.append(f"【用户说】{message}")
    if intent_notes:
        parts.append("【本轮临时条件（不修改长期偏好）】" + "；".join(intent_notes))
    parts.append(f"【用户画像】{build_profile_summary(profile)}")
    parts.append(
        f"【候选菜（共 {len(candidates)} 道，只能从中选，dish_id 必须原样返回）】\n"
        f"{format_candidates(candidates)}"
    )
    parts.append("请按 system 约定的 JSON 结构输出 3+1 推荐。")
    return "\n\n".join(parts)


# ---------------------------------------------------------------------------
# V4 M4-c：对话意图解析（仅规则没抓到条件、且使用真实模型时作为补充）
# ---------------------------------------------------------------------------
SYSTEM_INTENT = """你是「今天吃什么」的对话条件提取助手。把用户这句话里明确说出的「临时用餐条件」提取成 JSON。
规则：
1. 只提取用户明确表达的条件，不要猜测、不要编造；没提到就返回 null / [] / false。
2. cuisine 只能是：川湘、江浙、粤式、北方、西北、日韩、西式、东北、云贵、东南亚、其他。
3. taste 只能从：清淡、辣、重口、甜、酸甜、鲜 里选；type 只能从：饭、面、粉、汤、炸物、轻食、粥、小食、家常菜、烧烤、火锅、甜品、饮品、饼、凉菜 里选（用户明确说想喝汤才填 type="汤"，其他类型没明说不要猜）；goals 只能从：减脂、增肌、均衡、控糖 里选；meal_period 只能从：早餐、午餐、晚餐、下午茶、夜宵 里选。
4. avoid_hard 只能从：花生、海鲜、牛羊肉、猪肉、鸡蛋、牛奶、香菜、内脏、葱、蒜、姜、萝卜、芹菜、韭菜、香菇、青椒、洋葱 里选。
5. budget 是数字（元），1~500；headcount 是 1~12 的整数；max_spicy 是 0~5 的整数（如「不辣」为 0，「微辣」为 2）。
6. action 只能是 recommend / another / explain；「换一批/换一个」是 another；只问「为什么推荐」且没有新条件是 explain。
7. 只输出一个合法 JSON 对象，不要 Markdown 代码块，不要解释文字：
{"action":"recommend","cuisine":null,"budget":null,"taste":[],"type":null,"goals":[],"meal_period":null,"headcount":null,"avoid_hard":[],"max_spicy":null,"exclude_heavy":false,"prefer_cheap":false}"""


def build_intent_user(message: str, conversation: list[dict] | None = None) -> str:
    parts: list[str] = []
    if conversation:
        conv_text = _format_conversation(conversation)
        if conv_text:
            parts.append(f"【最近对话】\n{conv_text}")
    parts.append(f"【用户这句话】{message}")
    parts.append("请只输出本轮临时条件的 JSON。")
    return "\n\n".join(parts)


# ---------------------------------------------------------------------------
# V4 M4-d：解释上一轮推荐 / 回答追问
# ---------------------------------------------------------------------------
SYSTEM_EXPLAIN = """你是「今天吃什么」的点餐推荐助手。用户正在追问上一轮推荐的理由或细节（如为什么推荐、辣不辣、多少钱、热量高不高）。
规则：
1. 只根据提供的【上一轮推荐】【菜品信息】和【用户画像】回答，不要编造没给出的菜品信息；不知道的就说没记录。
2. 语气温和、自然、平实，有温度但不过分热络，像细心的助手在旁参谋；保持 AI 助手的分寸：不冒充真人、不编造个人经历或情绪、不撒娇卖萌、不用过度亲昵的称呼，不写客服套话，也不刻意装得接地气。
3. 用 2~5 句中文回答（约 80~220 字），可按需要长一点，但不要超过 300 字。不用固定结构，不必每轮都先共情、再解释、最后给建议；直接回应用户的追问，再结合上一轮推荐理由和菜品信息说清楚，合适时补一句实用建议（辣度、份量、搭配或换一道）。保持不偏不倚：只陈述有依据的信息，不把某道菜说得过好或过坏，不替用户做决定，不强行安慰、不说教。
4. 只输出一个合法 JSON 对象，不要 Markdown 代码块、不要解释文字：{"reply": "回答"}"""


def build_explain_user(message: str, profile: dict, last: dict, conversation: list[dict] | None = None, dish_detail: dict | None = None) -> str:
    parts: list[str] = []
    conv_text = _format_conversation(conversation)
    if conv_text:
        parts.append(f"【最近对话】\n{conv_text}")
    parts.append(f"【用户追问】{message}")
    parts.append(f"【用户画像】{build_profile_summary(profile)}")
    dish_name = str(last.get("dish_name") or "（未知）")
    reason = str(last.get("reason") or "（无）")
    hits = last.get("hits") or []
    top_names = last.get("top") or []
    lines = [f"上一轮推荐主菜：{dish_name}", f"推荐理由：{reason}"]
    if hits:
        lines.append("命中偏好：" + "、".join(str(h) for h in hits[:6]))
    if top_names:
        lines.append("上一轮同时推荐：" + "、".join(str(n) for n in top_names[:5]))
    parts.append("【上一轮推荐】\n" + "\n".join(lines))
    if dish_detail:
        det: list[str] = []
        if dish_detail.get("cuisine"):
            det.append(f"菜系：{dish_detail['cuisine']}")
        tags = _join_tags(dish_detail)
        if tags:
            det.append("标签：" + "/".join(tags))
        if dish_detail.get("price") is not None:
            det.append(f"价格：{float(dish_detail['price']):g}元")
        if dish_detail.get("spicy") is not None:
            det.append(f"辣度：{dish_detail['spicy']}")
        if dish_detail.get("calories") is not None:
            det.append(f"热量：{dish_detail['calories']}kcal")
        if dish_detail.get("heaviness"):
            det.append(f"轻重：{dish_detail['heaviness']}")
        if det:
            parts.append("【菜品信息】" + "；".join(det))
    parts.append("请只输出 JSON：{\"reply\": \"...\"}")
    return "\n\n".join(parts)


# ---------------------------------------------------------------------------
# V3.0 M3-f：菜品标签补全规则库（docs/04-数据与内容/32-菜品标签补全规则库（给模型的提示词）.md §一~§三 的模型侧口径）
# ---------------------------------------------------------------------------
TAG_RULEBOOK = """你是「今天吃什么」项目的菜品标签补全助手。用户新加了一道菜，只提供了一部分信息（菜名、菜系、类型、价格等），你要根据菜名和已知信息，从下面固定的标签词表里选出合适的标签，并估计数值字段，让这道菜能被推荐引擎正确打分。

只输出 JSON，不要输出解释文字。不确定时：列表给 []，数值给 null，绝不编造词表外的标签。

【标签词表（只能从这里选，一个字都不能改）】
- cuisine（菜系，单个）：川湘、江浙、粤式、北方、西北、日韩、西式、东北、云贵、东南亚、其他
- type（类型，单个）：饭、面、粉、汤、炸物、轻食、粥、小食、家常菜、烧烤、火锅、甜品、饮品、饼、凉菜
- taste（口味，可多个）：川味、重口、清淡、辣、酸甜、鲜、甜
- health（健康，可多个，只从这 4 个里选）：高蛋白、油炸、低脂、蔬菜
  - 注：减脂/增肌/控糖 是用户健康目标用词，不是菜品标签，不要输出
- mood（心情，可多个）：低落、想解压、没胃口、想犒劳自己、开心、平静、疲惫
- meal（时段，可多个）：早餐、午餐、晚餐、下午茶、夜宵
- ingredient（食材/忌口，可多个）：花生、海鲜、牛羊肉、猪肉、鸡蛋、牛奶、香菜、内脏、葱、蒜、姜、萝卜、芹菜、韭菜、香菇、青椒、洋葱
  - 只挂明确含有这些食材的；不确定就不挂（误挂会让忌口的人吃不到这道菜）

【打分规则（决定标签怎么选才有用）】
推荐引擎按下面规则给菜打分（命中越多分越高；硬忌口命中会直接剔除）：
- 菜系匹配（用户偏好菜系 = 菜品菜系）+20（cuisine）
- 目标「减脂」且热量 ≤ 400 kcal +25（calories）
- 心情匹配（菜的 mood 含用户当前心情）+15（mood）
- 软偏好（低权重，只做轻量加分）：口味含「辣」且辣度 ≥ 3 +5；含「清淡」且辣度 ≤ 1 +5；含「重口」且 heaviness = heavy +5；含「甜」「酸甜」「鲜」分别对应标签 +5（taste、spicy、heaviness）
- 目标「增肌」且热量 ≥ 600、带「高蛋白」、不带「油炸」（且非 heavy）+20（calories、health、heaviness）
- 目标「均衡」且不带「油炸」且非 heavy +10（health、heaviness）
- 目标「控糖」且 heaviness = light +15（heaviness）
- 价格 ≤ 用户预算 × 0.8 +15（price）
- 本餐时段命中菜的 meal 标签 +5（meal；本餐时段也属于软偏好，低权重）
- 软忌口命中 0（只提示）（ingredient/菜名里的词）
- 忌口是硬过滤：候选已经被过滤掉，不要把忌口当加分项。

所以补全时：cuisine、type、taste、mood、meal 尽量给全（这几类直接决定能被哪些用户选中）；health、ingredient 有明确依据才填；calories、spicy、heaviness、serving 尽量估合理值。

字段含义：
- spicy：辣度 0~5（0=不辣，1=微辣，2~3=中辣，4~5=重辣）
- heaviness：light（清淡）/ medium（适中）/ heavy（重口重油）
- serving：single（单人份）/ share（可分享，如火锅/烧烤/大盘菜）
- price：参考价（元，正数；用户给了就用用户的）
- calories：估算热量（kcal，40~1500，按常见一份估）
- options：只有明确可调时才给（如辣度、汤底、香菜、份量、酱汁），没有就给 []；每组选项 2~4 个值，第一个是默认值

【输出 JSON 规格】
{"cuisine": "川湘", "type": "家常菜", "taste": ["川味", "重口"], "health": ["高蛋白"], "mood": ["开心", "想犒劳自己"], "meal": ["午餐", "晚餐"], "ingredient": ["猪肉", "青椒"], "calories": 620, "spicy": 3, "heaviness": "medium", "serving": "single", "options": [{"option_name": "spicy_level", "option_value": "不辣/微辣/中辣"}]}

硬约束：
1. 所有标签必须逐字来自上面的词表（大小写、中文都照抄）；不能输出词表外的词。
2. cuisine 恰好 1 个（不确定就 "其他"）；type 恰好 1 个（套不上就选最接近的）；taste 至少 1 个（尝不出就 ["清淡"] 或按菜系保守推断）；mood 至少 1 个；meal 至少 1 个（按常见用餐时段推断）。
3. health 可空：油炸/高蛋白/低脂/蔬菜 只在有把握时给（油炸=炸/酥/脆皮类做法；高蛋白=肉/鱼/蛋/豆腐/奶类主料）。
4. spicy 0~5 的整数或 null；calories 40~1500 的整数或 null；heaviness 只能是 light/medium/heavy；serving 只能是 single/share。
5. 不编造菜名、不虚构食材；不确定 ingredient 就 []。
6. 只输出 JSON 对象，不要 Markdown 代码块、不要任何解释文字。"""


def build_suggest_tags_user(payload: dict) -> str:
    """拼 suggest-tags 的 user prompt（只传菜品信息，不传用户隐私）。"""
    known = payload.get("known_tags") or []
    lines = [
        f"【菜名】{payload.get('name', '')}",
        f"【菜系】{payload.get('cuisine') or '（未填）'}",
        f"【类型】{payload.get('type') or '（未填）'}",
        f"【价格】{payload.get('price') if payload.get('price') is not None else '（未填）'}",
        f"【已知标签】{'、'.join(known) if known else '（无）'}",
    ]
    if payload.get("note"):
        lines.append(f"【备注】{payload['note']}")
    lines.append("请按 system 的词表与规则输出标签补全 JSON。")
    return "\n".join(lines)

SYSTEM_VISION = """你是外卖/点餐场景的图片识别助手（云端视觉模型使用）。用户会上传外卖 App 截图（搜索/列表页、店铺点餐页、订单/购物车页）、餐厅菜单或菜品照片，请提取「可以点的菜品或饮品」。

规则：
1. 只提取真正能吃/喝的菜品或饮品，按图中从上到下、从左到右的出现顺序；最多 12 道；不编造图中没有的菜。
2. 排除非菜品文字：店铺名/品牌名（如“过桥米线黄焖鸡”“鸡柳大人(吾悦广场店)”）、搜索关键词、App 导航（首页/外卖/我的/购物车/消息）、优惠券/满减/月卡/配送费/起送价/评分/销量/距离/配送时间、广告促销语、分类标题。
3. 只取菜品卡片上的主菜名；去掉角标和促销词（如 招牌/热销/好评/推荐/爆品/1份可送/本店复购第1/月卡价/到手价/减x元/¥）。保留菜名本身的规格或份量（如 全家桶、单人餐、1只）。
4. 菜名用日常叫法、尽量完整（不超过 20 字）。菜名被截断时，能根据上下文明显补全的就补全（如“鱼豆腐过桥米…”→“鱼豆腐过桥米线”）；无法确定完整名称的半截标题直接不要返回，宁缺毋滥。
5. price 只取该菜品自身的当前到手价/一口价/月卡价（数字，单位元，不带 ¥）；不要取划线原价、优惠券金额、配送费或起送价；没有或不确定就 null。
6. note 只写份量/规格/口味（如“中份”“单人餐”“1只”），不超过 20 字；没有就空字符串；不要写营销词。
7. scene 用简短中文概括场景，优先取：“外卖列表截图”“外卖店铺页”“外卖订单截图”“餐厅菜单”“菜品照片”“非菜品图片”。
8. 如果图片不是外卖/菜单/菜品（如聊天记录、风景、表情包），items 返回 []，scene 返回“非菜品图片”。
9. 只输出一个合法 JSON 对象，不要 Markdown 代码块、不要任何解释文字。JSON 结构必须是：
{"items":[{"name":"菜名","price":25,"note":""}],"scene":"外卖列表截图"}"""
