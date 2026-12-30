# -*- coding: utf-8 -*-
"""生成 db/patch_expand_1000.sql：菜品 200 → 1000 道（新增 800 道）。

用法（仓库根目录）：
    backend\\.venv\\Scripts\\python.exe db\\gen_expand_1000.py

数据放在 db/expand_1000_data/*.txt（每行一道菜，UTF-8）：
    name|cuisine|type|taste|health|mood|meal|ingr|price|kcal|spicy|heaviness|serving
  - 多值用 "/" 分隔；health、ingr 可为空
  - 词表沿用 69 词（7 类），不新增标签词；不新增可调项 dish_options
  - 生成的 SQL 是幂等补丁（INSERT IGNORE + 名称 JOIN），可重复执行，不动已有 200 道
"""
from pathlib import Path

HERE = Path(__file__).resolve().parent
DATA_DIR = HERE / "expand_1000_data"
OUT = HERE / "patch_expand_1000.sql"

# 69 词（与 gen_expand_200.py 一致）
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
# 挂菜时不会用到的 3 个 goal 词（设计如此：它们挂在 profile 目标上，不挂菜）
GOAL_WORDS = {"减脂", "增肌", "控糖"}

# 扩到 200 时已存在的 200 道（用来防重名）
EXISTING_NAMES = set("""
麻辣烫、黄焖鸡米饭、番茄鸡蛋面、螺蛳粉、盖浇饭、兰州拉面、汉堡套餐、寿司、炸鸡、饺子、烤肉饭、沙拉、皮蛋瘦肉粥、小米粥、豆浆油条、煎饼果子、小笼包、牛肉面、酸辣粉、麻辣香锅、清蒸鱼、番茄炒蛋、宫保鸡丁、扬州炒饭、日式咖喱饭、韩式拌饭、意式肉酱面、披萨、三明治、鸡胸肉沙拉、烤红薯、炸串、麻婆豆腐、回锅肉、水煮鱼、水煮肉片、毛血旺、辣子鸡、夫妻肺片、口水鸡、酸菜鱼、鱼香肉丝、干煸四季豆、剁椒鱼头、农家小炒肉、小炒黄牛肉、湘西外婆菜、酸豆角肉末、重庆小面、担担面、红油抄手、冒菜、串串香、钵钵鸡、麻辣小龙虾、香辣虾、辣椒炒蛋、蒜泥白肉、泡椒凤爪、川渝麻辣火锅、白切鸡、蜜汁叉烧、烧鹅、豉汁蒸排骨、白灼虾、蒜蓉粉丝蒸扇贝、干炒牛河、云吞面、肠粉、虾饺、叉烧包、艇仔粥、及第粥、煲仔饭、烧鸭饭、白灼菜心、蚝油生菜、咕噜肉、蛋挞、潮汕牛肉火锅、东坡肉、西湖醋鱼、龙井虾仁、糖醋排骨、红烧肉、清炖狮子头、生煎包、片儿川、雪菜黄鱼面、葱油拌面、蟹粉小笼、阳春面、大煮干丝、盐水鸭、松鼠桂鱼、酒酿圆子、炸酱面、打卤面、刀削面、油泼面、臊子面、羊杂汤、胡辣汤、馄饨、烧麦、锅贴、韭菜盒子、馅饼、麻酱凉面、疙瘩汤、馒头、鸡蛋灌饼、东北乱炖、锅包肉、地三鲜、猪肉炖粉条、小鸡炖蘑菇、东北大拉皮、烤冷面、酸菜白肉、羊肉泡馍、凉皮、肉夹馍、羊肉串、手抓羊肉、新疆大盘鸡、馕、烤包子、羊肉汤、甜醅子、手抓饭、过油肉拌面、羊蝎子火锅、过桥米线、酸汤鱼、云南小锅米线、汽锅鸡、折耳根凉拌、丝娃娃、洋芋粑、日式豚骨拉面、天妇罗、刺身拼盘、日式饭团、寿喜锅、关东煮、章鱼小丸子、韩式炸鸡、部队锅、泡菜汤、紫菜包饭、韩式冷面、炒年糕、鳗鱼饭、亲子丼、味噌汤、菲力牛排、薯条、热狗、烤鸡、奶油蘑菇汤、凯撒沙拉、法式吐司、可颂、贝果、千层面、焗饭、西班牙海鲜饭、美式煎蛋卷、鸡肉卷、金枪鱼三明治、牛油果吐司、炸鱼薯条、提拉米苏、泰式冬阴功汤、泰式菠萝炒饭、泰式炒河粉、越南牛肉河粉、越南春卷、海南鸡饭、马来咖喱鸡、肉骨茶、卤肉饭、盐酥鸡、蚵仔煎、珍珠奶茶、水果茶、卤味拼盘、臭豆腐、铁板鱿鱼、烤面筋、糖葫芦、冰粉、八宝粥、汤圆、蛋炒饭、泡面、凉拌黄瓜、紫菜蛋花汤、番茄蛋汤
""".replace("\n", "").split("、"))
EXISTING_NAMES.discard("")

# 目标菜系配额（800 道新增；和已有 200 相加 = 1000）
CUISINE_QUOTA = {
    "川湘": 110, "粤式": 95, "江浙": 95, "北方": 100, "东北": 45, "西北": 50,
    "云贵": 40, "其他": 45, "日韩": 85, "东南亚": 50, "西式": 85,
}
TOTAL_NEW = 800


def split(v):
    return [x.strip() for x in v.split("/") if x.strip()]


def load_rows():
    files = sorted(DATA_DIR.glob("*.txt"))
    assert files, "没有数据文件: " + str(DATA_DIR)
    rows = []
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


def tags_of(r):
    out = [("cuisine", r["cuisine"]), ("type", r["type"])]
    for cat, key in (("taste", "taste"), ("health", "health"), ("mood", "mood"),
                     ("meal", "meal"), ("ingredient", "ingr")):
        for t in r[key]:
            out.append((cat, t))
    return out


def validate(rows):
    names = set()
    for r in rows:
        nm = r["name"]
        assert nm not in names, "数据内重名: " + nm + " @ " + r["src"]
        assert nm not in EXISTING_NAMES, "与已有 200 道重名: " + nm + " @ " + r["src"]
        names.add(nm)
        assert len(nm) <= 20 and nm, r["src"]
        assert r["cuisine"] in VOCAB["cuisine"], f"{nm} cuisine={r['cuisine']}"
        assert r["type"] in VOCAB["type"], f"{nm} type={r['type']}"
        assert len(r["taste"]) >= 1, f"{nm} 缺 taste"
        assert len(r["mood"]) >= 1, f"{nm} 缺 mood"
        assert len(r["meal"]) >= 1, f"{nm} 缺 meal"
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
    cnt = {}
    for r in rows:
        cnt[r["cuisine"]] = cnt.get(r["cuisine"], 0) + 1
    for c, want in CUISINE_QUOTA.items():
        assert cnt.get(c, 0) == want, f"菜系 {c} 应为 {want}，实际 {cnt.get(c, 0)}"
    assert set(cnt) == set(CUISINE_QUOTA), cnt
    return names


def q(s):
    return "'" + s.replace("'", "''") + "'"


def main():
    rows = load_rows()
    validate(rows)
    L = []
    w = L.append
    w("-- ============================================================")
    w("-- 扩菜 200 → 1000 道（新增 800 道；由 db/gen_expand_1000.py 生成，勿手改）")
    w("-- 日期：2026-12-30")
    w("--")
    w("-- 【性质】幂等补丁，可重复执行（INSERT IGNORE + 名称 JOIN，不写死 id；")
    w("--   不新增/修改/删除已有 200 道，不新增标签词，不新增可调项）：")
    w("--   dishes UNIQUE(name) / dish_tags 主键 (dish_id, tag_id)")
    w("-- 【内容】800 道新菜：每道 1 cuisine + 1 type + 1~3 taste + 0~2 health")
    w("--   + 1~2 mood + 1~3 meal + 0~4 ingredient")
    w("-- ============================================================")
    w("")
    w("USE today_eat_what;")
    w("")
    w("-- ============================================================")
    w("-- 一、800 道新菜（基础字段；价格/热量为估算参考值）")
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

    # 统计打印
    from collections import Counter
    print(f"生成 {OUT.name}: 新菜 {len(rows)} 道, dish_tags {tag_total} 条, SQL {OUT.stat().st_size} bytes")
    print("菜系:", dict(sorted(Counter(r["cuisine"] for r in rows).items(), key=lambda kv: -kv[1])))
    print("类型:", dict(sorted(Counter(r["type"] for r in rows).items(), key=lambda kv: -kv[1])))
    print("时段:", dict(sorted(Counter(m for r in rows for m in r["meal"]).items(), key=lambda kv: -kv[1])))
    print("health 挂菜:", sum(1 for r in rows if r["health"]))
    print("有忌口词:", sum(1 for r in rows if r["ingr"]))


if __name__ == "__main__":
    main()
