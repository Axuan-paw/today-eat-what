"""对话推荐路由：POST /api/chat/recommend、POST /api/chat/feedback

V4（M4-b~d）流程：
1) 读当前用户画像 + 全部可见菜（fetch_dishes）
2) 规则解析本轮临时意图（预算/菜系/口味/目标/时段/人数/忌口/换一批/问理由）；
   仅规则没抓到条件、消息较复杂且使用真实模型时，才补一次 LLM 意图解析
3) 用「本次请求画像」过滤候选（严格限制→预算→菜系→兜底 逐级放宽，硬忌口不放松）
4) 规则分级预筛候选（档内随机、避开最近展示），真实模型候选数：本地 Ollama 18 道、云端 40 道
5) 拼 prompt（带最近对话 + 本轮临时条件）→ LLM 选 3+1；任何失败回退规则
6) 追问「为什么/辣不辣/多少钱」走解释分支（LLM 失败回退规则解释）
不记录聊天原文，不写 pick_history；反馈只记菜名 + 动作 + 来源。
"""

from __future__ import annotations

from fastapi import APIRouter, HTTPException, Query
from pydantic import BaseModel, Field

from .. import db, home_prompts, intent, llm, prompts, rules, settings
from ..repo import fetch_dishes
from .profile import _current_user_id, _get_profile

router = APIRouter(prefix="/api/chat", tags=["chat"])

MAX_CANDIDATES = 40
LOCAL_MAX_CANDIDATES = 18
MAX_TOP = 3
MAX_CONVERSATION_TURNS = 6
VALID_FEEDBACK_ACTIONS = {"accept", "skip", "another"}


class ChatIn(BaseModel):
    message: str = Field(min_length=1, max_length=500)
    opts: dict = Field(default_factory=dict)


class FeedbackIn(BaseModel):
    action: str = Field(min_length=1, max_length=16)
    dish_name: str | None = Field(default=None, max_length=80)
    source: str | None = Field(default=None, max_length=16)


@router.get("/home-prompts", summary="首页快捷提问：随机日常问题（有大模型时由模型生成一批后随机抽取）")
def home_prompts_route(limit: int = Query(home_prompts.DEFAULT_LIMIT, ge=1, le=home_prompts.MAX_LIMIT)):
    return home_prompts.pick_home_prompts(limit)


def _empty_menu_response() -> dict:
    return {
        "dish": None,
        "reason": "菜单是空的，先添加几道菜",
        "source": "none",
        "strategy": "fallback",
        "debug": {"score": None, "hits": []},
        "top": [],
        "explore": None,
        "reply": "菜单里还没有能推荐的菜，先去「管理」里添几道喜欢的吧，回来我再帮你挑。",
        "model": None,
    }


def _fallback(profile: dict, dishes: list[dict], opts: dict, err: Exception | None = None,
              runtime: dict | None = None) -> dict:
    """模型不可用/校验失败时的规则回退（与 /api/recommend 同结构 + reply/model）。

    V4.2：未接入 Key 默认本地 Ollama；本地不可用时回退规则引擎，并明确提示接入 API Key。
    """
    res = dict(rules.recommend(profile, dishes, opts or {}))
    if res.get("source") == "none" or res.get("dish") is None:
        return _empty_menu_response()
    top = res.get("top") or []
    reason_text = (top[0].get("reason") if top else None) or res.get("reason") or ""
    rt = runtime or {}
    provider = (rt.get("provider") or "").lower()
    err_code = getattr(err, "error_code", "") or ""
    if provider == "ollama":
        res["fallback_reason"] = "local_unavailable"
        res["reply"] = (
            "本地模型未启动或连接失败，已先用规则引擎为你推荐：" + reason_text
            + "；可在设置页接入 API Key（DeepSeek / Kimi / OpenAI）启用大模型，或启动本地 Ollama 后重试。"
        )
    elif err_code == "not_configured" or (provider not in ("mock", "ollama") and not (rt.get("api_key") or "")):
        res["fallback_reason"] = "not_configured"
        res["reply"] = (
            "当前模型未配置 API Key，已先用规则引擎为你推荐：" + reason_text
            + "；可在设置页接入 Key 启用大模型，或切换为本地 Ollama。"
        )
    elif err is not None and "限流" in str(err):
        res["fallback_reason"] = "rate_limited"
        res["reply"] = "模型暂时不可用（模型调用受限流，请稍后再试），先用规则为你推荐：" + reason_text
    else:
        res["fallback_reason"] = "model_unavailable"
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


def _sanitize_conversation(raw) -> list[dict]:
    """只保留最近 6 条 user/assistant 文本，每条最多 300 字；不存储、不信任其他字段。"""
    if not isinstance(raw, list):
        return []
    out: list[dict] = []
    for item in raw[-MAX_CONVERSATION_TURNS * 2:]:
        if not isinstance(item, dict):
            continue
        role = item.get("role")
        content = item.get("content")
        if role not in ("user", "assistant") or not isinstance(content, str):
            continue
        content = content.strip()
        if not content:
            continue
        out.append({"role": role, "content": content[:300]})
    return out[-MAX_CONVERSATION_TURNS:]


def _sanitize_last_recommendation(raw) -> dict:
    if not isinstance(raw, dict):
        return {}
    dish_name = raw.get("dish_name")
    reason = raw.get("reason")
    hits = raw.get("hits")
    top = raw.get("top")
    out: dict = {}
    if isinstance(dish_name, str) and dish_name.strip():
        out["dish_name"] = dish_name.strip()[:60]
    if isinstance(reason, str) and reason.strip():
        out["reason"] = reason.strip()[:240]
    if isinstance(hits, list):
        out["hits"] = [str(h)[:60] for h in hits[:6] if isinstance(h, (str, int, float))]
    if isinstance(top, list):
        out["top"] = [str(n)[:60] for n in top[:6] if isinstance(n, str) and n.strip()]
    if isinstance(raw.get("source"), str) and raw.get("source") in ("llm", "rule"):
        out["source"] = raw["source"]
    return out


def _clock_context(profile: dict, parsed: dict, opts: dict) -> tuple[dict, dict]:
    """按本机时间推断本餐时段：本轮明说 > 长期画像手选 > 本机时钟。

    自动推断只进入本次 eff_profile，不写回画像，也不出现在「本轮临时条件」里。
    """
    clock = intent.parse_local_clock(opts)
    auto_applied = False
    seed = profile
    if not parsed.get("meal_period") and not profile.get("meal_period"):
        seed = dict(profile)
        seed["meal_period"] = clock["meal_period"]
        auto_applied = True
    clock["auto_applied"] = auto_applied
    return seed, clock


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
                "reason": reason[:80],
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
            "reason": ereason[:80],
            "score": score_map[eid]["score"],
            "hits": score_map[eid]["hits"],
            "tier": score_map[eid].get("tier"),
        }

    # 小模型偶尔只给 1~2 道主推（prompt 要求候选≥3 时正好 3 道）：从候选里按既有顺序补齐，
    # 保证前端 3+1 契约；只从候选池取菜，不编造菜品，理由用规则命中生成。
    target_top = min(MAX_TOP, len(cand_map))
    if len(top_entries) < target_top:
        used_ids = {e["dish"].get("id") for e in top_entries}
        explore_id = explore_entry["dish"].get("id") if explore_entry else None
        for did, dish in cand_map.items():
            if len(top_entries) >= target_top:
                break
            if did in used_ids or did == explore_id:
                continue
            meta = score_map[did]
            top_entries.append(
                {
                    "dish": dish,
                    "reason": rules.build_reason(meta.get("hits") or [], "exploit"),
                    "score": meta.get("score", 0),
                    "hits": meta.get("hits") or [],
                    "tier": meta.get("tier"),
                }
            )
            used_ids.add(did)
        if len(top_entries) < target_top:
            for did, dish in cand_map.items():
                if len(top_entries) >= target_top:
                    break
                if did in used_ids:
                    continue
                meta = score_map[did]
                top_entries.append(
                    {
                        "dish": dish,
                        "reason": rules.build_reason(meta.get("hits") or [], "exploit"),
                        "score": meta.get("score", 0),
                        "hits": meta.get("hits") or [],
                        "tier": meta.get("tier"),
                    }
                )
                used_ids.add(did)

    # 模型不按档位约束选（没选出优秀档）时兜底：用候选里第一道优秀替换 top 最后一条，
    # 保证「有优秀候选时主推必含优秀」；理由用规则命中生成，不编造菜品信息。
    # 注意：先做优秀替换、再做 explore 去重/兜底，否则 explore 先挑到的那道优秀会被替换进 top，
    # 导致 top 与 explore 出现同一道菜（DSH 复查 2026-12-31 指出的 bug）。
    if top_entries and not any(e.get("tier") == "excellent" for e in top_entries):
        used_ids = {e["dish"].get("id") for e in top_entries}
        explore_id = explore_entry["dish"].get("id") if explore_entry else None
        chosen = None
        # 优先选不与当前 explore 冲突的优秀候选；若唯一优秀正是 explore，则允许换位后再重选 explore
        for did, dish in cand_map.items():
            meta = score_map.get(did) or {}
            if meta.get("tier") == "excellent" and did not in used_ids and did != explore_id:
                chosen = did
                break
        if chosen is None:
            for did, dish in cand_map.items():
                meta = score_map.get(did) or {}
                if meta.get("tier") == "excellent" and did not in used_ids:
                    chosen = did
                    break
        if chosen is not None:
            meta = score_map.get(chosen) or {}
            top_entries[-1] = {
                "dish": cand_map[chosen],
                "reason": rules.build_reason(meta.get("hits") or [], "exploit"),
                "score": meta.get("score", 0),
                "hits": meta.get("hits") or [],
                "tier": "excellent",
            }
    # 第 1 道主推优先优秀：若模型把优秀放在后面，把它换到 top[0]（菜与理由一起移动）
    if top_entries and top_entries[0].get("tier") != "excellent":
        for i, entry in enumerate(top_entries):
            if entry.get("tier") == "excellent":
                top_entries[0], top_entries[i] = top_entries[i], top_entries[0]
                break

    # explore 必须与最终 top 不重复；若模型漏给 explore 或被优秀替换挤掉，再从候选里补 1 道
    final_top_ids = {e["dish"].get("id") for e in top_entries}
    if explore_entry is not None and explore_entry["dish"].get("id") in final_top_ids:
        explore_entry = None
    if explore_entry is None and len(cand_map) >= 4:
        # 小模型常忽略可选的 explore 字段：候选≥4 时从候选里补 1 道不在最终 top 里的惊喜菜，
        # 保证前端始终是 3+1；这不是编造（必须来自候选），也不影响 top/dish=top[0]。
        for did in cand_map:
            if did not in final_top_ids:
                meta = score_map[did]
                explore_entry = {
                    "dish": cand_map[did],
                    "reason": "换换口味，试试这道没吃过的",
                    "score": meta["score"],
                    "hits": meta["hits"],
                    "tier": meta.get("tier"),
                }
                break

    reply = data.get("reply")
    reply = reply.strip() if isinstance(reply, str) else ""
    if not reply:
        reply = "已经按你现在的口味和预算挑好了，先看看有没有想吃的；不太合胃口可以换一批，或者告诉我偏好的方向，我再调整。"
    reply = reply[:300]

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


def _intent_summary(parsed: dict, relaxed: list[str] | None, used_llm: bool) -> dict:
    applied = intent.describe_applied(parsed)
    constraints = {}
    for k in ("cuisine", "budget", "taste", "type", "goals", "meal_period", "headcount", "avoid_hard", "max_spicy", "exclude_heavy", "prefer_cheap"):
        v = parsed.get(k)
        if v is None or v is False or v == []:
            continue
        constraints[k] = v
    # 注意：0 是有效值（不辣 max_spicy=0），不能用 not v / v in (..., False) 判断
    return {
        "action": parsed.get("action") or "recommend",
        "applied": applied,
        "relaxed": list(dict.fromkeys(relaxed or [])),
        "used_llm": bool(used_llm),
        "constraints": constraints,
    }


def _resolve_intent(message: str, opts: dict, runtime: dict) -> tuple[dict, bool]:
    """规则解析为主；满足条件时用 LLM 补充没抓到的条件（模型失败静默忽略）。"""
    parsed = intent.parse_intent(message)
    if parsed.get("action") == "explain":
        return parsed, False
    provider = (runtime.get("provider") or "").lower()
    force = bool(opts.get("forceLlmIntent") or opts.get("force_llm_intent"))
    if not intent.should_try_llm_intent(parsed, message, provider, force=force):
        return parsed, False
    try:
        conv = _sanitize_conversation(opts.get("conversation"))
        timeout = 120 if provider == "ollama" else 15
        data = llm.complete_json(
            prompts.SYSTEM_INTENT,
            prompts.build_intent_user(message, conv),
            meta={"fallback": parsed},
            purpose="intent",
            timeout=timeout,
        )
        merged = intent.merge_llm_intent(parsed, data if isinstance(data, dict) else {})
        return merged, True
    except Exception:
        return parsed, False


def _rule_explain(last: dict, dish_detail: dict | None) -> str:
    name = last.get("dish_name")
    if not name:
        return "我还没有上一轮推荐可以解释。先说说口味、预算或想吃什么，我挑一轮，再具体说为什么。"
    parts = [f"上一轮主推「{name}」"]
    if last.get("reason"):
        parts.append("推荐理由：" + str(last["reason"]))
    elif dish_detail:
        tags = "、".join(str(t) for t in (dish_detail.get("tags") or [])[:3])
        if tags:
            parts.append("菜品标签：" + tags)
    details: list[str] = []
    if dish_detail:
        if dish_detail.get("price") is not None:
            details.append(f"参考价 {float(dish_detail['price']):g} 元")
        if dish_detail.get("spicy") is not None:
            details.append(f"辣度 {dish_detail['spicy']}")
        if dish_detail.get("calories") is not None:
            details.append(f"约 {dish_detail['calories']} kcal")
    if details:
        parts.append("菜品信息：" + "，".join(details))
    return "；".join(parts)[:240]


def _explain_reply(profile: dict, message: str, opts: dict, dishes: list[dict], parsed: dict) -> dict:
    last = _sanitize_last_recommendation(opts.get("lastRecommendation") or opts.get("last_recommendation"))
    conv = _sanitize_conversation(opts.get("conversation"))
    dish_detail = None
    if last.get("dish_name"):
        dish_detail = next((d for d in dishes if d.get("name") == last["dish_name"]), None)
    rule_reply = _rule_explain(last, dish_detail)
    runtime = settings.get_llm_runtime()
    provider = (runtime.get("provider") or "").lower()
    timeout = 120 if provider == "ollama" else 15
    reply = rule_reply
    source = "rule"
    model = None
    explain_failed = False
    if last.get("dish_name"):
        try:
            data = llm.complete_json(
                prompts.SYSTEM_EXPLAIN,
                prompts.build_explain_user(message, profile, last, conv, dish_detail),
                meta={"fallback": {"reply": rule_reply}},
                purpose="explain",
                timeout=timeout,
            )
            llm_reply = data.get("reply") if isinstance(data, dict) else None
            if isinstance(llm_reply, str) and llm_reply.strip():
                reply = llm_reply.strip()[:300]
                source = "llm"
                model = runtime.get("model") or None
        except Exception:
            explain_failed = True
    if source == "rule" and last.get("dish_name") and provider == "ollama" and explain_failed:
        reply = (rule_reply + "（本地模型暂时不可用，已使用规则解释；可在设置页接入 API Key 启用大模型）")[:240]
    return {
        "dish": None,
        "reason": reply,
        "source": source,
        "strategy": "explain",
        "debug": {"score": None, "hits": last.get("hits") or []},
        "top": [],
        "explore": None,
        "reply": reply,
        "model": model,
        "intent": _intent_summary(parsed, [], False),
    }


@router.post("/recommend", summary="对话式推荐：意图解析→临时条件过滤→规则预筛→LLM 选 3+1→失败回退规则")
def chat_recommend(req: ChatIn):
    message = (req.message or "").strip()
    if not message:
        return _empty_menu_response()
    opts = req.opts or {}
    runtime = settings.get_llm_runtime()
    provider = (runtime.get("provider") or "").lower()

    with db.cursor() as cur:
        profile = _get_profile(cur)
        me = _current_user_id(cur)
        dishes = fetch_dishes(cur, me=me, include_mine=True)

    parsed, llm_intent_used = _resolve_intent(message, opts, runtime)

    # 追问上一轮推荐：为什么 / 辣不辣 / 多少钱
    if parsed.get("action") == "explain":
        return _explain_reply(profile, message, opts, dishes, parsed)

    # 临时条件过滤候选；无结果逐级放宽（硬忌口不放松）
    # V4.5：未设置本餐时段时，按前端传入的本机时间自动推断（只作用于本次请求）
    profile_seed, clock = _clock_context(profile, parsed, opts)
    pool, eff_profile, relaxed = intent.build_pool(dishes, profile_seed, parsed)
    intent_info = _intent_summary(parsed, relaxed, llm_intent_used)
    if not pool:
        base = _empty_menu_response()
        base["intent"] = intent_info
        base["clock"] = clock
        return base

    avoid = rules.merge_avoid(eff_profile)
    scored = [{"dish": d, **rules.score_dish(d, eff_profile, avoid)} for d in pool]
    scored = [s for s in scored if not s.get("rejected")]
    if not scored:
        base = _empty_menu_response()
        base["intent"] = intent_info
        base["clock"] = clock
        return base

    qualified_all = rules.qualified_scored(scored, eff_profile)
    limit = LOCAL_MAX_CANDIDATES if provider == "ollama" else MAX_CANDIDATES
    top_scored = rules.candidate_scored(
        scored,
        eff_profile,
        recent_shown=opts.get("recentShown") or opts.get("recent_shown") or [],
        history=opts.get("history") or [],
        limit=limit,
    )
    if not top_scored:
        base = _empty_menu_response()
        base["intent"] = intent_info
        base["clock"] = clock
        return base

    # 候选顺序按 优秀→标准→合格 轮转（档内随机），并把档位传给 prompt 供模型均衡挑选
    candidates = [{"id": s["dish"]["id"], "dish": s["dish"], "tier": s.get("tier")} for s in top_scored]
    cand_map = {s["dish"]["id"]: s["dish"] for s in top_scored}
    score_map = {s["dish"]["id"]: {"score": s["score"], "hits": s["hits"], "tier": s.get("tier")} for s in top_scored}
    conversation = _sanitize_conversation(opts.get("conversation"))

    try:
        user_prompt = prompts.build_chat_user(
            message,
            eff_profile,
            candidates,
            conversation=conversation,
            intent_notes=intent.describe_applied(parsed),
        )
        timeout = 120 if provider == "ollama" else 20
        data = llm.complete_json(
            prompts.SYSTEM_CHAT,
            user_prompt,
            meta={"candidates": candidates},
            purpose="chat",
            timeout=timeout,
        )
        result = _parse_llm_result(data, cand_map, score_map, pool_size=len(qualified_all))
        result["model"] = runtime.get("model") or None
        result["intent"] = intent_info
        result["clock"] = clock
        return result
    except Exception as exc:
        fb = _fallback(eff_profile, pool, opts, err=exc, runtime=runtime)
        fb["intent"] = intent_info
        fb["clock"] = clock
        return fb


@router.post("/feedback", summary="记录推荐反馈（accept/skip/another；不存对话原文）")
def chat_feedback(req: FeedbackIn):
    action = (req.action or "").strip().lower()
    if action not in VALID_FEEDBACK_ACTIONS:
        raise HTTPException(status_code=422, detail="action 只能是 accept / skip / another")
    name = (req.dish_name or "").strip()
    if action in ("accept", "skip") and not name:
        raise HTTPException(status_code=422, detail="accept / skip 需要 dish_name")
    source = req.source if req.source in ("llm", "rule", "random") else None

    with db.cursor(commit=True) as cur:
        uid = _current_user_id(cur)
        did = None
        if name:
            cur.execute(
                "SELECT id FROM dishes WHERE name = %s AND (owner_id IS NULL OR owner_id = %s)",
                (name, uid),
            )
            row = cur.fetchone()
            if row:
                did = row["id"]
            elif action in ("accept", "skip"):
                raise HTTPException(status_code=404, detail=f"找不到菜品「{name}」")
        cur.execute(
            "INSERT INTO recommendation_feedback (user_id, dish_id, dish_name, action, source) "
            "VALUES (%s, %s, %s, %s, %s)",
            (uid, did, name[:80], action, source),
        )
        fid = cur.lastrowid
    return {"ok": True, "id": int(fid)}
