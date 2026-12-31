"""首页快捷提问（V4.7）。

目标：每次打开首页都能看到几条贴近日常生活的随机问题；有大模型可用时由大模型生成一批，
再随机抽取展示；模型不可用 / 超时 / 返回不合法时自动回退到本地日常题库，不阻塞首页。

设计：
- 本地题库 CURATED 共 30+ 条，覆盖一个人吃、聚餐、预算、情绪、身体、时段、减脂、口味等日常场景。
- 有模型配置时调用 llm.complete_json（走统一治理/日志，日志不存 prompt/回复/key），生成 10 条；
  结果进内存缓存池（按身份 + provider + model + base_url 分桶，缓存 30 分钟），每次打开从池里
  随机抽 limit 条，既“每次打开随机”，又避免每次刷新都花钱调用模型。
- 失败结果短暂负缓存 2 分钟，避免模型不可用时每次打开都等超时；换 Key / 换模型后缓存键变化立即重试。
- 只把 {'label', 'text'} 两个短字段返回给前端；前端渲染时转义，不直接写 HTML。
"""

from __future__ import annotations

import random
import re
import threading
import time
from typing import Any

from . import llm, settings
from .auth import current_anon_id, current_user_id

DEFAULT_LIMIT = 5
MAX_LIMIT = 8
GENERATE_COUNT = 10
LLM_POOL_MAX = 12
CACHE_TTL_SECONDS = 30 * 60
FAIL_TTL_SECONDS = 2 * 60

# 本地兜底题库：都是日常会问出口的场景（label 短按钮文案，text 点一下实际发送的话）
CURATED: list[dict[str, str]] = [
    {"label": "一个人随便吃点", "text": "一个人随便吃点，简单实惠就行"},
    {"label": "两个人简单吃", "text": "两个人吃，预算 50 以内，家常一点"},
    {"label": "四个人聚餐", "text": "四个人聚餐，想多点几道菜，有人不吃辣"},
    {"label": "想解压", "text": "今天想解压，想吃点重口过瘾的"},
    {"label": "预算 25 以内", "text": "预算 25 以内，想吃点实惠的"},
    {"label": "胃不舒服", "text": "胃不舒服想喝点暖的、清淡的"},
    {"label": "下班太累", "text": "下班太累了，不想做饭，想吃点省事又热乎的"},
    {"label": "中午带饭", "text": "中午想带饭，有没有不容易坨、凉了也好吃的"},
    {"label": "想吃辣", "text": "今天嘴馋想吃辣，但别太油"},
    {"label": "想吃清淡", "text": "这两天吃腻了，想吃清淡一点的"},
    {"label": "减脂吃啥", "text": "想减脂，有没有低脂高蛋白的推荐？"},
    {"label": "熬夜饿了", "text": "熬夜有点饿了，想垫垫肚子又不想太撑"},
    {"label": "早上来不及", "text": "早上起晚了，有没有十分钟内能搞定的早餐"},
    {"label": "宿舍不开火", "text": "宿舍没锅，想找不用开火就能吃的"},
    {"label": "发工资犒劳", "text": "今天发工资，想稍微吃好一点犒劳自己"},
    {"label": "有点着凉", "text": "有点着凉没胃口，想喝点热汤"},
    {"label": "朋友来家里", "text": "朋友来家里坐坐，想点几道好分享的"},
    {"label": "周末早午餐", "text": "周末睡到中午，想吃顿早午餐"},
    {"label": "不太能吃辣", "text": "想吃川菜但不太能吃辣，有解馋的吗"},
    {"label": "不要香菜", "text": "我不吃香菜，推荐的时候帮我避开一下"},
    {"label": "想喝汤", "text": "想喝点汤汤水水的，暖胃就行"},
    {"label": "想吃面", "text": "今天想吃面，汤面拌面都行"},
    {"label": "下饭菜", "text": "想吃米饭，配个下饭的菜"},
    {"label": "下午茶", "text": "下午有点困，想点个不太甜的下午茶"},
    {"label": "夜宵", "text": "晚上看电影想吃点夜宵，别太油腻"},
    {"label": "不设预算", "text": "今天不设预算，想吃点平时舍不得点的"},
    {"label": "肚子不舒服", "text": "肚子有点不舒服，想吃点热乎温和的"},
    {"label": "和老人吃", "text": "和家里老人一起吃，要软和清淡一点的"},
    {"label": "带小孩吃", "text": "带小孩一起吃，不要辣、少刺的最好"},
    {"label": "赶时间", "text": "等会儿要出门，想找能快速吃完的"},
    {"label": "不太饿", "text": "现在不太饿，想吃点分量小但顶饱的"},
    {"label": "换换口味", "text": "吃腻了常点的那几家，想换换口味"},
    {"label": "月底省钱", "text": "月底了，想吃得实惠一点"},
    {"label": "想吃烧烤", "text": "今晚想吃烧烤，有什么搭配不腻的"},
    {"label": "两三人火锅", "text": "两三个人想吃火锅，别太贵"},
    {"label": "天热没胃口", "text": "天有点热，想吃点爽口开胃的"},
    {"label": "想吃甜口", "text": "今天想吃点香甜的，不要腻"},
    {"label": "一个人做饭", "text": "一个人在家，想简单做个菜"},
]

LLM_SYSTEM = """你是中文美食推荐应用的首页文案助手。你只负责想“用户打开首页时可能随手点的问题”，要贴近中国人真实日常生活，口语、自然、具体，不写广告词、不编品牌、不写夸张营销语、不涉及隐私。只返回严格 JSON 对象，不要解释。"""

LLM_USER = """请想 10 条用户打开美食推荐首页时可能点的快捷问题，覆盖不同日常场景（例如一个人/两个人/同事聚餐、不同预算、心情、身体状态、早中晚夜宵、减脂、口味忌口、赶时间等），不要都围绕同一种情境。
每条包含两个字段：
- label：按钮上的短文案，2~10 个汉字，如“下班太累”“两个人吃”“想吃清淡”；
- text：用户点击后会发出去的一句完整口语化需求，12~40 个汉字，可以带人数/预算/口味/忌口等具体条件。
只返回如下格式的合法 JSON：{"items":[{"label":"...","text":"..."}]}"""

_CACHE_LOCK = threading.Lock()
_CACHE: dict[tuple, dict[str, Any]] = {}
_RANDOM = random.SystemRandom()


def _clean_line(value: Any, max_len: int) -> str:
    if not isinstance(value, str):
        return ""
    s = value.replace("\r", " ").replace("\n", " ").strip()
    s = re.sub(r"\s+", " ", s)
    s = s.strip(" \"'“”‘’`")
    s = re.sub(r"^\s*(?:\d+|[一二三四五六七八九十]+)\s*[.、)）]\s*", "", s)
    if any(ch in s for ch in ("<", ">", "{", "}", "\\", "http://", "https://")):
        return ""
    return s[:max_len].strip()


def sanitize_items(raw: Any, limit: int = LLM_POOL_MAX) -> list[dict[str, str]]:
    """严格清洗模型返回的快捷问题：限长、去重、过滤异常内容；不合法条目直接丢弃。"""
    if isinstance(raw, dict) and isinstance(raw.get("items"), list):
        seq = raw["items"]
    elif isinstance(raw, list):
        seq = raw
    else:
        return []
    out: list[dict[str, str]] = []
    seen_text: set[str] = set()
    seen_label: set[str] = set()
    for item in seq:
        if isinstance(item, dict):
            label = _clean_line(item.get("label"), 12)
            text = _clean_line(item.get("text"), 60)
        elif isinstance(item, str):
            text = _clean_line(item, 60)
            label = text[:10]
        else:
            continue
        if len(text) < 4 or len(label) < 2:
            continue
        if text in seen_text or label in seen_label:
            continue
        seen_text.add(text)
        seen_label.add(label)
        out.append({"label": label, "text": text})
        if len(out) >= limit:
            break
    return out


def _sample(pool: list[dict[str, str]], limit: int) -> list[dict[str, str]]:
    n = min(limit, len(pool))
    return [dict(x) for x in _RANDOM.sample(pool, n)] if n > 0 else []


def _cache_key(rt: dict) -> tuple:
    uid = current_user_id.get()
    if uid is not None:
        owner = f"u:{uid}"
    else:
        owner = f"a:{current_anon_id.get() or 'default'}"
    return (
        owner,
        (rt.get("provider") or "").lower(),
        rt.get("model") or "",
        rt.get("base_url") or "",
        bool(rt.get("api_key")),
    )


def _cache_get(key: tuple) -> dict | None:
    now = time.monotonic()
    with _CACHE_LOCK:
        item = _CACHE.get(key)
        if not item:
            return None
        if item.get("expires_at", 0) <= now:
            _CACHE.pop(key, None)
            return None
        return item


def _cache_set(key: tuple, items: list[dict[str, str]], ttl: int, source: str = "curated") -> None:
    now = time.monotonic()
    with _CACHE_LOCK:
        # 简单清理过期条目，防止长期运行内存增长
        for k in [k for k, v in _CACHE.items() if v.get("expires_at", 0) <= now]:
            _CACHE.pop(k, None)
        _CACHE[key] = {
            "items": [dict(x) for x in items],
            "source": source,
            "expires_at": now + ttl,
        }


def clear_cache() -> None:
    """清空生成缓存（测试/模型配置切换时可调用）。"""
    with _CACHE_LOCK:
        _CACHE.clear()


def _generate_from_llm(rt: dict) -> list[dict[str, str]]:
    provider = (rt.get("provider") or "").lower()
    if provider == "mock":
        timeout = 2.0
    elif provider == "ollama":
        # 本地 7B 首次加载可能较慢，给 20s；失败仍进 2 分钟负缓存，避免每次打开都等超时
        timeout = 20.0
    else:
        timeout = 8.0
    # mock 模式下 complete_json 会用 meta["fallback"] 返回确定性结果
    meta = {"fallback": {"items": _sample(CURATED, GENERATE_COUNT)}}
    data = llm.complete_json(LLM_SYSTEM, LLM_USER, meta=meta, purpose="home_prompts", timeout=timeout)
    return sanitize_items(data, LLM_POOL_MAX)


def pick_home_prompts(limit: int = DEFAULT_LIMIT) -> dict:
    """返回首页快捷问题：优先从模型生成池随机抽，失败/无模型从本地题库随机抽。"""
    limit = max(1, min(int(limit or DEFAULT_LIMIT), MAX_LIMIT))
    try:
        rt = settings.get_llm_runtime()
    except Exception:
        rt = {}
    key = _cache_key(rt)
    cached = _cache_get(key)
    source = "curated"
    pool: list[dict[str, str]] = []
    if cached is not None:
        pool = cached.get("items") or []
        source = cached.get("source") or "curated"
        if not pool:
            # 负缓存：短时间内模型不可用，直接回退本地题库
            return {"items": _sample(CURATED, limit), "source": "curated"}
    else:
        generated: list[dict[str, str]] = []
        try:
            generated = _generate_from_llm(rt)
        except Exception as exc:
            # 只输出错误码，绝不打印 prompt/回复/Key
            code = getattr(exc, "error_code", "") or type(exc).__name__
            print(f"[home_prompts] 模型生成快捷问题失败，回退本地题库：{code}")
        if generated:
            # 模型生成不足 5 条时用本地题库补齐，保证首页有足够按钮可点
            chosen = list(generated)
            seen = {x["text"] for x in chosen}
            if len(chosen) < max(limit, DEFAULT_LIMIT):
                for item in _sample(CURATED, len(CURATED)):
                    if item["text"] not in seen:
                        chosen.append(item)
                        seen.add(item["text"])
                    if len(chosen) >= max(limit + 2, LLM_POOL_MAX):
                        break
            pool = chosen
            source = "llm"
            _cache_set(key, pool, CACHE_TTL_SECONDS, source="llm")
        else:
            _cache_set(key, [], FAIL_TTL_SECONDS, source="curated")
    if not pool:
        pool = list(CURATED)
        source = "curated"
    return {"items": _sample(pool, limit), "source": source}
