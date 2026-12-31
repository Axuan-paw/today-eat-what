"""V4 对话意图解析（M4-c）。

职责：把用户这一轮说的话解析成「临时条件」，不改长期画像。
- parse_intent：纯规则解析（零依赖、确定性、离线可用），覆盖预算/菜系/口味/目标/时段/人数/忌口/换一批/问理由。
- merge_llm_intent：校验模型返回的意图 JSON，并只补规则没抓到的字段；模型乱答不会覆盖规则结果。
- apply_to_profile / build_pool：把临时条件合并成「本次请求画像」，过滤候选；无结果时按 严格限制→预算→菜系→兜底 逐步放宽，并返回放宽说明。
"""

from __future__ import annotations

import copy
import re
from datetime import datetime

CUISINES = ["川湘", "江浙", "粤式", "北方", "西北", "日韩", "西式", "东北", "云贵", "东南亚", "其他"]
TASTES = ["清淡", "辣", "重口", "甜", "酸甜", "鲜"]
TYPES = ["饭", "面", "粉", "汤", "炸物", "轻食", "粥", "小食", "家常菜", "烧烤", "火锅", "甜品", "饮品", "饼", "凉菜"]
GOALS = ["减脂", "增肌", "均衡", "控糖"]
MEALS = ["早餐", "午餐", "晚餐", "下午茶", "夜宵"]
INGREDIENTS = [
    "花生", "海鲜", "牛羊肉", "猪肉", "鸡蛋", "牛奶", "香菜", "内脏", "葱", "蒜", "姜",
    "萝卜", "芹菜", "韭菜", "香菇", "青椒", "洋葱",
]

_CUISINE_ALIASES = [
    ("川湘", ("川湘", "川菜", "湘菜", "四川菜", "湖南菜", "麻辣烫")),
    ("江浙", ("江浙", "江浙菜", "上海菜", "浙江菜", "江苏菜", "杭帮菜")),
    ("粤式", ("粤式", "粤菜", "广东菜", "港式", "广式")),
    ("北方", ("北方菜", "北方面食", "面食")),
    ("西北", ("西北菜", "西北", "兰州拉面", "新疆菜")),
    ("日韩", ("日韩", "日料", "日本菜", "韩餐", "韩国菜", "寿司", "日式", "韩式")),
    ("西式", ("西式", "西餐", "汉堡", "披萨", "意面")),
    ("东北", ("东北菜", "东北")),
    ("云贵", ("云贵", "云南菜", "贵州菜", "米线")),
    ("东南亚", ("东南亚", "泰餐", "泰国菜", "越南菜")),
]

_CN_NUMS = {"一": 1, "二": 2, "两": 2, "三": 3, "四": 4, "五": 5, "六": 6, "七": 7, "八": 8, "九": 9, "十": 10}


def empty_intent() -> dict:
    return {
        "action": "recommend",
        "cuisine": None,
        "budget": None,
        "taste": [],
        "type": None,
        "goals": [],
        "meal_period": None,
        "headcount": None,
        "avoid_hard": [],
        "max_spicy": None,
        "exclude_heavy": False,
        "prefer_cheap": False,
        "has_constraint": False,
    }


def _dedupe(items: list) -> list:
    out: list = []
    for x in items:
        if x not in out:
            out.append(x)
    return out


def meal_period_for_clock(hour: int, minute: int = 0) -> str:
    """按本机时钟推断本餐时段（不联网校时；用户明确设置/本轮明说时优先）。"""
    mins = int(hour) * 60 + int(minute)
    if 5 * 60 <= mins < 10 * 60:
        return "早餐"
    if 10 * 60 <= mins < 14 * 60 + 30:
        return "午餐"
    if 14 * 60 + 30 <= mins < 17 * 60:
        return "下午茶"
    if 17 * 60 <= mins < 21 * 60:
        return "晚餐"
    return "夜宵"


def parse_local_clock(opts: dict | None) -> dict:
    """读取前端传来的本机时间 HH:MM；缺失/非法时回退服务器本机时间。

    返回 {time, meal_period, source}；source=browser 表示浏览器本机时间，server 表示服务器时间。
    """
    opts = opts if isinstance(opts, dict) else {}
    raw = opts.get("localClock") or opts.get("local_clock") or opts.get("clientClock")
    if isinstance(raw, dict):
        raw = raw.get("time")
    hour = minute = None
    source = "browser"
    if isinstance(raw, str):
        m = re.fullmatch(r"\s*([01]?\d|2[0-3]):([0-5]\d)\s*", raw)
        if m:
            hour, minute = int(m.group(1)), int(m.group(2))
    if hour is None or minute is None:
        now = datetime.now()
        hour, minute = now.hour, now.minute
        source = "server"
    return {
        "time": f"{hour:02d}:{minute:02d}",
        "meal_period": meal_period_for_clock(hour, minute),
        "source": source,
    }


def parse_intent(message: str | None) -> dict:
    """规则解析用户消息里的临时条件（不读写数据库）。"""
    msg = (message or "").strip()
    out = empty_intent()
    if not msg:
        return out

    # --- 动作：换一批 / 问理由 ---
    if re.search(r"换一批|换一个|换一道|再换|换换|重新推荐|再来一批|还有别的|还有没有别的|不要这些|换个别的", msg):
        out["action"] = "another"

    # 追问上一轮菜品（「辣不辣 / 油不油 / 几个人吃 / 多少钱」）：先剥掉问句词，
    # 避免把「辣不辣」里的「不辣」误判成忌辣、「几个人吃」误判成 4 人聚餐。
    dish_question = bool(re.search(
        r"为什么|为啥|解释|理由是什么|什么理由|依据是什么|辣不辣|辣吗|不辣吗|油不油|油腻吗|"
        r"甜不甜|咸不咸|几个人吃|够吃吗|够吃|多少钱|价格多少|热量|卡路里|份量|好吃吗|怎么样",
        msg,
    ))
    parse_text = msg
    if dish_question:
        parse_text = re.sub(
            r"为什么|为啥|解释|理由是什么|什么理由|依据是什么|辣不辣|辣吗|不辣吗|油不油|油腻吗|"
            r"甜不甜|咸不咸|几个人吃|够吃吗|够吃|多少钱|价格多少|热量|卡路里|份量|好吃吗|怎么样",
            " ", msg,
        )
        # 纯追问上一轮菜品（没提新条件）直接走解释：
        # 否则菜名里的「辣/清淡」（如“为什么推荐辣椒炒蛋”）会被当成新的口味条件而误触发重新推荐。
        new_condition = re.search(
            r"想吃|想喝|来点|来份|要辣|要清淡|少辣|少油|清淡点|辣一点|辣点|偏辣|偏清淡|"
            r"甜的|甜口|酸甜|甜食|鲜味|汤类|想喝.*汤|"
            r"预算|不超过|最多|控制在|以内|以下|左右|换成|换个|换一|重新推荐|不要|不吃|忌口|"
            r"便宜点|便宜一点|实惠|省钱|减脂|减肥|低卡|增肌|高蛋白|控糖|低糖|"
            r"早餐|午餐|晚餐|夜宵|下午茶|聚餐|\d+\s*个人|[一二两三四五六七八九十]\s*个人",
            msg,
        )
        if not new_condition:
            out["action"] = "explain"
            out["has_constraint"] = False
            return out

    # --- 菜系 ---
    for cuisine, words in _CUISINE_ALIASES:
        if any(w in msg for w in words):
            out["cuisine"] = cuisine
            break

    # --- 预算 ---
    m = re.search(r"(?:预算|不超过|最多|控制在|控制到)\s*(\d{1,4})\s*(?:元|块|块钱)?", msg)
    if not m:
        m = re.search(r"(\d{1,4})\s*(?:元|块|块钱)?\s*(?:以内|以下|左右|之内)", msg)
    if m:
        try:
            b = float(m.group(1))
            if 1 <= b <= 500:
                out["budget"] = b
        except ValueError:
            pass
    if re.search(r"便宜点|便宜一点|实惠点|实惠一点|省钱|不要太贵|别太贵|贵了", msg):
        out["prefer_cheap"] = True

    # --- 口味：先识别否定，再识别肯定，避免「不吃辣」被当成「想吃辣」 ---
    neg_spicy = bool(re.search(
        r"不要吃辣|别吃辣|不要放辣|别放辣|不放辣椒|不要辣椒|不吃辣|不要辣|不能吃辣|别辣|不辣|免辣|"
        r"不放辣|不想吃辣|不爱吃辣|不想吃辣的",
        parse_text,
    ))
    mild_spicy = bool(re.search(
        r"不要太辣|不要那么辣|别太辣|不能太辣|别太辛辣|少放点辣|少放辣|少一点辣|少辣|微辣|稍微辣|一点点辣",
        parse_text,
    ))
    light = bool(re.search(
        r"清淡|少油|不油腻|爽口|清口|养胃|胃不舒服|不重口|别太重口|不重油|少重油|"
        r"不想吃太油|不要太油|别太油|不能太油|太油了",
        parse_text,
    ))
    cleaned = parse_text
    for phrase in (
        "不想吃辣", "不爱吃辣", "不要吃辣", "别吃辣", "不要放辣", "别放辣", "不放辣椒", "不要辣椒",
        "不吃辣", "不要辣", "不能吃辣", "别辣", "不辣", "免辣", "不放辣", "不想吃辣的",
        "不要太辣", "不要那么辣", "别太辣", "不能太辣", "别太辛辣", "少放点辣", "少放辣", "少一点辣",
        "少辣", "微辣", "稍微辣", "一点点辣",
        "清淡", "不油腻", "少油", "爽口", "清口", "不重口", "别太重口", "不重油", "少重油",
        "不想吃太油", "不要太油", "别太油", "不能太油", "太油了",
    ):
        cleaned = cleaned.replace(phrase, " ")
    if neg_spicy:
        out["max_spicy"] = 0
        out["taste"] = _dedupe(out["taste"] + ["清淡"])
    elif mild_spicy:
        out["max_spicy"] = 2
    elif light:
        out["max_spicy"] = 1
        out["taste"] = _dedupe(out["taste"] + ["清淡"])
    if light or neg_spicy:
        out["exclude_heavy"] = True
    if "辣" in cleaned:
        out["taste"] = _dedupe(out["taste"] + ["辣"])
    if re.search(r"重口|过瘾|重油|香辣过瘾", cleaned):
        out["taste"] = _dedupe(out["taste"] + ["重口"])

    # V4.5：甜 / 酸甜 / 鲜与「汤」类型——临时想吃，不写回长期口味画像。
    # 先判「酸甜」，避免「酸甜」被同时拆成「甜」；「鲜」避免误伤「海鲜/新鲜」。
    if re.search(r"酸甜|糖醋|酸酸甜甜", parse_text):
        out["taste"] = _dedupe(out["taste"] + ["酸甜"])
    elif re.search(r"想吃甜|来点甜|吃点甜|甜的|甜口|甜品|甜食|想喝甜|吃甜的|要甜|偏甜", parse_text):
        out["taste"] = _dedupe(out["taste"] + ["甜"])
    if re.search(r"想吃鲜|来点鲜|鲜味的|鲜口|偏鲜|吃鲜", parse_text):
        out["taste"] = _dedupe(out["taste"] + ["鲜"])

    # 汤是菜品 type 标签，不是 taste；排除「汤面/汤粉/汤包/汤圆」等主食/点心误判。
    soup_wanted = bool(re.search(
        r"(?:想喝|要喝|喝点|喝碗|来碗|来点|来份|吃|要|整点|整碗|喝)[^，。,.!?！？]{0,3}汤(?!面|粉|包|圆)", parse_text
    )) or bool(re.search(r"汤(?:类|的)(?!面|粉|包|圆)", parse_text))
    if soup_wanted:
        out["type"] = "汤"

    # --- 健康目标 ---
    if re.search(r"减脂|减肥|低卡|低热量|瘦身|掉秤", msg):
        out["goals"].append("减脂")
    if re.search(r"增肌|高蛋白|健身|长肌肉|练肌肉", msg):
        out["goals"].append("增肌")
    if re.search(r"控糖|低糖|血糖|无糖", msg):
        out["goals"].append("控糖")
    if re.search(r"均衡|营养均衡|健康点|健康一点", msg):
        out["goals"].append("均衡")
    out["goals"] = _dedupe(out["goals"])

    # --- 时段 ---
    meal_map = [
        ("早餐", r"早餐|早饭|早上吃"),
        ("午餐", r"午餐|午饭|中午吃"),
        ("晚餐", r"晚餐|晚饭|今晚吃|晚上吃"),
        ("下午茶", r"下午茶|下午吃"),
        ("夜宵", r"夜宵|宵夜|半夜吃"),
    ]
    for meal, pat in meal_map:
        if re.search(pat, msg):
            out["meal_period"] = meal
            break

    # --- 人数 ---
    m = re.search(r"([一二两三四五六七八九十]|\d{1,2})\s*(?:个)?人", parse_text)
    if m:
        token = m.group(1)
        n = int(token) if token.isdigit() else _CN_NUMS.get(token)
        if n and 1 <= n <= 12:
            out["headcount"] = n
    elif re.search(r"一个人|单人|自己吃|就我", parse_text):
        out["headcount"] = 1
    elif re.search(r"聚餐|几个人|大家一起", parse_text):
        out["headcount"] = 4

    # --- 忌口：只收词表内食材；「不吃辣」不在这里处理 ---
    for m in re.finditer(r"(?:不想吃|不爱吃|不能碰|不要吃|不吃|不要|不能吃|忌口|别放|不要放)\s*([^，。,.!?！？；;\s]{1,12})", msg):
        chunk = m.group(1)
        # 先匹配长词并移除，避免「洋葱」误判成「葱」、「牛羊肉」再判成「羊肉」
        for ing in sorted(INGREDIENTS, key=len, reverse=True):
            if ing in chunk:
                if ing not in out["avoid_hard"]:
                    out["avoid_hard"].append(ing)
                chunk = chunk.replace(ing, " ")

    # --- 问理由（没有新条件时走解释分支） ---
    has_any = bool(
        out["cuisine"] or out["budget"] is not None or out["taste"] or out["type"] or out["goals"]
        or out["meal_period"] or out["headcount"] is not None or out["avoid_hard"]
        or out["max_spicy"] is not None or out["exclude_heavy"] or out["prefer_cheap"]
    )
    if out["action"] == "recommend" and not has_any and dish_question:
        out["action"] = "explain"
    out["has_constraint"] = has_any
    return out


def _valid_intent_value(data: dict) -> dict:
    """清洗模型返回的意图字段，只保留白名单/范围内值。"""
    clean: dict = {}
    if not isinstance(data, dict):
        return clean
    cuisine = data.get("cuisine")
    if isinstance(cuisine, str) and cuisine in CUISINES:
        clean["cuisine"] = cuisine
    budget = data.get("budget")
    if isinstance(budget, (int, float)) and not isinstance(budget, bool) and 1 <= float(budget) <= 500:
        clean["budget"] = float(budget)
    taste = data.get("taste")
    if isinstance(taste, list):
        vals = [t for t in taste if isinstance(t, str) and t in TASTES]
        if vals:
            clean["taste"] = _dedupe(vals)
    typ = data.get("type")
    if isinstance(typ, str) and typ in TYPES:
        clean["type"] = typ
    goals = data.get("goals")
    if isinstance(goals, list):
        vals = [g for g in goals if isinstance(g, str) and g in GOALS]
        if vals:
            clean["goals"] = _dedupe(vals)
    meal = data.get("meal_period")
    if isinstance(meal, str) and meal in MEALS:
        clean["meal_period"] = meal
    headcount = data.get("headcount")
    if isinstance(headcount, int) and not isinstance(headcount, bool) and 1 <= headcount <= 12:
        clean["headcount"] = headcount
    avoid = data.get("avoid_hard")
    if isinstance(avoid, list):
        vals = [x for x in avoid if isinstance(x, str) and x in INGREDIENTS]
        if vals:
            clean["avoid_hard"] = _dedupe(vals)
    max_spicy = data.get("max_spicy")
    if isinstance(max_spicy, int) and not isinstance(max_spicy, bool) and 0 <= max_spicy <= 5:
        clean["max_spicy"] = max_spicy
    if isinstance(data.get("exclude_heavy"), bool):
        clean["exclude_heavy"] = data["exclude_heavy"]
    if isinstance(data.get("prefer_cheap"), bool):
        clean["prefer_cheap"] = data["prefer_cheap"]
    action = data.get("action")
    if action in ("recommend", "another", "explain"):
        clean["action"] = action
    return clean


def merge_llm_intent(base: dict, llm_data: dict) -> dict:
    """规则结果为主，模型结果只补缺；返回合并后的新 intent。"""
    out = copy.deepcopy(base)
    llm = _valid_intent_value(llm_data or {})
    if not llm:
        return out
    if out.get("action") == "recommend" and llm.get("action") in ("another", "explain"):
        out["action"] = llm["action"]
    if not out.get("cuisine") and llm.get("cuisine"):
        out["cuisine"] = llm["cuisine"]
    if out.get("budget") is None and llm.get("budget") is not None:
        out["budget"] = llm["budget"]
    if llm.get("taste"):
        out["taste"] = _dedupe((out.get("taste") or []) + llm["taste"])
    if not out.get("type") and llm.get("type"):
        out["type"] = llm["type"]
    if llm.get("goals"):
        out["goals"] = _dedupe((out.get("goals") or []) + llm["goals"]) if out.get("goals") else llm["goals"]
    if not out.get("meal_period") and llm.get("meal_period"):
        out["meal_period"] = llm["meal_period"]
    if out.get("headcount") is None and llm.get("headcount") is not None:
        out["headcount"] = llm["headcount"]
    if llm.get("avoid_hard"):
        out["avoid_hard"] = _dedupe((out.get("avoid_hard") or []) + llm["avoid_hard"])
    if out.get("max_spicy") is None and llm.get("max_spicy") is not None:
        out["max_spicy"] = llm["max_spicy"]
    if llm.get("exclude_heavy"):
        out["exclude_heavy"] = True
    if llm.get("prefer_cheap"):
        out["prefer_cheap"] = True
    out["has_constraint"] = bool(
        out.get("cuisine") or out.get("budget") is not None or out.get("taste") or out.get("type") or out.get("goals")
        or out.get("meal_period") or out.get("headcount") is not None or out.get("avoid_hard")
        or out.get("max_spicy") is not None or out.get("exclude_heavy") or out.get("prefer_cheap")
    )
    return out


def should_try_llm_intent(parsed: dict, message: str, provider: str | None, force: bool = False) -> bool:
    """只有规则没抓到条件、消息较复杂、且不是 mock 时才额外调一次模型做意图解析。"""
    if force:
        return True
    if (provider or "").lower() == "mock":
        return False
    if not provider:
        return False
    if parsed.get("action") != "recommend" or parsed.get("has_constraint"):
        return False
    msg = (message or "").strip()
    if len(msg) < 10:
        return False
    if re.fullmatch(r"(今晚|今天|中午|晚上)?(吃|来)?什么(好|呢)?[？?]?", msg):
        return False
    if re.fullmatch(r"(随便|都行|你决定|不知道吃什么|推荐一下|推荐一个)[。!.！?？]*", msg):
        return False
    return True


def apply_to_profile(profile: dict, parsed: dict) -> dict:
    """把临时条件合并成「本次请求画像」（不改数据库里的长期画像）。"""
    eff = copy.deepcopy(profile or {})
    if parsed.get("cuisine"):
        eff["cuisine"] = parsed["cuisine"]
    if parsed.get("budget") is not None:
        eff["budget"] = parsed["budget"]
    if parsed.get("taste"):
        eff["taste"] = list(parsed["taste"])
    if parsed.get("goals"):
        eff["goals"] = list(parsed["goals"])
    if parsed.get("meal_period"):
        eff["meal_period"] = parsed["meal_period"]
    if parsed.get("headcount") is not None:
        eff["headcount"] = parsed["headcount"]
    if parsed.get("avoid_hard"):
        eff["avoidHard"] = _dedupe(list(eff.get("avoidHard") or []) + list(parsed["avoid_hard"]))
    if parsed.get("prefer_cheap") and parsed.get("budget") is None:
        if eff.get("budget") is None:
            eff["budget"] = 20.0
        elif isinstance(eff.get("budget"), (int, float)):
            eff["budget"] = max(10.0, round(float(eff["budget"]) * 0.6, 1))
    return eff


def apply_strict_filters(dishes: list[dict], parsed: dict) -> list[dict]:
    """在 rules.filter_dishes 之后应用辣度/重油/便宜点/汤类/甜酸甜鲜等严格筛选。"""
    max_spicy = parsed.get("max_spicy")
    exclude_heavy = bool(parsed.get("exclude_heavy"))
    prefer_cheap = bool(parsed.get("prefer_cheap"))
    want_type = parsed.get("type")
    # 甜/酸甜/鲜是标签口味：本轮明确想吃时，候选必须带其中至少一个标签；
    # 无结果时 build_pool 会把这条与辣度/清淡限制一起放宽。
    want_flavors = [t for t in (parsed.get("taste") or []) if t in ("甜", "酸甜", "鲜")]
    out: list[dict] = []
    for d in dishes:
        tags = d.get("tags") or []
        spicy = d.get("spicy")
        if max_spicy is not None and spicy is not None and spicy > max_spicy:
            continue
        if exclude_heavy:
            if d.get("heaviness") == "heavy" or "油炸" in tags or "重口" in tags:
                continue
        if prefer_cheap and d.get("price") is not None and float(d["price"]) > 30:
            continue
        if want_type and want_type not in tags:
            continue
        if want_flavors and not any(t in tags for t in want_flavors):
            continue
        out.append(d)
    return out


def _strict_relax_labels(parsed: dict) -> list[str]:
    labels: list[str] = []
    if parsed.get("max_spicy") is not None or parsed.get("exclude_heavy"):
        labels.append("辣度/清淡限制")
    if parsed.get("type"):
        labels.append(f"{parsed['type']}类限制")
    if any(t in ("甜", "酸甜", "鲜") for t in parsed.get("taste") or []):
        labels.append("甜/酸甜/鲜口味限制")
    return labels or ["口味限制"]


def build_pool(dishes: list[dict], profile: dict, parsed: dict):
    """返回 (pool, final_effective_profile, relaxed_notes)。

    过滤规则与 rules.filter_dishes 同口径；严格限制/预算/菜系无结果时逐级放宽，
    但硬忌口（本人 + 搭子 + 本轮说的忌口）始终保留。
    """
    from . import rules  # 延迟导入，避免潜在循环依赖

    eff = apply_to_profile(profile, parsed)
    relaxed: list[str] = []

    def _try(prof: dict, strict: bool) -> list[dict]:
        pool = rules.filter_dishes(dishes, prof)
        return apply_strict_filters(pool, parsed) if strict else pool

    # 1) 全条件
    pool = _try(eff, True)
    if pool:
        return pool, eff, relaxed

    # 2) 放宽辣度/清淡/甜酸甜鲜/汤类限制（保留预算、菜系、忌口）
    strict_on = bool(
        parsed.get("max_spicy") is not None or parsed.get("exclude_heavy") or parsed.get("prefer_cheap")
        or parsed.get("type") or any(t in ("甜", "酸甜", "鲜") for t in parsed.get("taste") or [])
    )
    if strict_on:
        pool = _try(eff, False)
        if pool:
            relaxed.extend(_strict_relax_labels(parsed))
            return pool, eff, relaxed

    # 3) 放宽预算
    if eff.get("budget") is not None:
        eff_b = copy.deepcopy(eff)
        eff_b["budget"] = None
        pool = apply_strict_filters(rules.filter_dishes(dishes, eff_b), parsed)
        if pool:
            relaxed.append("预算")
            return pool, eff_b, relaxed
        if strict_on:
            pool = rules.filter_dishes(dishes, eff_b)
            if pool:
                relaxed.extend(["预算"] + _strict_relax_labels(parsed))
                return pool, eff_b, relaxed

    # 4) 放宽菜系
    if eff.get("cuisine") and eff.get("cuisine") != "不限":
        eff_c = copy.deepcopy(eff)
        eff_c["budget"] = None
        eff_c["cuisine"] = "不限"
        pool = rules.filter_dishes(dishes, eff_c)
        if pool:
            relaxed.append("菜系")
            if strict_on:
                relaxed.extend(_strict_relax_labels(parsed))
            return pool, eff_c, relaxed

    # 5) 兜底：回到长期画像（保留硬忌口），只去掉预算，避免空推荐
    eff_base = copy.deepcopy(profile or {})
    eff_base["avoidHard"] = _dedupe(list(eff_base.get("avoidHard") or []) + list(eff.get("avoidHard") or []))
    eff_base["budget"] = None
    pool = rules.filter_dishes(dishes, eff_base)
    if pool:
        relaxed.extend(["本轮临时条件", "预算"])
        if strict_on:
            relaxed.extend(_strict_relax_labels(parsed))
        return pool, eff_base, relaxed
    return [], eff, relaxed


def describe_applied(parsed: dict) -> list[str]:
    """把本轮生效的临时条件转成给用户看的短句列表。"""
    labels: list[str] = []
    if parsed.get("action") == "another":
        labels.append("换一批（避开最近展示过的菜）")
    if parsed.get("cuisine"):
        labels.append(f"菜系：{parsed['cuisine']}")
    if parsed.get("budget") is not None:
        labels.append(f"预算≤{parsed['budget']:g}元")
    if parsed.get("prefer_cheap"):
        labels.append("更实惠")
    if parsed.get("taste"):
        parts = "、".join(parsed["taste"])
        if parsed.get("max_spicy") == 0:
            labels.append("不辣（辣度 0）" + ("，不选重油" if parsed.get("exclude_heavy") else ""))
        elif parsed.get("max_spicy") == 2:
            labels.append("微辣")
        elif parsed.get("exclude_heavy"):
            labels.append(f"口味：{parts}（少辣/不选重油）")
        else:
            labels.append(f"口味：{parts}")
    elif parsed.get("max_spicy") == 0:
        labels.append("不辣（辣度 0）")
    elif parsed.get("max_spicy") == 2:
        labels.append("微辣")
    if parsed.get("type"):
        labels.append(f"想吃{parsed['type']}类")
    if parsed.get("goals"):
        labels.append("目标：" + "、".join(parsed["goals"]))
    if parsed.get("meal_period"):
        labels.append(f"时段：{parsed['meal_period']}")
    if parsed.get("headcount") is not None:
        labels.append(f"用餐人数：{parsed['headcount']}人")
    if parsed.get("avoid_hard"):
        labels.append("忌口：" + "、".join(parsed["avoid_hard"]))
    return labels
