"""V3 交互优化：规则引擎减脂/增肌口径单测（纯函数，零服务依赖）。

跑法（仓库根目录）：
    backend\\.venv\\Scripts\\python.exe tests\\v3-rules-test.py

覆盖本轮用户反馈：
- 减脂排除油炸/重口/heavy，且理由带具体 kcal（薯条/羊肉串/麻辣豆干不再「适合减脂」）
- 增肌补上 heaviness != heavy（重油高蛋白不再吃满增肌分）
- 前后端一致性由 tests\\v2d-parity.py 校验（12000 组）
退出码 0 = 全过，1 = 有失败。
"""

from __future__ import annotations

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "backend"))

from app import rules  # noqa: E402

if hasattr(sys.stdout, "reconfigure"):
    sys.stdout.reconfigure(encoding="utf-8")

RESULTS: list[tuple[str, bool, str]] = []


def check(name: str, cond: bool, note: str = "") -> None:
    RESULTS.append((name, bool(cond), note))
    print(("PASS" if cond else "FAIL") + " | " + name + ((" | " + note) if note else ""))


def profile(goal: str) -> dict:
    return {
        "cuisine": "不限", "mood": "", "taste": [], "goals": [goal],
        "budget": None, "meal_period": None, "diningCompanions": [],
        "avoidHard": [], "avoidSoft": [],
    }


def score(dish: dict, goal: str) -> dict:
    prof = profile(goal)
    return rules.score_dish(dish, prof, rules.merge_avoid(prof))


def has_reduce_hit(res: dict) -> bool:
    return any("适合减脂" in h for h in res["hits"])


def has_muscle_hit(res: dict) -> bool:
    return any("适合增肌" in h for h in res["hits"])


def main() -> int:
    # 1) 烤红薯：200kcal、非油炸/非重口/light → 应加分且理由带 200kcal
    r = score({
        "name": "烤红薯", "calories": 200, "heaviness": "light", "spicy": 0,
        "tags": ["其他", "清淡", "低脂", "蔬菜", "小食", "早餐", "下午茶", "夜宵"],
        "suitableMood": [], "price": 8,
    }, "减脂")
    check(
        "减脂：烤红薯 200kcal 非油炸/非重口 → 加分且理由带具体热量",
        has_reduce_hit(r) and "热量约200kcal且非油炸，适合减脂" in r["hits"] and r["score"] == 25,
        f"score={r['score']} hits={r['hits']}",
    )

    # 2) 薯条：320kcal 但油炸+重口+medium → 不应给减脂分
    r = score({
        "name": "薯条", "calories": 320, "heaviness": "medium", "spicy": 0,
        "tags": ["西式", "重口", "开心", "下午茶", "夜宵", "油炸", "小食"],
        "suitableMood": [], "price": 12,
    }, "减脂")
    check(
        "减脂：薯条（油炸+重口）→ 不给减脂分、不出现「适合减脂」",
        not has_reduce_hit(r) and r["score"] == 0,
        f"score={r['score']} hits={r['hits']}",
    )

    # 3) 麻辣豆干：160kcal 但带重口+川味+辣 → 不因减脂加分
    r = score({
        "name": "麻辣豆干", "calories": 160, "heaviness": "light", "spicy": 2,
        "tags": ["川湘", "川味", "重口", "辣", "下午茶", "夜宵", "低脂", "小食"],
        "suitableMood": [], "price": 8,
    }, "减脂")
    check(
        "减脂：麻辣豆干（重口）→ 不给减脂分",
        not has_reduce_hit(r) and r["score"] == 0,
        f"score={r['score']} hits={r['hits']}",
    )

    # 4) 羊肉串：260kcal 重口+辣 → 不给减脂分
    r = score({
        "name": "羊肉串", "calories": 260, "heaviness": "medium", "spicy": 2,
        "tags": ["西北", "重口", "辣", "下午茶", "夜宵", "高蛋白", "烧烤"],
        "suitableMood": [], "price": 6,
    }, "减脂")
    check(
        "减脂：羊肉串（重口）→ 不给减脂分",
        not has_reduce_hit(r) and r["score"] == 0,
        f"score={r['score']} hits={r['hits']}",
    )

    # 5) heavy 低热非油炸非重口也不给减脂分（重油川菜等）
    r = score({
        "name": "重油测试菜", "calories": 350, "heaviness": "heavy", "spicy": 0,
        "tags": ["川湘", "辣", "小食"], "suitableMood": [], "price": 20,
    }, "减脂")
    check(
        "减脂：heaviness=heavy → 不给减脂分",
        not has_reduce_hit(r) and r["score"] == 0,
        f"score={r['score']} hits={r['hits']}",
    )

    # 6) 增肌：非油炸高蛋白高热量、非 heavy → +20
    r = score({
        "name": "香煎鸡胸", "calories": 650, "heaviness": "medium", "spicy": 0,
        "tags": ["西式", "高蛋白", "家常菜"], "suitableMood": [], "price": 25,
    }, "增肌")
    check(
        "增肌：高蛋白 650kcal 非油炸非重油 → +20",
        has_muscle_hit(r) and r["score"] == 20,
        f"score={r['score']} hits={r['hits']}",
    )

    # 7) 增肌：heavy 高蛋白高热量（重油川菜/红烧类）→ 不给增肌分
    r = score({
        "name": "重油高蛋白测试菜", "calories": 680, "heaviness": "heavy", "spicy": 0,
        "tags": ["川湘", "高蛋白", "家常菜"], "suitableMood": [], "price": 30,
    }, "增肌")
    check(
        "增肌：heaviness=heavy → 不给增肌分（补上 docs/32 口径）",
        not has_muscle_hit(r) and r["score"] == 0,
        f"score={r['score']} hits={r['hits']}",
    )

    # 8) 增肌：油炸高蛋白 → 不给增肌分（旧回归）
    r = score({
        "name": "炸鸡", "calories": 800, "heaviness": "medium", "spicy": 0,
        "tags": ["西式", "高蛋白", "油炸"], "suitableMood": [], "price": 24,
    }, "增肌")
    check(
        "增肌：油炸高蛋白 → 不给增肌分",
        not has_muscle_hit(r) and r["score"] == 0,
        f"score={r['score']} hits={r['hits']}",
    )

    failed = [r for r in RESULTS if not r[1]]
    print(f"\n{len(RESULTS) - len(failed)}/{len(RESULTS)} 通过")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
