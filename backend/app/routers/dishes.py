"""菜品路由：/api/dishes 的完整 CRUD + 用户自建菜 + 标签补全（V3.0 M3-f）。

GET    /api/dishes              列表（系统菜 + 我的自建菜；?include_mine=0 只看系统菜）
GET    /api/dishes/{id}         单条（系统菜或我的菜，他人菜 404）
POST   /api/dishes              新增（写入 owner_id=当前用户；mode=simple|detailed）
PUT    /api/dishes/{id}         局部更新（只能改系统菜或我的菜，他人菜 404）
DELETE /api/dishes/{id}         删除（系统菜或我的菜，他人菜 404）
POST   /api/dishes/suggest-tags 缺标签补全（模型 + 词表校验；失败回退规则保守默认）
"""

from __future__ import annotations

from fastapi import APIRouter, HTTPException, Query
from pymysql.err import IntegrityError

from .. import db, llm, prompts
from ..repo import fetch_dishes, placeholders
from ..schemas import DishCreate, DishOut, DishUpdate, OptionIn, SuggestTagsIn
from .profile import _current_user_id

router = APIRouter(prefix="/api/dishes", tags=["dishes"])

# API 字段 → tags.category 分组（创建/更新时用来解析与删除对应类目的标签）
TAG_GROUPS: dict[str, tuple[str, ...]] = {
    "cuisine": ("cuisine",),
    "mood": ("mood",),
    "meal": ("meal",),
    # health 也归到 tags 组：菜品属性（高蛋白/油炸/低脂/蔬菜）走 set_dish_tags 落库，
    # 不放进来的话新增/更新菜品带 health 标签会被判「未知标签 422」
    "tags": ("taste", "type", "ingredient", "health"),
}

# docs/04-数据与内容/32-菜品标签补全规则库（给模型的提示词）.md 的菜品标签词表：共 66 个（health 只含菜上可挂的 4 个；
# 减脂/增肌/控糖 是用户目标词，不接受模型补全到菜上）。
VOCAB: dict[str, tuple[str, ...]] = {
    "cuisine": ("川湘", "江浙", "粤式", "北方", "西北", "日韩", "西式", "东北", "云贵", "东南亚", "其他"),
    "type": ("饭", "面", "粉", "汤", "炸物", "轻食", "粥", "小食", "家常菜", "烧烤", "火锅", "甜品", "饮品", "饼", "凉菜"),
    "taste": ("川味", "重口", "清淡", "辣", "酸甜", "鲜", "甜"),
    "health": ("高蛋白", "油炸", "低脂", "蔬菜"),
    "mood": ("低落", "想解压", "没胃口", "想犒劳自己", "开心", "平静", "疲惫"),
    "meal": ("早餐", "午餐", "晚餐", "下午茶", "夜宵"),
    "ingredient": ("花生", "海鲜", "牛羊肉", "猪肉", "鸡蛋", "牛奶", "香菜", "内脏", "葱", "蒜", "姜", "萝卜", "芹菜", "韭菜", "香菇", "青椒", "洋葱"),
}

SUGGEST_LIST_CATEGORIES = ("taste", "health", "mood", "meal", "ingredient")
DEFAULT_LIST_VALUES = {
    "taste": ["清淡"],
    "mood": ["平静"],
    "meal": ["午餐", "晚餐"],
    "health": [],
    "ingredient": [],
}


def _resolve_tag(cur, name: str, categories: tuple[str, ...]) -> int:
    cur.execute(
        f"SELECT id FROM tags WHERE name = %s AND category IN ({placeholders(list(categories))})",
        (name, *categories),
    )
    row = cur.fetchone()
    if row is None:
        raise HTTPException(
            status_code=422,
            detail=f"未知标签「{name}」（期望类目：{' / '.join(categories)}）",
        )
    return row["id"]


def _set_dish_tags(cur, dish_id: int, group: str, names: list[str]) -> None:
    """用 names 整体替换某一道菜的某组标签（先全部校验，再删再插）。"""
    if not names:
        names = []
    categories = TAG_GROUPS[group]
    tag_ids = [_resolve_tag(cur, n, categories) for n in names]

    cur.execute(
        f"DELETE dt FROM dish_tags dt JOIN tags t ON t.id = dt.tag_id "
        f"WHERE dt.dish_id = %s AND t.category IN ({placeholders(list(categories))})",
        (dish_id, *categories),
    )
    seen: set[int] = set()
    for tag_id in tag_ids:
        if tag_id in seen:
            continue
        seen.add(tag_id)
        cur.execute(
            "INSERT INTO dish_tags (dish_id, tag_id) VALUES (%s, %s)",
            (dish_id, tag_id),
        )


def _set_options(cur, dish_id: int, options: list[OptionIn] | list[dict]) -> None:
    """用 options 整体替换某一道菜的可调项。"""
    cur.execute("DELETE FROM dish_options WHERE dish_id = %s", (dish_id,))
    for raw in options:
        o = OptionIn(**raw) if isinstance(raw, dict) else raw
        name = o.option_name.strip()
        value = o.option_value.strip()
        if not name or not value:
            raise HTTPException(status_code=422, detail="option_name / option_value 不能为空")
        cur.execute(
            "INSERT INTO dish_options (dish_id, option_name, option_value, is_default, extra_price) "
            "VALUES (%s, %s, %s, %s, %s)",
            (dish_id, name, value, 1 if o.is_default else 0, o.extra_price),
        )


def _group_known_tags(known_tags: list[str]) -> dict[str, list[str]]:
    """把已知标签按词表分类去重；词表外的词忽略（不参与补全结果）。"""
    out: dict[str, list[str]] = {k: [] for k in VOCAB}
    for raw in known_tags or []:
        word = str(raw).strip()
        if not word:
            continue
        for cat, words in VOCAB.items():
            if word in words and word not in out[cat]:
                out[cat].append(word)
                break
    return out


def _first_valid(values, allowed: tuple[str, ...]) -> str | None:
    for v in values:
        if isinstance(v, str):
            s = v.strip()
            if s in allowed:
                return s
    return None


def _rule_suggestion(payload: SuggestTagsIn, known: dict[str, list[str]] | None = None) -> dict:
    """模型不可用时的保守默认（docs/02-规划与手册/34-V3执行手册.md M3-f）：保留已填，缺项给默认，其余空/null。"""
    if known is None:
        known = _group_known_tags(payload.known_tags)
    cuisine = _first_valid([payload.cuisine] + known["cuisine"], VOCAB["cuisine"]) or "其他"
    typ = _first_valid([payload.type] + known["type"], VOCAB["type"]) or "家常菜"
    out = {
        "cuisine": cuisine,
        "type": typ,
        "calories": None,
        "spicy": None,
        "heaviness": None,
        "serving": None,
    }
    for cat in SUGGEST_LIST_CATEGORIES:
        vals = list(known[cat])
        if not vals:
            vals = list(DEFAULT_LIST_VALUES[cat])
        out[cat] = vals
    return out


def _mock_suggestion(rule: dict) -> dict:
    """mock 模式返回的补全结果：在规则默认上补合理数值，便于前后端联调。"""
    taste = rule.get("taste") or []
    if "重口" in taste or "川味" in taste:
        heaviness = "heavy" if "重口" in taste else "medium"
    elif "清淡" in taste:
        heaviness = "light"
    else:
        heaviness = "medium"
    spicy = 0
    if "辣" in taste:
        spicy = 3 if ("川味" in taste or "重口" in taste) else 1
    return {
        **rule,
        "calories": 520,
        "spicy": spicy,
        "heaviness": heaviness,
        "serving": "single",
    }


def _clean_list(value, allowed: tuple[str, ...]) -> list[str]:
    if isinstance(value, str):
        value = [value]
    if not isinstance(value, list):
        return []
    out: list[str] = []
    for item in value:
        if not isinstance(item, str):
            continue
        word = item.strip()
        if word in allowed and word not in out:
            out.append(word)
    return out


def _to_int_in_range(value, lo: int, hi: int) -> int | None:
    if isinstance(value, bool) or value is None:
        return None
    if isinstance(value, (int, float)):
        if isinstance(value, float) and not value.is_integer():
            return None
        n = int(value)
        return n if lo <= n <= hi else None
    return None


def _sanitize_model_suggestion(raw, payload: SuggestTagsIn, known: dict[str, list[str]]) -> dict:
    """校验模型输出：非法词丢弃、词表外内容不进结果；保留用户已填（用户优先）。"""
    if not isinstance(raw, dict):
        raise ValueError("模型返回的不是 JSON 对象")

    user_cuisine = _first_valid([payload.cuisine] + known["cuisine"], VOCAB["cuisine"])
    model_cuisine = _first_valid([raw.get("cuisine")], VOCAB["cuisine"])
    user_type = _first_valid([payload.type] + known["type"], VOCAB["type"])
    model_type = _first_valid([raw.get("type")], VOCAB["type"])

    def merged(cat: str) -> list[str]:
        model_vals = _clean_list(raw.get(cat), VOCAB[cat])
        out = list(known[cat])
        for w in model_vals:
            if w not in out:
                out.append(w)
        if not out:
            out = list(DEFAULT_LIST_VALUES[cat])
        return out

    return {
        "cuisine": user_cuisine or model_cuisine or "其他",
        "type": user_type or model_type or "家常菜",
        "taste": merged("taste"),
        "health": merged("health"),
        "mood": merged("mood"),
        "meal": merged("meal"),
        "ingredient": merged("ingredient"),
        "calories": _to_int_in_range(raw.get("calories"), 40, 1500),
        "spicy": _to_int_in_range(raw.get("spicy"), 0, 5),
        "heaviness": raw.get("heaviness") if raw.get("heaviness") in ("light", "medium", "heavy") else None,
        "serving": raw.get("serving") if raw.get("serving") in ("single", "share") else None,
    }


@router.get("", response_model=list[DishOut], summary="菜品列表（系统菜 + 我的自建菜）")
def list_dishes(include_mine: int = Query(1, ge=0, le=1)):
    with db.cursor() as cur:
        me = _current_user_id(cur)
        return fetch_dishes(cur, me=me, include_mine=bool(include_mine))


@router.post("/suggest-tags", summary="模型补全菜品标签（失败回退规则默认）")
def suggest_tags(payload: SuggestTagsIn):
    name = payload.name.strip()
    if not name:
        raise HTTPException(status_code=422, detail="菜名不能为空")
    payload = payload.model_copy(update={"name": name})
    known = _group_known_tags(payload.known_tags)
    rule = _rule_suggestion(payload, known)

    user_prompt = prompts.build_suggest_tags_user(
        {
            "name": name,
            "cuisine": payload.cuisine,
            "type": payload.type,
            "price": payload.price,
            "known_tags": payload.known_tags,
            "note": payload.note,
        }
    )
    try:
        data = llm.complete_json(
            prompts.TAG_RULEBOOK,
            user_prompt,
            meta={"fallback": _mock_suggestion(rule)},
            purpose="tags",
        )
        suggestion = _sanitize_model_suggestion(data, payload, known)
        return {"suggestion": suggestion, "source": "llm"}
    except Exception:
        # 模型未配置 / 超时 / 限流 / 坏 JSON / 结构异常 → 不阻塞，返回保守默认
        return {"suggestion": rule, "source": "rule"}


@router.get("/{dish_id}", response_model=DishOut, summary="单道菜")
def get_dish(dish_id: int):
    with db.cursor() as cur:
        me = _current_user_id(cur)
        items = fetch_dishes(cur, dish_id, me=me)
    if not items:
        raise HTTPException(status_code=404, detail=f"菜品 {dish_id} 不存在")
    return items[0]


@router.post("", response_model=DishOut, status_code=201, summary="新增菜品")
def create_dish(payload: DishCreate):
    name = payload.name.strip()
    if not name:
        raise HTTPException(status_code=422, detail="菜名不能为空")
    mode = payload.mode or "detailed"
    tags_complete = 0 if mode == "simple" else 1
    with db.cursor(commit=True) as cur:
        me = _current_user_id(cur)
        try:
            cur.execute(
                "INSERT INTO dishes (name, price, calories, spicy, heaviness, serving, owner_id, tags_complete) "
                "VALUES (%s, %s, %s, %s, %s, %s, %s, %s)",
                (
                    name,
                    payload.price,
                    payload.calories,
                    0 if payload.spicy is None else payload.spicy,
                    payload.heaviness,
                    payload.serving or "single",
                    me,
                    tags_complete,
                ),
            )
        except IntegrityError:
            raise HTTPException(status_code=409, detail=f"菜品「{name}」已存在")

        dish_id = cur.lastrowid
        if payload.cuisine:
            _set_dish_tags(cur, dish_id, "cuisine", [payload.cuisine])
        _set_dish_tags(cur, dish_id, "mood", payload.suitableMood)
        _set_dish_tags(cur, dish_id, "meal", payload.meal_tags)
        _set_dish_tags(cur, dish_id, "tags", payload.tags)
        _set_options(cur, dish_id, payload.options)
        return fetch_dishes(cur, dish_id, me=me)[0]


@router.put("/{dish_id}", response_model=DishOut, summary="更新菜品（局部）")
def update_dish(dish_id: int, payload: DishUpdate):
    data = payload.model_dump(exclude_unset=True)
    with db.cursor(commit=True) as cur:
        me = _current_user_id(cur)
        cur.execute("SELECT id, owner_id FROM dishes WHERE id = %s", (dish_id,))
        row = cur.fetchone()
        if row is None or (row["owner_id"] is not None and row["owner_id"] != me):
            raise HTTPException(status_code=404, detail=f"菜品 {dish_id} 不存在")

        columns: dict = {}
        for col in ("name", "price", "calories", "spicy", "heaviness", "serving", "tags_complete"):
            if col in data:
                columns[col] = data[col]
        if "name" in columns:
            columns["name"] = (columns["name"] or "").strip()
            if not columns["name"]:
                raise HTTPException(status_code=422, detail="菜名不能为空")
        if "spicy" in columns and columns["spicy"] is None:
            columns["spicy"] = 0

        if columns:
            sets = ", ".join(f"{c} = %s" for c in columns)
            try:
                cur.execute(
                    f"UPDATE dishes SET {sets} WHERE id = %s",
                    (*columns.values(), dish_id),
                )
            except IntegrityError:
                raise HTTPException(status_code=409, detail=f"菜品「{columns.get('name')}」已存在")

        if "cuisine" in data:
            _set_dish_tags(cur, dish_id, "cuisine", [data["cuisine"]] if data["cuisine"] else [])
        if "suitableMood" in data:
            _set_dish_tags(cur, dish_id, "mood", data["suitableMood"] or [])
        if "meal_tags" in data:
            _set_dish_tags(cur, dish_id, "meal", data["meal_tags"] or [])
        if "tags" in data:
            _set_dish_tags(cur, dish_id, "tags", data["tags"] or [])
        if "options" in data:
            _set_options(cur, dish_id, data["options"] or [])
        return fetch_dishes(cur, dish_id, me=me)[0]


@router.delete("/{dish_id}", summary="删除菜品")
def delete_dish(dish_id: int):
    with db.cursor(commit=True) as cur:
        me = _current_user_id(cur)
        cur.execute("SELECT id, name, owner_id FROM dishes WHERE id = %s", (dish_id,))
        row = cur.fetchone()
        if row is None or (row["owner_id"] is not None and row["owner_id"] != me):
            raise HTTPException(status_code=404, detail=f"菜品 {dish_id} 不存在")
        if row["owner_id"] is None:
            # 用户要求：系统菜品不可删除，只能查询/编辑；用户自建菜才可删
            raise HTTPException(status_code=403, detail="系统菜品不可删除，只能查看或编辑")
        cur.execute("DELETE FROM dishes WHERE id = %s", (dish_id,))
        return {"ok": True, "id": dish_id, "name": row["name"]}
