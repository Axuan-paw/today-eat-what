# -*- coding: utf-8 -*-
"""生成 db/patch_expand_2000.sql：菜品 1000 → 2000 道（新增 1000 道日常外卖常见菜）。

用法（仓库根目录）：
    backend\\.venv\\Scripts\\python.exe db\\gen_expand_2000.py

数据放在 db/expand_2000_data/*.txt（每行一道菜，UTF-8）：
    name|cuisine|type|taste|health|mood|meal|ingr|price|kcal|spicy|heaviness|serving
  - 多值用 "/" 分隔；health、ingr 可为空
  - 词表沿用 69 词（7 类），不新增标签词；不新增可调项 dish_options
  - 生成的 SQL 是幂等补丁（INSERT IGNORE + 名称 JOIN），可重复执行，不动已有 1000 道
"""
from __future__ import annotations

import re
from pathlib import Path

HERE = Path(__file__).resolve().parent
DATA_DIR = HERE / "expand_2000_data"
OUT = HERE / "patch_expand_2000.sql"

# 69 词（与 gen_expand_1000.py 一致）
VOCAB = {
    "cuisine": {"川湘", "北方", "西北", "西式", "日韩", "其他", "江浙", "粤式", "东北", "云贵", "东南亚"},
    "taste": {"川味", "重口", "清淡", "辣", "酸甜", "鲜", "甜"},
    "health": {"减脂", "增肌", "控糖", "高蛋白", "油炸", "低脂", "蔬菜"},
    "mood": {"低落", "想解压", "没胃口", "想犒劳自己", "开心", "平静", "疲惫"},
    "meal": {"早餐", "午餐", "晚餐", "下午茶", "夜宵"},
    "type": {"饭", "面", "粉", "汤", "炸物", "轻食", "粥", "小食", "家常菜", "烧烤", "火锅", "甜品", "饮品", "饼", "凉菜"},
    "ingredient": {"花生", "海鲜", "牛羊肉", "猪肉", "鸡蛋", "牛奶", "香菜", "内脏",
                   "葱", "蒜", "姜", "萝卜", "芹菜", "韭菜", "香菇", "青椒", "洋葱"},
}
GOAL_WORDS = {"减脂", "增肌", "控糖"}

TYPE_QUOTA = {
    "饭": 300, "面": 300, "粉": 100, "家常菜": 160, "小食": 70,
    "汤": 30, "粥": 15, "凉菜": 10, "饼": 5, "炸物": 5, "烧烤": 5,
}
TOTAL_NEW = 1000

# 从既有补丁/种子 SQL 中提取旧菜名，用正则避免把整个旧数据再抄一遍
_PRIOR_PAT = re.compile(r"^\('([^']+)',\s*\d+\.\d+,\s*\d+,\s*\d+,\s*'(?:light|medium|heavy)'", re.M)


def load_prior_names() -> set[str]:
    names: set[str] = set()
    for fn in ("seed.sql", "patch_expand_200.sql", "patch_expand_1000.sql"):
        p = HERE / fn
        if p.exists():
            names.update(_PRIOR_PAT.findall(p.read_text(encoding="utf-8")))
    return names


def split(v: str) -> list[str]:
    return [x.strip() for x in v.split("/") if x.strip()]


def load_rows() -> list[dict]:
    files = sorted(DATA_DIR.glob("*.txt"))
    assert files, "没有数据文件: " + str(DATA_DIR)
    rows: list[dict] = []
    for f in files:
        for ln, raw in enumerate(f.read_text(encoding="utf-8").splitlines(), 1):
            line = raw.strip()
            if not line or line.startswith("#"):
                continue
            parts = line.split("|")
            assert len(parts) == 13, f"{f.name}:{ln} 应为 13 列，实际 {len(parts)} 列: {line}"
            (name, cuisine, typ, taste, health, mood, meal, ingr,
             price, kcal, spicy, heavy, serving) = [p.strip() for p in parts]
            rows.append({
                "name": name, "cuisine": cuisine, "type": typ,
                "taste": split(taste), "health": split(health), "mood": split(mood),
                "meal": split(meal), "ingr": split(ingr),
                "price": float(price), "kcal": int(kcal), "spicy": int(spicy),
                "heavy": heavy, "serving": serving, "src": f"{f.name}:{ln}",
            })
    return rows


def tags_of(r: dict) -> list[tuple[str, str]]:
    out = [("cuisine", r["cuisine"]), ("type", r["type"])]
    for cat, key in (("taste", "taste"), ("health", "health"), ("mood", "mood"),
                     ("meal", "meal"), ("ingredient", "ingr")):
        for t in r[key]:
            out.append((cat, t))
    return out


def validate(rows: list[dict]) -> set[str]:
    prior = load_prior_names()
    names: set[str] = set()
    for r in rows:
        nm = r["name"]
        assert nm not in names, "数据内重名: " + nm + " @ " + r["src"]
        assert nm not in prior, "与已有菜品重名: " + nm + " @ " + r["src"]
        names.add(nm)
        assert 0 < len(nm) <= 20, r["src"]
        assert r["cuisine"] in VOCAB["cuisine"], f"{nm} cuisine={r['cuisine']}"
        assert r["type"] in VOCAB["type"], f"{nm} type={r['type']}"
        assert 1 <= len(r["taste"]) <= 3, f"{nm} taste={r['taste']}"
        assert 1 <= len(r["mood"]) <= 2, f"{nm} mood={r['mood']}"
        assert 1 <= len(r["meal"]) <= 3, f"{nm} meal={r['meal']}"
        for cat, k in (("taste", "taste"), ("health", "health"), ("mood", "mood"), ("meal", "meal"), ("ingredient", "ingr")):
            ts = r[k]
            assert len(set(ts)) == len(ts), f"{nm} {k} 有重复: {ts}"
            for t in ts:
                assert t in VOCAB[cat], f"{nm} {k}={t} 不在 {cat} 词表"
                assert t not in GOAL_WORDS, f"{nm} 不该挂 goal 词: {t}"
        assert len(r["health"]) <= 2, f"{nm} health 过多: {r['health']}"
        assert len(r["ingr"]) <= 4, f"{nm} ingredient 过多: {r['ingr']}"
        assert r["price"] > 0, nm
        assert 40 <= r["kcal"] <= 1500, f"{nm} kcal={r['kcal']}"
        assert 0 <= r["spicy"] <= 5, f"{nm} spicy={r['spicy']}"
        assert r["heavy"] in ("light", "medium", "heavy"), nm
        assert r["serving"] in ("single", "share"), nm
    assert len(rows) == TOTAL_NEW, f"总数应为 {TOTAL_NEW}，实际 {len(rows)}"
    cnt: dict[str, int] = {}
    for r in rows:
        cnt[r["type"]] = cnt.get(r["type"], 0) + 1
    for t, want in TYPE_QUOTA.items():
        assert cnt.get(t, 0) == want, f"类型 {t} 应为 {want}，实际 {cnt.get(t, 0)}"
    assert set(cnt) == set(TYPE_QUOTA), cnt
    return names


def q(s: str) -> str:
    return "'" + s.replace("'", "''") + "'"


def main() -> None:
    rows = load_rows()
    validate(rows)
    L: list[str] = []
    w = L.append
    w("-- ============================================================")
    w("-- 扩菜 1000 → 2000 道（新增 1000 道；由 db/gen_expand_2000.py 生成，勿手改）")
    w("-- 日期：2026-12-31")
    w("--")
    w("-- 【性质】幂等补丁，可重复执行（INSERT IGNORE + 名称 JOIN，不写死 id；")
    w("--   不新增/修改/删除已有 1000 道，不新增标签词，不新增可调项）：")
    w("--   dishes UNIQUE(name) / dish_tags 主键 (dish_id, tag_id)")
    w("-- 【内容】1000 道日常外卖常见菜：饭 300 / 面 300 / 粉 100 / 家常菜 160 / 小食 70 /")
    w("--   汤 30 / 粥 15 / 凉菜 10 / 饼 5 / 炸物 5 / 烧烤 5")
    w("-- ============================================================")
    w("")
    w("USE today_eat_what;")
    w("")
    w("-- ============================================================")
    w("-- 一、1000 道新菜（基础字段；价格/热量为估算参考值）")
    w("-- ============================================================")
    w("INSERT IGNORE INTO dishes (name, price, calories, spicy, heaviness, serving) VALUES")
    vals = []
    for r in rows:
        vals.append(f"({q(r['name'])}, {r['price']:.2f}, {r['kcal']}, {r['spicy']}, {q(r['heavy'])}, {q(r['serving'])})")
    w(",\n".join(vals) + ";")
    w("")
    w("")
    w("-- ============================================================")
    w("-- 二、新菜的 dish_tags（逐道：cuisine/type/taste/health/mood/meal/ingredient）")
    w("-- ============================================================")
    tag_total = 0
    for i, r in enumerate(rows, 1):
        ts = tags_of(r)
        tag_total += len(ts)
        w(f"-- {i} {r['name']}：{len(ts)} 个标签")
        w("INSERT IGNORE INTO dish_tags (dish_id, tag_id)")
        w("SELECT d.id, t.id FROM (")
        first = True
        for cat, t in ts:
            if first:
                w(f"            SELECT {q(r['name'])} AS dish_name, {q(t)} AS tag_name, {q(cat)} AS tag_cat")
                first = False
            else:
                w(f"  UNION ALL SELECT {q(r['name'])}, {q(t)}, {q(cat)}")
        w(") m JOIN dishes d ON d.name = m.dish_name")
        w("    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;")
        w("")
    w("")
    w(f"-- 合计：{len(rows)} 道新菜 / {tag_total} 条 dish_tags")
    OUT.write_text("\n".join(L) + "\n", encoding="utf-8", newline="\n")

    from collections import Counter
    print(f"生成 {OUT.name}: 新菜 {len(rows)} 道, dish_tags {tag_total} 条, SQL {OUT.stat().st_size} bytes")
    print("菜系:", dict(sorted(Counter(r["cuisine"] for r in rows).items(), key=lambda kv: -kv[1])))
    print("类型:", dict(sorted(Counter(r["type"] for r in rows).items(), key=lambda kv: -kv[1])))
    print("时段:", dict(sorted(Counter(m for r in rows for m in r["meal"]).items(), key=lambda kv: -kv[1])))
    print("health 挂菜:", sum(1 for r in rows if r["health"]))
    print("有忌口词:", sum(1 for r in rows if r["ingr"]))


if __name__ == "__main__":
    main()
