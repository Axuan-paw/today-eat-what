"""推荐路由：POST /api/recommend。

入参：{profile, opts}（菜从数据库读，不由前端传）
返回：{dish, reason, source, strategy, debug?}，与 docs/01-核心契约/01-设计终稿.md §3.1 的 recommend() 一致
"""

from __future__ import annotations

from fastapi import APIRouter
from pydantic import BaseModel, Field

from .. import db, intent, rules
from ..repo import fetch_dishes
from .profile import _current_user_id

router = APIRouter(prefix="/api/recommend", tags=["recommend"])


class RecommendRequest(BaseModel):
    profile: dict = Field(default_factory=dict)
    opts: dict = Field(default_factory=dict)


@router.post("", summary="根据画像推荐一道菜（规则引擎）")
def recommend(req: RecommendRequest):
    with db.cursor() as cur:
        me = _current_user_id(cur)
        dishes = fetch_dishes(cur, me=me, include_mine=True)
    profile = dict(req.profile or {})
    # V4.5：未手选本餐时段时按本机时间自动推断；不写回画像，返回键保持与旧契约一致。
    if not profile.get("meal_period"):
        profile["meal_period"] = intent.parse_local_clock(req.opts).get("meal_period")
    return rules.recommend(profile, dishes, req.opts)
