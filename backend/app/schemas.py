"""Pydantic 请求 / 响应模型。

字段命名说明（与前端 V1 dish 对象保持一致，前端不用改字段名）：
- name / price / calories / spicy / heaviness / serving：直接对应 dishes 表的列
- cuisine / suitableMood / tags / meal_tags：不是 dishes 的列，来自 dish_tags（标签表）
  · cuisine       → category='cuisine' 的标签名（单个，可为空）
  · suitableMood  → category='mood' 的标签名列表
  · meal_tags     → category='meal' 的标签名列表
  · tags          → category in (taste, type, ingredient) 的标签名列表
- options         → dish_options 表的行（可调属性）
"""

from __future__ import annotations

from typing import Optional

from pydantic import BaseModel, Field


class OptionIn(BaseModel):
    option_name: str = Field(min_length=1, max_length=20)
    option_value: str = Field(min_length=1, max_length=20)
    is_default: int = Field(default=0, ge=0, le=1)
    extra_price: float = Field(default=0, ge=0)


class OptionOut(BaseModel):
    id: int
    option_name: str
    option_value: str
    is_default: int
    extra_price: float


class DishBase(BaseModel):
    name: str = Field(min_length=1, max_length=50)
    price: Optional[float] = Field(default=None, ge=0)
    calories: Optional[int] = Field(default=None, ge=0)
    # spicy 在库里是 NOT NULL DEFAULT 0；这里允许不传，创建时按 0 处理
    spicy: Optional[int] = Field(default=None, ge=0, le=5)
    heaviness: Optional[str] = Field(default=None, pattern=r"^(light|medium|heavy)$")
    serving: Optional[str] = Field(default=None, pattern=r"^(single|share)$")
    cuisine: Optional[str] = Field(default=None, max_length=20)
    suitableMood: list[str] = Field(default_factory=list)
    meal_tags: list[str] = Field(default_factory=list)
    tags: list[str] = Field(default_factory=list)
    options: list[OptionIn] = Field(default_factory=list)


class DishCreate(DishBase):
    # V3.0 M3-f：simple=简略（tags_complete=0）；detailed=详细（tags_complete=1，默认兼容旧调用）
    mode: Optional[str] = Field(default=None, pattern=r"^(simple|detailed)$")


class DishUpdate(BaseModel):
    """PUT 用：只更新请求里出现的字段（exclude_unset）。"""

    name: Optional[str] = Field(default=None, min_length=1, max_length=50)
    price: Optional[float] = Field(default=None, ge=0)
    calories: Optional[int] = Field(default=None, ge=0)
    spicy: Optional[int] = Field(default=None, ge=0, le=5)
    heaviness: Optional[str] = Field(default=None, pattern=r"^(light|medium|heavy)$")
    serving: Optional[str] = Field(default=None, pattern=r"^(single|share)$")
    cuisine: Optional[str] = Field(default=None, max_length=20)
    suitableMood: Optional[list[str]] = None
    meal_tags: Optional[list[str]] = None
    tags: Optional[list[str]] = None
    options: Optional[list[OptionIn]] = None
    # V3.0 M3-f：允许更新标签完整度（0=简略，1=完整）
    tags_complete: Optional[int] = Field(default=None, ge=0, le=1)


class DishOut(BaseModel):
    id: int
    name: str
    price: Optional[float] = None
    calories: Optional[int] = None
    spicy: Optional[int] = None
    heaviness: Optional[str] = None
    serving: Optional[str] = None
    owner_id: Optional[int] = None
    is_mine: bool = False
    tags_complete: int = 1
    cuisine: Optional[str] = None
    suitableMood: list[str] = Field(default_factory=list)
    meal_tags: list[str] = Field(default_factory=list)
    tags: list[str] = Field(default_factory=list)
    options: list[OptionOut] = Field(default_factory=list)


class SuggestTagsIn(BaseModel):
    """POST /api/dishes/suggest-tags 入参（docs/02-规划与手册/33-V3需求与设计规划.md §4.4）。"""

    name: str = Field(min_length=1, max_length=50)
    cuisine: Optional[str] = Field(default=None, max_length=20)
    type: Optional[str] = Field(default=None, max_length=20)
    price: Optional[float] = Field(default=None, ge=0)
    known_tags: list[str] = Field(default_factory=list)
    note: Optional[str] = Field(default=None, max_length=200)


class CompanionIn(BaseModel):
    name: str = Field(min_length=1, max_length=30)
    avoid: list[str] = Field(default_factory=list)


class ProfilePatch(BaseModel):
    """PUT /api/profile 用：只更新请求里出现的字段（exclude_unset）。

    注意：meal_period 用下划线命名（与数据库列、决策 7 文档一致），
    其余字段沿用 V1 前端 profile 的 camelCase。
    """

    hometown: Optional[str] = Field(default=None, max_length=20)
    currentCity: Optional[str] = Field(default=None, max_length=20)
    cuisine: Optional[str] = Field(default=None, max_length=20)
    taste: Optional[list[str]] = None
    goals: Optional[list[str]] = None
    avoidHard: Optional[list[str]] = None
    avoidSoft: Optional[list[str]] = None
    budget: Optional[float] = Field(default=None, ge=0)
    mood: Optional[str] = Field(default=None, max_length=20)
    headcount: Optional[int] = Field(default=None, ge=0, le=127)
    diningCompanions: Optional[list[CompanionIn]] = None
    portionSize: Optional[str] = Field(default=None, max_length=5)
    age: Optional[str] = Field(default=None, max_length=10)
    gender: Optional[str] = Field(default=None, max_length=10)
    meal_period: Optional[str] = Field(default=None, max_length=10)


class HistoryIn(BaseModel):
    name: str = Field(min_length=1, max_length=50)
    source: str = Field(default="rule", pattern=r"^(llm|rule|random)$")
    strategy: str = Field(default="exploit", pattern=r"^(exploit|explore|fallback)$")
    reason: Optional[str] = None
