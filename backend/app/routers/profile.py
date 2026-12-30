"""画像与历史路由。

GET  /api/profile   读取当前用户画像（画像族 4 张表组装成 V1 profile 形状）
PUT  /api/profile   局部更新画像（只改请求里出现的字段）
GET  /api/history   最近抽到的菜名（最多 8 条，来自 pick_history）
POST /api/history   记一笔抽到的菜（pushHistory）

单用户/多用户：
  V3.0 M3-d 起优先使用请求级当前用户（Bearer token 解析，见 app/auth.py）；
  无 token / 失效 token 回落 users 表 id 最小的默认用户（匿名兼容，旧测试照旧）。
"""

from __future__ import annotations

from fastapi import APIRouter, HTTPException

from .. import db
from ..auth import current_user_id
from ..schemas import HistoryIn, ProfilePatch

router = APIRouter(prefix="/api", tags=["profile"])

HISTORY_LIMIT = 8

# PUT 字段 → user_profiles 列
COLUMN_MAP = {
    "hometown": "hometown",
    "currentCity": "current_city",
    "budget": "budget",
    "mood": "mood",
    "headcount": "headcount",
    "portionSize": "portion_size",
    "meal_period": "meal_period",
    "age": "age_range",
    "gender": "gender",
}

ALL_CATEGORIES = ("cuisine", "taste", "health", "mood", "ingredient", "meal", "type")


def _current_user_id(cur) -> int:
    # V3.0 M3-d：优先用中间件按 Bearer token 解析出的当前用户；
    # 匿名 / 失效 token → 回落默认用户（users 最小 id），保持旧行为与旧测试兼容。
    uid = current_user_id.get()
    if uid is not None:
        cur.execute("SELECT id FROM users WHERE id = %s", (uid,))
        row = cur.fetchone()
        if row is not None:
            return row["id"]
    cur.execute("SELECT id FROM users ORDER BY id LIMIT 1")
    row = cur.fetchone()
    if row is None:
        raise HTTPException(status_code=500, detail="users 表里还没有用户，先写入一个用户")
    return row["id"]


def _resolve_tag_any(cur, name: str):
    """按名字在 tags 里找（不限类目，取 id 最小的一条）；找不到返回 None。"""
    cur.execute("SELECT id FROM tags WHERE name = %s ORDER BY id LIMIT 1", (name,))
    row = cur.fetchone()
    return row["id"] if row else None


def _get_profile(cur) -> dict:
    user_id = _current_user_id(cur)

    cur.execute(
        "SELECT hometown, current_city, budget, mood, headcount, portion_size, age_range, gender, meal_period "
        "FROM user_profiles WHERE user_id = %s",
        (user_id,),
    )
    row = cur.fetchone() or {}

    cur.execute(
        "SELECT t.name, t.category, upt.kind FROM user_preference_tags upt "
        "JOIN tags t ON t.id = upt.tag_id WHERE upt.user_id = %s ORDER BY t.id",
        (user_id,),
    )
    prefs = cur.fetchall()

    cuisine = "不限"
    taste: list[str] = []
    goals: list[str] = []
    avoid_hard: list[str] = []
    avoid_soft: list[str] = []
    for p in prefs:
        if p["kind"] == "taste" and p["category"] == "cuisine":
            cuisine = p["name"]
        elif p["kind"] == "taste" and p["category"] == "taste":
            taste.append(p["name"])
        elif p["kind"] == "goal":
            goals.append(p["name"])
        elif p["kind"] == "avoid_hard":
            avoid_hard.append(p["name"])
        elif p["kind"] == "avoid_soft":
            avoid_soft.append(p["name"])

    cur.execute(
        "SELECT c.id, c.name AS companion_name, t.name AS tag_name "
        "FROM dining_companions c "
        "LEFT JOIN companion_avoid_tags cat ON cat.companion_id = c.id "
        "LEFT JOIN tags t ON t.id = cat.tag_id "
        "WHERE c.user_id = %s ORDER BY c.id, t.id",
        (user_id,),
    )
    companions: list[dict] = []
    by_id: dict[int, dict] = {}
    for cr in cur.fetchall():
        cid = cr["id"]
        if cid not in by_id:
            by_id[cid] = {"name": cr["companion_name"], "avoid": []}
            companions.append(by_id[cid])
        if cr["tag_name"]:
            by_id[cid]["avoid"].append(cr["tag_name"])

    return {
        "hometown": row.get("hometown"),
        "currentCity": row.get("current_city"),
        "cuisine": cuisine,
        "taste": taste,
        "goals": goals,
        "avoidHard": avoid_hard,
        "avoidSoft": avoid_soft,
        "budget": float(row["budget"]) if row.get("budget") is not None else None,
        "mood": row.get("mood"),
        "headcount": row.get("headcount") if row.get("headcount") is not None else 1,
        "diningCompanions": companions,
        "portionSize": row.get("portion_size"),
        "age": row.get("age_range"),
        "gender": row.get("gender"),
        "meal_period": row.get("meal_period"),
    }


def _ensure_profile_row(cur, user_id: int) -> None:
    cur.execute("SELECT user_id FROM user_profiles WHERE user_id = %s", (user_id,))
    if cur.fetchone() is None:
        cur.execute("INSERT INTO user_profiles (user_id) VALUES (%s)", (user_id,))


def _replace_prefs(cur, user_id: int, kind: str, categories: tuple[str, ...], names: list[str]) -> None:
    """整体替换某一类偏好：先删掉该 kind + 该类目的旧行，再插新行。未知标签跳过。"""
    marks = ",".join(["%s"] * len(categories))
    cur.execute(
        f"DELETE upt FROM user_preference_tags upt JOIN tags t ON t.id = upt.tag_id "
        f"WHERE upt.user_id = %s AND upt.kind = %s AND t.category IN ({marks})",
        (user_id, kind, *categories),
    )
    seen: set[int] = set()
    for name in names:
        tag_id = _resolve_tag_any(cur, name)
        if tag_id is None or tag_id in seen:
            # 未映射的值跳过（不自动建标签）
            continue
        seen.add(tag_id)
        cur.execute(
            "INSERT INTO user_preference_tags (user_id, tag_id, kind) VALUES (%s, %s, %s)",
            (user_id, tag_id, kind),
        )


@router.get("/profile", summary="读取当前用户画像")
def get_profile():
    with db.cursor() as cur:
        return _get_profile(cur)


@router.put("/profile", summary="更新当前用户画像（局部，只改出现的字段）")
def update_profile(patch: ProfilePatch):
    data = patch.model_dump(exclude_unset=True)
    with db.cursor(commit=True) as cur:
        user_id = _current_user_id(cur)
        _ensure_profile_row(cur, user_id)

        columns = {col: data[key] for key, col in COLUMN_MAP.items() if key in data}
        if columns:
            sets = ", ".join(f"{c} = %s" for c in columns)
            cur.execute(
                f"UPDATE user_profiles SET {sets} WHERE user_id = %s",
                (*columns.values(), user_id),
            )

        if "cuisine" in data:
            value = data["cuisine"]
            names = [] if not value or value == "不限" else [value]
            _replace_prefs(cur, user_id, "taste", ("cuisine",), names)
        if "taste" in data:
            _replace_prefs(cur, user_id, "taste", ("taste",), data["taste"] or [])
        if "goals" in data:
            _replace_prefs(cur, user_id, "goal", ("health",), data["goals"] or [])
        if "avoidHard" in data:
            _replace_prefs(cur, user_id, "avoid_hard", ALL_CATEGORIES, data["avoidHard"] or [])
        if "avoidSoft" in data:
            _replace_prefs(cur, user_id, "avoid_soft", ALL_CATEGORIES, data["avoidSoft"] or [])
        if "diningCompanions" in data:
            cur.execute("DELETE FROM dining_companions WHERE user_id = %s", (user_id,))
            for comp in data["diningCompanions"] or []:
                cur.execute(
                    "INSERT INTO dining_companions (user_id, name) VALUES (%s, %s)",
                    (user_id, comp["name"]),
                )
                comp_id = cur.lastrowid
                seen: set[int] = set()
                for tag_name in comp.get("avoid") or []:
                    tag_id = _resolve_tag_any(cur, tag_name)
                    if tag_id is None or tag_id in seen:
                        continue
                    seen.add(tag_id)
                    cur.execute(
                        "INSERT INTO companion_avoid_tags (companion_id, tag_id) VALUES (%s, %s)",
                        (comp_id, tag_id),
                    )

        return _get_profile(cur)


def _recent_history(cur, user_id: int) -> list[str]:
    cur.execute(
        "SELECT d.name FROM pick_history ph JOIN dishes d ON d.id = ph.dish_id "
        "WHERE ph.user_id = %s ORDER BY ph.created_at DESC, ph.id DESC LIMIT %s",
        (user_id, HISTORY_LIMIT),
    )
    return [r["name"] for r in cur.fetchall()]


@router.get("/history", summary="最近抽到的菜（最多 8 条）")
def get_history():
    with db.cursor() as cur:
        user_id = _current_user_id(cur)
        return {"history": _recent_history(cur, user_id)}


@router.post("/history", summary="记一笔抽到的菜（pushHistory）")
def push_history(item: HistoryIn):
    name = item.name.strip()
    with db.cursor(commit=True) as cur:
        user_id = _current_user_id(cur)
        # 菜品隔离：只能记「系统菜」或「自己的菜」；不能借历史记录探测/写入他人自建菜名
        cur.execute(
            "SELECT id FROM dishes WHERE name = %s AND (owner_id IS NULL OR owner_id = %s)",
            (name, user_id),
        )
        row = cur.fetchone()
        if row is None:
            raise HTTPException(status_code=404, detail=f"找不到菜品「{name}」")
        cur.execute(
            "INSERT INTO pick_history (user_id, dish_id, source, strategy, reason) VALUES (%s, %s, %s, %s, %s)",
            (user_id, row["id"], item.source, item.strategy, item.reason),
        )
        return {"history": _recent_history(cur, user_id)}
