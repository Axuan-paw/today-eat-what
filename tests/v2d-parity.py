"""V2-D 对照脚本：后端 app.rules 与前端 index.html 的规则引擎，打分 / 过滤逐项对比。

跑法（仓库根目录）：
    backend\\.venv\\Scripts\\python.exe tests\\v2d-parity.py

比什么：
1) 2000 道菜 × 12 套 profile：scoreDish 的 score / hits / rejected 两边一致；filterDishes 的候选名单一致
2) 决策 7 的时段规则（V4.5 起软偏好低权重，数值见 rules.MEAL_PERIOD_BONUS；前端没有这条，单独验）
3) rules.recommend 的返回结构与策略分支（不依赖数据库随机性：强制 exploit / explore）
"""

from __future__ import annotations

import json
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "backend"))

from app import db, rules  # noqa: E402
from app.repo import fetch_dishes  # noqa: E402

RUNNER = ROOT / "tests" / "v2d-frontend-runner.js"

with db.cursor() as cur:
    DISHES = fetch_dishes(cur)

assert len(DISHES) == 2000, f"期望 2000 道菜（扩菜至 2000 后），实际 {len(DISHES)}"

BASE_PROFILE = {
    "hometown": "",
    "currentCity": "",
    "cuisine": "不限",
    "taste": [],
    "goals": ["均衡"],
    "avoidHard": [],
    "avoidSoft": [],
    "budget": None,
    "mood": "平静",
    "headcount": 1,
    "diningCompanions": [],
    "portionSize": "medium",
    "age": None,
    "gender": None,
}

PROFILES = [
    dict(BASE_PROFILE),
    {**BASE_PROFILE, "cuisine": "川湘"},
    {**BASE_PROFILE, "cuisine": "西式", "taste": ["重口"], "goals": ["减脂"]},
    {**BASE_PROFILE, "taste": ["辣"]},
    {**BASE_PROFILE, "taste": ["清淡"], "goals": ["控糖"]},
    {**BASE_PROFILE, "goals": ["增肌"], "budget": 20},
    {**BASE_PROFILE, "budget": 10},  # 预算极低 →过滤后为空
    {**BASE_PROFILE, "mood": "低落"},
    {**BASE_PROFILE, "avoidHard": ["香菜"]},
    {**BASE_PROFILE, "avoidHard": ["沙拉"]},  # 命中菜名
    {**BASE_PROFILE, "avoidSoft": ["饭"]},
    {
        **BASE_PROFILE,
        "diningCompanions": [{"name": "小明", "avoid": ["海鲜", "汤"]}],
        "avoidSoft": ["香菜"],
    },
]


def main() -> int:
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    failures: list[str] = []

    # Windows/受限环境下系统 TEMP 不可写时，tempfile 会在仓库根反复探测并留下 8 位随机名 "blat" 文件；
    # 显式指定仓库内已 gitignore 的 .tmpcheck 作为临时目录，避免污染工作区。
    tmp_root = ROOT / ".tmpcheck"
    tmp_root.mkdir(exist_ok=True)
    tempfile.tempdir = str(tmp_root)

    # ---------- 1. 与前端逐项对比 ----------
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as td:
        cases_file = Path(td) / "cases.json"
        cases_file.write_text(
            json.dumps({"profiles": PROFILES, "dishes": DISHES}, ensure_ascii=False),
            encoding="utf-8",
        )
        proc = subprocess.run(
            ["node", str(RUNNER), str(cases_file)],
            capture_output=True,
            text=True,
            encoding="utf-8",
        )
    if proc.returncode != 0:
        print("node 对照脚本失败：", proc.stderr)
        return 1
    frontend = json.loads(proc.stdout)

    compared = 0
    for pi, profile in enumerate(PROFILES):
        avoid = rules.merge_avoid(profile)
        for di, dish in enumerate(DISHES):
            fr = frontend["results"][pi][di]
            br = rules.score_dish(dish, profile, avoid)
            compared += 1
            if fr["rejected"] != br["rejected"]:
                failures.append(f"[score] profile#{pi} {dish['name']}: rejected 不一致（前端 {fr['rejected']} / 后端 {br['rejected']}）")
            elif not br["rejected"]:
                if fr["score"] != br["score"] or fr["hits"] != br["hits"]:
                    failures.append(
                        f"[score] profile#{pi} {dish['name']}: 前端 {fr['score']} {fr['hits']} / 后端 {br['score']} {br['hits']}"
                    )
        bnames = [d["name"] for d in rules.filter_dishes(DISHES, profile)]
        fnames = frontend["filtered"][pi]
        if bnames != fnames:
            failures.append(f"[filter] profile#{pi}: 前端 {fnames} / 后端 {bnames}")
        bmax = rules.profile_max_score(profile)
        fmax = frontend.get("max_scores", [])[pi]
        if bmax != fmax:
            failures.append(f"[max_score] profile#{pi}: 前端 {fmax} / 后端 {bmax}")

    print(f"1) 与前端对照：{len(PROFILES)} 套 profile × {len(DISHES)} 道菜 = {compared} 组打分，失败 {len(failures)} 项")

    # ---------- 2. 决策 7：时段规则（V4.5 起降级为 +MEAL_PERIOD_BONUS） ----------
    lmt = next(d for d in DISHES if d["name"] == "麻辣烫")  # meal_tags = 午餐/晚餐/夜宵
    avoid_base = rules.merge_avoid(BASE_PROFILE)
    no_meal = rules.score_dish(lmt, dict(BASE_PROFILE), avoid_base)
    hit_meal = rules.score_dish(lmt, {**BASE_PROFILE, "meal_period": "午餐"}, avoid_base)
    miss_meal = rules.score_dish(lmt, {**BASE_PROFILE, "meal_period": "早餐"}, avoid_base)
    if hit_meal["score"] != no_meal["score"] + rules.MEAL_PERIOD_BONUS:
        failures.append(f"[meal] 命中时段应 +{rules.MEAL_PERIOD_BONUS}：无时段 {no_meal['score']} / 命中 {hit_meal['score']}")
    if "这个时段吃正合适" not in hit_meal["hits"]:
        failures.append("[meal] 命中时段时 hits 缺少时段文案")
    if miss_meal["score"] != no_meal["score"]:
        failures.append(f"[meal] 未命中时段不应加分：{miss_meal['score']} vs {no_meal['score']}")
    print(
        f"2) 时段规则：麻辣烫 无时段={no_meal['score']} 午餐(命中)={hit_meal['score']} 早餐(未命中)={miss_meal['score']}（+{rules.MEAL_PERIOD_BONUS}）"
    )

    # ---------- 3. recommend 结构与策略分支 ----------
    r_exploit = rules.recommend(dict(BASE_PROFILE), DISHES, {"exploreRate": 0})
    keys = {"dish", "reason", "source", "strategy", "debug", "top", "explore"}
    if set(r_exploit) != keys:
        failures.append(f"[recommend] 返回字段不对：{sorted(r_exploit)}")
    if not (isinstance(r_exploit.get("top"), list) and 0 < len(r_exploit["top"]) <= 3):
        failures.append(f"[recommend] top 应为 1~3 项：{r_exploit.get('top')}")
    if r_exploit.get("explore") is not None and "dish" not in r_exploit["explore"]:
        failures.append("[recommend] explore 条目缺 dish")
    if r_exploit["strategy"] != "exploit" or r_exploit["source"] != "rule":
        failures.append(f"[recommend] exploreRate=0 应为 exploit/rule：{r_exploit['strategy']}/{r_exploit['source']}")
    if not r_exploit["dish"] or not isinstance(r_exploit["reason"], str):
        failures.append("[recommend] dish/reason 缺失")

    r_explore = rules.recommend(dict(BASE_PROFILE), DISHES, {"exploreRate": 1, "history": []})
    if r_explore["strategy"] != "explore":
        failures.append(f"[recommend] exploreRate=1 应为 explore：{r_explore['strategy']}")
    if r_explore["reason"] != "换换口味：你有段时间没吃这个了":
        failures.append(f"[recommend] explore 文案不对：{r_explore['reason']}")

    all_names = [d["name"] for d in DISHES]
    r_all_eaten = rules.recommend(dict(BASE_PROFILE), DISHES, {"exploreRate": 1, "history": all_names})
    if r_all_eaten["strategy"] != "exploit":
        failures.append(f"[recommend] 全吃过时应回退 exploit：{r_all_eaten['strategy']}")

    r_empty = rules.recommend(dict(BASE_PROFILE), [], {})
    if r_empty != {"dish": None, "reason": "菜单是空的，先添加几道菜", "source": "none", "strategy": "fallback"}:
        failures.append(f"[recommend] 空菜单返回不符合契约：{r_empty}")

    # 硬忌口：强制探索 100 次也不能越过（用搭子忌口）
    bad = 0
    prof_hard = {
        **BASE_PROFILE,
        "diningCompanions": [{"name": "小明", "avoid": ["沙拉", "汤"]}],
    }
    for _ in range(100):
        rr = rules.recommend(prof_hard, DISHES, {"exploreRate": 1, "history": []})
        hay = rr["dish"]["name"] + " " + " ".join(rr["dish"].get("tags") or [])
        if "沙拉" in hay or "汤" in hay:
            bad += 1
    if bad:
        failures.append(f"[recommend] 硬忌口被越过了 {bad}/100 次")

    print(
        "3) recommend：exploit/explore/全吃过回退/空菜单/硬忌口100轮 均通过"
        if not failures
        else "3) recommend：见下方失败明细"
    )

    if failures:
        print("\n失败明细：")
        for f in failures:
            print("  -", f)
        return 1
    print("\nALL OK")
    return 0


if __name__ == "__main__":
    sys.exit(main())
