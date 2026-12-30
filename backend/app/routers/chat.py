"""对话推荐路由：POST /api/chat/recommend

流程（docs/33 §4.3、docs/34 §3.1）：
1) 读当前用户画像 + 全部可见菜（fetch_dishes）
2) 规则预筛：filter_dishes（硬忌口过滤）→ 空则放宽预算再筛 → score_dish 打分 → 取合格池随机 40 道作为候选
3) 拼 prompt（prompts.py）→ llm.complete_json(SYSTEM_CHAT, user, meta={"candidates": ...})
4) 校验模型输出：top 1~3 条、dish_id 必须在候选 id 集合内且不重复；explore 非 null 时也在候选里且不与 top 重复
5) 任一步失败（无 key/超时/HTTP 错/坏 JSON/校验失败）→ 回退 rules.recommend，source 保持 rule/none，model=None
不记录聊天原文，不写 pick_history。
"""

from __future__ import annotations

import random

from fastapi import APIRouter
from pydantic import BaseModel, Field

from .. import db, llm, prompts, rules
from ..repo import fetch_dishes
from .profile import _current_user_id, _get_profile

router = APIRouter(prefix="/api/chat", tags=["chat"])

MAX_CANDIDATES = 40
MAX_TOP = 3


class ChatIn(BaseModel):
    message: str = Field(min_length=1, max_length=500)
    opts: dict = Field(default_factory=dict)


def _empty_menu_response() -> dict:
    return {
        "dish": None,
        "reason": "菜单是空的，先添加几道菜",
        "source": "none",
        "strategy": "fallback",
        "debug": {"score": None, "hits": []},
        "top": [],
        "explore": None,
        "reply": "菜单里没有可推荐的菜，先添加几道菜吧。",
        "model": None,
    }


def _fallback(profile: dict, dishes: list[dict], opts: dict, err: Exception | None = None) -> dict:
    """模型不可用/校验失败时的规则回退（与 /api/recommend 同结构 + reply/model）。"""
    res = dict(rules.recommend(profile, dishes, opts or {}))
    if res.get("source") == "none" or res.get("dish") is None:
        base = _empty_menu_response()
        return base
    # 对话回复文案对齐 top[0]（3+1 第一张卡），避免随机 top 与文案指向不同菜
    top = res.get("top") or []
    reason_text = (top[0].get("reason") if top else None) or res.get("reason") or ""
    if err is not None and "限流" in str(err):
        res["reply"] = "模型暂时不可用（模型调用受限流，请稍后再试），先用规则为你推荐：" + reason_text
    else:
        res["reply"] = "模型暂时不可用，先用规则为你推荐：" + reason_text
    res["model"] = None
    return res


def _as_int_id(value) -> int | None:
    if isinstance(value, bool):
        return None
    if isinstance(value, int):
        return value
    if isinstance(value, str) and value.strip().isdigit():
        return int(value.strip())
    return None


def _parse_llm_result(data: dict, cand_map: dict[int, dict], score_map: dict[int, dict], pool_size: int | None = None) -> dict:
    """校验模型 JSON；不合法抛 ValueError（由上层回退规则）。"""
    if not isinstance(data, dict):
        raise ValueError("模型返回不是 JSON 对象")
    raw_top = data.get("top")
    if not isinstance(raw_top, list) or not (1 <= len(raw_top) <= MAX_TOP):
        raise ValueError("top 必须是 1~3 条")

    top_entries: list[dict] = []
    seen_ids: set[int] = set()
    for item in raw_top:
        if not isinstance(item, dict):
            raise ValueError("top 条目必须是对象")
        did = _as_int_id(item.get("dish_id"))
        if did is None or did not in cand_map:
            raise ValueError(f"top 里的 dish_id 不在候选中：{item.get('dish_id')!r}")
        if did in seen_ids:
            raise ValueError(f"top 里 dish_id 重复：{did}")
        seen_ids.add(did)
        reason = item.get("reason")
        reason = reason.strip() if isinstance(reason, str) else ""
        if not reason:
            reason = "模型没有给出理由，但它很适合你"
        top_entries.append(
            {
                "dish": cand_map[did],
                "reason": reason,
                "score": score_map[did]["score"],
                "hits": score_map[did]["hits"],
                "tier": score_map[did].get("tier"),
            }
        )

    explore_entry = None
    raw_explore = data.get("explore")
    if raw_explore is not None:
        if not isinstance(raw_explore, dict):
            raise ValueError("explore 必须是对象或 null")
        eid = _as_int_id(raw_explore.get("dish_id"))
        if eid is None or eid not in cand_map:
            raise ValueError(f"explore 里的 dish_id 不在候选中：{raw_explore.get('dish_id')!r}")
        if eid in seen_ids:
            raise ValueError(f"explore 不能与 top 重复：{eid}")
        ereason = raw_explore.get("reason")
        ereason = ereason.strip() if isinstance(ereason, str) else ""
        if not ereason:
            ereason = "换换口味，试试这道没吃过的"
        explore_entry = {
            "dish": cand_map[eid],
            "reason": ereason,
            "score": score_map[eid]["score"],
            "hits": score_map[eid]["hits"],
            "tier": score_map[eid].get("tier"),
        }

    reply = data.get("reply")
    reply = reply.strip() if isinstance(reply, str) else ""
    if not reply:
        reply = "已为你挑好，看看合不合口味。"

    first = top_entries[0]
    debug = {"score": first["score"], "hits": first["hits"], "tier": first["tier"]}
    if pool_size is not None:
        debug["pool_size"] = pool_size
    return {
        "dish": first["dish"],
        "reason": first["reason"],
        "source": "llm",
        "strategy": "exploit",
        "debug": debug,
        "top": top_entries,
        "explore": explore_entry,
        "reply": reply,
    }


@router.post("/recommend", summary="对话式推荐：规则预筛候选 → LLM 选 3+1 → 失败自动回退规则")
def chat_recommend(req: ChatIn):
    message = (req.message or "").strip()
    if not message:
        return _empty_menu_response()

    with db.cursor() as cur:
        profile = _get_profile(cur)
        me = _current_user_id(cur)
        dishes = fetch_dishes(cur, me=me, include_mine=True)

    # 1) 规则预筛（与 rules.recommend 同口径：硬忌口/菜系/预算；空则放宽预算）
    avoid = rules.merge_avoid(profile)
    pool = rules.filter_dishes(dishes, profile)
    if not pool:
        relaxed = dict(profile)
        relaxed["budget"] = None
        pool = rules.filter_dishes(dishes, relaxed)
    if not pool:
        return _empty_menu_response()

    # 2) 打分后按「优秀/标准/合格」分级候选池（档内随机、尽量避开最近展示过的菜），
    #    最多取 40 道给模型；避免候选永远是固定最高分，也避免多轮推荐同一批菜
    scored = [{"dish": d, **rules.score_dish(d, profile, avoid)} for d in pool]
    scored = [s for s in scored if not s.get("rejected")]
    if not scored:
        return _empty_menu_response()
    opts = req.opts or {}
    qualified_all = rules.qualified_scored(scored, profile)
    top_scored = rules.candidate_scored(
        scored,
        profile,
        recent_shown=opts.get("recentShown") or opts.get("recent_shown") or [],
        history=opts.get("history") or [],
        limit=MAX_CANDIDATES,
    )
    if not top_scored:
        return _empty_menu_response()

    candidates = [{"id": s["dish"]["id"], "dish": s["dish"]} for s in top_scored]
    cand_map = {s["dish"]["id"]: s["dish"] for s in top_scored}
    score_map = {s["dish"]["id"]: {"score": s["score"], "hits": s["hits"], "tier": s.get("tier")} for s in top_scored}

    # 3) 调模型（mock / 真实）；任何失败都回退规则
    try:
        user_prompt = prompts.build_chat_user(message, profile, candidates)
        data = llm.complete_json(prompts.SYSTEM_CHAT, user_prompt, meta={"candidates": candidates})
        result = _parse_llm_result(data, cand_map, score_map, pool_size=len(qualified_all))
        from .. import settings

        result["model"] = settings.get_llm_runtime().get("model") or None
        return result
    except Exception as exc:
        return _fallback(profile, dishes, req.opts or {}, err=exc)
