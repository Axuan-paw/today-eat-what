"""菜品聚合读取（带标签、可调项），dishes 路由与 recommend 路由共用。"""

from __future__ import annotations


def placeholders(items: list) -> str:
    return ",".join(["%s"] * len(items))


def fetch_dishes(cur, dish_id: int | None = None) -> list[dict]:
    """按 id 组装 DishOut 结构的字典（标签、可调项各一次查询后分组）。

    字段口径见 schemas.py 顶部说明：cuisine / suitableMood / meal_tags / tags
    都是从 dish_tags 的标签类目映射出来的，不是 dishes 表的列。
    """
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
