"""v10 回复语气与长度测试（不依赖数据库/服务）：提示词口径 + 解析截断上限。

覆盖：
1. SYSTEM_CHAT：温和平实/有温度/有分寸（不冒充真人、不编造经历、不过度亲昵、不刻意接地气），且明确去模板化、不偏不倚；回复长度 3~6 句 / 90~220 字
2. SYSTEM_EXPLAIN：解释追问同样自然有温度、去模板化、不偏不倚，2~5 句 / 80~220 字，不编造未给出的菜品信息
3. _parse_llm_result：180 字以上的长 reply 不被旧 160 字上限截断；超过 300 字才截断
4. 模型漏给 reply / 空菜单回退文案也保持自然、不再只有一句冷冰冰的话

跑法（仓库根目录）：
    backend\\.venv\\Scripts\\python.exe tests\\v10-reply-tone-test.py
"""

from __future__ import annotations

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "backend"))

from app import prompts  # noqa: E402
from app.routers import chat  # noqa: E402

if hasattr(sys.stdout, "reconfigure"):
    sys.stdout.reconfigure(encoding="utf-8")

RESULTS: list[tuple[str, bool, str]] = []


def check(name: str, cond: bool, note: str = "") -> None:
    RESULTS.append((name, bool(cond), note))
    print(("PASS" if cond else "FAIL") + " | " + name + ((" | " + note) if note else ""))


def main() -> int:
    sys_chat = prompts.SYSTEM_CHAT
    sys_explain = prompts.SYSTEM_EXPLAIN

    check(
        "SYSTEM_CHAT：温和平实有温度，保持 AI 助手分寸（不冒充真人/不编造经历/不过度亲昵/不刻意接地气）",
        ("有温度" in sys_chat or "暖心" in sys_chat)
        and "不过分热络" in sys_chat
        and "不冒充真人" in sys_chat
        and "不编造自己的经历" in sys_chat
        and "过度亲昵" in sys_chat
        and "客服套话" in sys_chat
        and "不刻意装得“接地气”" in sys_chat,
        f"len={len(sys_chat)}",
    )
    check(
        "SYSTEM_CHAT：明确去模板化、结构自由、不偏不倚",
        "不要套模板" in sys_chat and "三段式" in sys_chat and "结构随对话内容自由变化" in sys_chat
        and "不偏不倚" in sys_chat and "不替用户做决定" in sys_chat
        and "不把某道菜夸成唯一答案" in sys_chat,
        f"len={len(sys_chat)}",
    )
    check(
        "SYSTEM_CHAT：理由 20~45 字、reply 3~6 句约 90~220 字（上限 300），去掉旧的短限制",
        "20~45 字" in sys_chat and "3~6 句" in sys_chat and "90~220 字" in sys_chat
        and "不超过 300 字" in sys_chat
        and "不超过 30 字" not in sys_chat and "不超过 50 字" not in sys_chat,
        f"len={len(sys_chat)}",
    )
    check(
        "SYSTEM_CHAT：保留档位/候选/多轮换新等硬约束，不因语气调整丢失",
        "不要重复推同一道菜" in sys_chat and "最近对话" in sys_chat and "只能从【候选菜】里挑选" in sys_chat
        and "explore" in sys_chat and "合法 JSON" in sys_chat,
    )
    check(
        "SYSTEM_EXPLAIN：2~5 句约 80~220 字、自然有温度、去模板化且不偏不倚，不编造未给出信息",
        "70~180 字" not in sys_explain and "80~220 字" in sys_explain and "2~5 句" in sys_explain
        and "有温度" in sys_explain and "不要编造没给出的菜品信息" in sys_explain
        and "不用固定结构" in sys_explain and "不偏不倚" in sys_explain and "不替用户做决定" in sys_explain
        and "不超过 120 字" not in sys_explain,
        f"len={len(sys_explain)}",
    )

    dish = {"id": 1, "name": "测试菜", "cuisine": "川湘", "price": 20, "tags": []}
    cand_map = {1: dish}
    score_map = {1: {"score": 80, "hits": ["测试命中"], "tier": "excellent"}}
    long_reply = "今天辛苦啦。" + ("这道菜热乎又下饭。" * 25) + "不合适就换一批。"
    long_reply = long_reply[:220]
    parsed_long = chat._parse_llm_result(
        {"top": [{"dish_id": 1, "reason": "暖暖胃"}], "explore": None, "reply": long_reply},
        cand_map, score_map, pool_size=1,
    )
    check(
        "长回复不被旧 160 字上限截断（220 字保留）",
        len(long_reply) == 220 and parsed_long["reply"] == long_reply and len(parsed_long["reply"]) == 220,
        f"len={len(parsed_long['reply'])}",
    )
    huge_reply = "开" * 400
    parsed_huge = chat._parse_llm_result(
        {"top": [{"dish_id": 1, "reason": "香"}], "explore": None, "reply": huge_reply},
        cand_map, score_map, pool_size=1,
    )
    check("超长回复仍兜底截断到 300 字", len(parsed_huge["reply"]) == 300, f"len={len(parsed_huge['reply'])}")
    parsed_empty = chat._parse_llm_result(
        {"top": [{"dish_id": 1, "reason": "香"}], "explore": None, "reply": ""},
        cand_map, score_map, pool_size=1,
    )
    check(
        "模型漏给 reply 时的默认文案更自然且不只是一句",
        len(parsed_empty["reply"]) >= 30 and "换一批" in parsed_empty["reply"],
        f"reply={parsed_empty['reply']}",
    )
    empty_menu = chat._empty_menu_response()
    check(
        "空菜单回退文案更自然（保留引导添加菜品）",
        len(empty_menu.get("reply") or "") >= 20 and "添" in empty_menu["reply"],
        f"reply={empty_menu['reply']}",
    )

    passed = sum(1 for _, ok, _ in RESULTS if ok)
    print(f"\n合计 {passed}/{len(RESULTS)} 通过")
    return 0 if passed == len(RESULTS) else 1


if __name__ == "__main__":
    sys.exit(main())
