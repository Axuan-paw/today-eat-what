"""菜品路由：/api/dishes 的完整 CRUD。

GET    /api/dishes        列表（12 道菜，含标签与可调项）
GET    /api/dishes/{id}   单条
POST   /api/dishes        新增（可同时挂标签与可调项）
PUT    /api/dishes/{id}   局部更新（只更新请求里出现的字段）
DELETE /api/dishes/{id}   删除（dish_tags / dish_options 由外键 CASCADE 连带删除）
"""

from __future__ import annotations

from fastapi import APIRouter, HTTPException
from pymysql.err import IntegrityError

from .. import db
from ..schemas import DishCreate, DishOut, DishUpdate, OptionIn

router = APIRouter(prefix="/api/dishes", tags=["dishes"])

# API 字段 → tags.category 分组（创建/更新时用来解析与删除对应类目的标签）
TAG_GROUPS: dict[str, tuple[str, ...]] = {
    "cuisine": ("cuisine",),
    "mood": ("mood",),
    "meal": ("meal",),
    "tags": ("taste", "type", "ingredient"),
}


def _placeholders(items: list) -> str:
    return ",".join(["%s"] * len(items))


def _fetch_dishes(cur, dish_id: int | None = None) -> list[dict]:
    """按 id 组装 DishOut 结构的字典（标签、可调项各一次查询后分组）。"""
    sql = "SELECT id, name, price, calories, spicy, heaviness, serving FROM dishes"
    params: tuple = ()
    if dish_id is not None:
        sql += " WHERE id = %s"
        params = (dish_id,)
    sql += " ORDER BY id"
    cur.execute(sql, params)
    rows = cur.fetchall()
    if not rows:
        return []

    ids = [r["id"] for r in rows]
    marks = _placeholders(ids)

    cur.execute(
        f"SELECT dt.dish_id, t.name, t.category FROM dish_tags dt "
        f"JOIN tags t ON t.id = dt.tag_id WHERE dt.dish_id IN ({marks}) ORDER BY t.id",
        ids,
    )
    tag_rows = cur.fetchall()

    cur.execute(
        f"SELECT id, dish_id, option_name, option_value, is_default, extra_price "
        f"FROM dish_options WHERE dish_id IN ({marks}) ORDER BY dish_id, option_name, id",
        ids,
    )
    opt_rows = cur.fetchall()

    out: dict[int, dict] = {}
    for r in rows:
        out[r["id"]] = {
            "id": r["id"],
            "name": r["name"],
            "price": float(r["price"]) if r["price"] is not None else None,
            "calories": r["calories"],
            "spicy": r["spicy"],
            "heaviness": r["heaviness"],
            "serving": r["serving"],
            "cuisine": None,
            "suitableMood": [],
            "meal_tags": [],
            "tags": [],
            "options": [],
        }

    for tr in tag_rows:
        d = out[tr["dish_id"]]
        cat = tr["category"]
        if cat == "cuisine":
            if d["cuisine"] is None:
                d["cuisine"] = tr["name"]
        elif cat == "mood":
            d["suitableMood"].append(tr["name"])
        elif cat == "meal":
            d["meal_tags"].append(tr["name"])
        else:
            d["tags"].append(tr["name"])

    for o in opt_rows:
        out[o["dish_id"]]["options"].append(
            {
                "id": o["id"],
                "option_name": o["option_name"],
                "option_value": o["option_value"],
                "is_default": o["is_default"],
                "extra_price": float(o["extra_price"]),
            }
        )

    return list(out.values())


def _resolve_tag(cur, name: str, categories: tuple[str, ...]) -> int:
    cur.execute(
        f"SELECT id FROM tags WHERE name = %s AND category IN ({_placeholders(list(categories))})",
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
        f"WHERE dt.dish_id = %s AND t.category IN ({_placeholders(list(categories))})",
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


@router.get("", response_model=list[DishOut], summary="菜品列表（含标签与可调项）")
def list_dishes():
    with db.cursor() as cur:
        return _fetch_dishes(cur)


@router.get("/{dish_id}", response_model=DishOut, summary="单道菜")
def get_dish(dish_id: int):
    with db.cursor() as cur:
        items = _fetch_dishes(cur, dish_id)
    if not items:
        raise HTTPException(status_code=404, detail=f"菜品 {dish_id} 不存在")
    return items[0]


@router.post("", response_model=DishOut, status_code=201, summary="新增菜品")
def create_dish(payload: DishCreate):
    name = payload.name.strip()
    if not name:
        raise HTTPException(status_code=422, detail="菜名不能为空")
    with db.cursor(commit=True) as cur:
        try:
            cur.execute(
                "INSERT INTO dishes (name, price, calories, spicy, heaviness, serving) "
                "VALUES (%s, %s, %s, %s, %s, %s)",
                (
                    name,
                    payload.price,
                    payload.calories,
                    0 if payload.spicy is None else payload.spicy,
                    payload.heaviness,
                    payload.serving or "single",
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
        return _fetch_dishes(cur, dish_id)[0]


@router.put("/{dish_id}", response_model=DishOut, summary="更新菜品（局部）")
def update_dish(dish_id: int, payload: DishUpdate):
    data = payload.model_dump(exclude_unset=True)
    with db.cursor(commit=True) as cur:
        cur.execute("SELECT id FROM dishes WHERE id = %s", (dish_id,))
        if cur.fetchone() is None:
            raise HTTPException(status_code=404, detail=f"菜品 {dish_id} 不存在")

        columns: dict = {}
        for col in ("name", "price", "calories", "spicy", "heaviness", "serving"):
            if col in data:
                columns[col] = data[col]
        if "name" in columns:
            columns["name"] = columns["name"].strip()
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
        return _fetch_dishes(cur, dish_id)[0]


@router.delete("/{dish_id}", summary="删除菜品")
def delete_dish(dish_id: int):
    with db.cursor(commit=True) as cur:
        cur.execute("SELECT id, name FROM dishes WHERE id = %s", (dish_id,))
        row = cur.fetchone()
        if row is None:
            raise HTTPException(status_code=404, detail=f"菜品 {dish_id} 不存在")
        cur.execute("DELETE FROM dishes WHERE id = %s", (dish_id,))
        return {"ok": True, "id": dish_id, "name": row["name"]}
