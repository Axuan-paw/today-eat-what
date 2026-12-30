"""菜品聚合读取（带标签、可调项），dishes 路由与 recommend 路由共用。"""

from __future__ import annotations


def placeholders(items: list) -> str:
    return ",".join(["%s"] * len(items))


def fetch_dishes(
    cur,
    dish_id: int | None = None,
    *,
    me: int | None = None,
    include_mine: bool = True,
) -> list[dict]:
    """按 id 组装 DishOut 结构的字典（标签、可调项各一次查询后分组）。

    可见性（V3.0 M3-f）：
    - owner_id IS NULL = 系统菜，所有人可见
    - owner_id = 当前用户 = 我的自建菜，仅自己可见（include_mine=False 时不返回）
    - 其他用户的自建菜永远不返回
    me=None 时只返回系统菜（内部无用户上下文时的安全默认）。

    字段口径见 schemas.py 顶部说明：cuisine / suitableMood / meal_tags / tags
    都是从 dish_tags 的标签类目映射出来的，不是 dishes 表的列。
    """
    sql = (
        "SELECT id, name, price, calories, spicy, heaviness, serving, "
        "owner_id, tags_complete FROM dishes"
    )
    where: list[str] = []
    params: list = []
    if dish_id is not None:
        where.append("id = %s")
        params.append(dish_id)
    if me is None:
        where.append("owner_id IS NULL")
    elif include_mine:
        where.append("(owner_id IS NULL OR owner_id = %s)")
        params.append(me)
    else:
        where.append("owner_id IS NULL")
    if where:
        sql += " WHERE " + " AND ".join(where)
    sql += " ORDER BY id"
    cur.execute(sql, tuple(params))
    rows = cur.fetchall()
    if not rows:
        return []

    ids = [r["id"] for r in rows]
    marks = placeholders(ids)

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
        owner_id = r.get("owner_id")
        out[r["id"]] = {
            "id": r["id"],
            "name": r["name"],
            "price": float(r["price"]) if r["price"] is not None else None,
            "calories": r["calories"],
            "spicy": r["spicy"],
            "heaviness": r["heaviness"],
            "serving": r["serving"],
            "owner_id": owner_id,
            "is_mine": bool(me is not None and owner_id == me),
            "tags_complete": int(r["tags_complete"]) if r.get("tags_complete") is not None else 1,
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
