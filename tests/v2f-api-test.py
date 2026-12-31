"""V2-F 接口测试（零依赖：只用标准库 + venv 里的 fastapi/uvicorn/pymysql）。

跑法（仓库根目录）：
    backend\\.venv\\Scripts\\python.exe tests\\v2f-api-test.py

做了什么：
- 自己起一个临时 uvicorn（随机空闲端口），跑完自动关掉
- 覆盖 /api/health、/api/dishes CRUD、/api/recommend、/api/profile、/api/history、CORS、OpenAPI
- 自己插入的测试数据全部清掉；改过的画像恢复原样
- 退出码 0 = 全过，1 = 有失败
"""

from __future__ import annotations

import json
import socket
import subprocess
import sys
import time
import urllib.error
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "backend"))

from app import db as appdb  # noqa: E402

if hasattr(sys.stdout, "reconfigure"):
    sys.stdout.reconfigure(encoding="utf-8")

RESULTS: list[tuple[str, bool, str]] = []


def check(name: str, cond: bool, note: str = "") -> None:
    RESULTS.append((name, bool(cond), note))
    print(("PASS" if cond else "FAIL") + " | " + name + ((" | " + note) if note else ""))


def free_port() -> int:
    s = socket.socket()
    s.bind(("127.0.0.1", 0))
    port = s.getsockname()[1]
    s.close()
    return port


BASE = ""


def call(method: str, path: str, body=None, headers=None):
    data = json.dumps(body, ensure_ascii=False).encode("utf-8") if body is not None else None
    h = {"Content-Type": "application/json"} if body is not None else {}
    h.update(headers or {})
    req = urllib.request.Request(BASE + path, data=data, method=method, headers=h)
    try:
        with urllib.request.urlopen(req) as r:
            raw = r.read().decode("utf-8")
            try:
                parsed = json.loads(raw) if raw.strip() else None
            except Exception:
                parsed = raw
            return r.status, parsed, dict(r.headers)
    except urllib.error.HTTPError as e:
        raw = e.read().decode("utf-8")
        try:
            return e.code, json.loads(raw), dict(e.headers)
        except Exception:
            return e.code, raw, dict(e.headers)


def main() -> int:
    global BASE
    port = free_port()
    BASE = f"http://127.0.0.1:{port}"
    proc = subprocess.Popen(
        [sys.executable, "-m", "uvicorn", "main:app", "--host", "127.0.0.1", "--port", str(port)],
        cwd=str(ROOT / "backend"),
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    )
    created_ids: list[int] = []
    orig_profile = None
    max_hist_id = None
    try:
        # 等后端就绪
        ready = False
        for _ in range(60):
            try:
                st, _, _ = call("GET", "/api/health")
                if st == 200:
                    ready = True
                    break
            except Exception:
                pass
            time.sleep(0.2)
        if not ready:
            print("后端没起来，测试中止")
            return 1

        # ---------------- 基础 ----------------
        st, body, _ = call("GET", "/api/health")
        check("GET /api/health -> 200 ok", st == 200 and body == {"status": "ok"})
        st, body, _ = call("GET", "/")
        check("GET / -> 200", st == 200 and "message" in body)

        # ---------------- OpenAPI ----------------
        st, spec, _ = call("GET", "/openapi.json")
        paths = set((spec or {}).get("paths", {}).keys())
        need = {"/api/dishes", "/api/dishes/{dish_id}", "/api/recommend", "/api/profile", "/api/history"}
        check("OpenAPI 含全部业务路径", st == 200 and need.issubset(paths), "缺: " + str(sorted(need - paths)) if not need.issubset(paths) else "")

        # ---------------- /api/dishes 读取 ----------------
        st, dishes, _ = call("GET", "/api/dishes")
        check("GET /api/dishes -> 2000 道菜（扩菜至 2000 后）", st == 200 and len(dishes) == 2000, f"count={len(dishes) if isinstance(dishes, list) else '?'}")
        names = [d["name"] for d in dishes]
        check("菜品名单含老菜与各菜系新菜", all(n in names for n in (
            "麻辣烫", "沙拉", "炸鸡", "皮蛋瘦肉粥", "麻辣香锅", "鸡胸肉沙拉",
            "水煮鱼", "白切鸡", "东坡肉", "锅包肉", "肉夹馍", "过桥米线",
            "日式豚骨拉面", "菲力牛排", "泰式冬阴功汤", "卤肉饭", "珍珠奶茶",
            # 扩菜至 1000 后各菜系新增样例
            "鱼香茄子", "北京烤鸭", "小馄饨", "裤带面", "傣味柠檬鸡", "三文鱼寿司",
            "泰式绿咖喱鸡", "西冷牛排", "锅包肉", "螺蛳粉", "剁椒金针菇", "杨枝甘露", "豆浆",
            # 扩菜至 2000 后日常外卖新增样例
            "鱼香肉丝盖饭", "排骨焖饭", "重庆豌杂面", "酸辣土豆丝", "卤肉卷饼",
        )))
        lmt = next((d for d in dishes if d["name"] == "麻辣烫"), None)
        check("菜品带 id / 标签 / 可调项", bool(lmt and lmt["id"] and lmt["tags"] and lmt["meal_tags"] and len(lmt["options"]) == 7), f"麻辣烫 tags={lmt and lmt['tags']} meal={lmt and lmt['meal_tags']} options={lmt and len(lmt['options'])}")
        check("每道菜都有 meal 标签", all(len(d.get("meal_tags") or []) > 0 for d in dishes))
        check("每道菜都有 cuisine", all(d.get("cuisine") for d in dishes))
        st, one, _ = call("GET", f"/api/dishes/{lmt['id']}")
        check("GET /api/dishes/{id} -> 200", st == 200 and one["name"] == "麻辣烫")
        st, _, _ = call("GET", "/api/dishes/999999")
        check("GET 不存在的 id -> 404", st == 404)

        # ---------------- /api/dishes 增删改 ----------------
        st, created, _ = call("POST", "/api/dishes", {"name": "V2F-最小测试菜"})
        check("POST 最小字段 -> 201 且默认 spicy=0 / serving=single", st == 201 and created.get("spicy") == 0 and created.get("serving") == "single", f"status={st}")
        if st == 201:
            created_ids.append(created["id"])

        st, full, _ = call("POST", "/api/dishes", {
            "name": "V2F-完整测试菜",
            "price": 9.9,
            "calories": 300,
            "spicy": 2,
            "heaviness": "light",
            "serving": "single",
            "cuisine": "西式",
            "suitableMood": [],
            "meal_tags": ["午餐"],
            "tags": ["轻食", "清淡"],
            "options": [{"option_name": "portion", "option_value": "小份", "is_default": 1}],
        })
        check("POST 完整字段 -> 201 且标签/可调项落库", st == 201 and full.get("cuisine") == "西式" and set(full.get("tags", [])) == {"轻食", "清淡"} and len(full.get("options", [])) == 1, f"status={st}")
        if st == 201:
            created_ids.append(full["id"])

        st, _, _ = call("POST", "/api/dishes", {"name": "V2F-完整测试菜"})
        check("POST 重名 -> 409", st == 409)
        st, _, _ = call("POST", "/api/dishes", {"name": "V2F-未知标签菜", "tags": ["不存在的标签"]})
        check("POST 未知标签 -> 422", st == 422)
        st, _, _ = call("POST", "/api/dishes", {"name": "V2F-非法辣度", "spicy": 9})
        check("POST spicy=9 -> 422", st == 422)

        if created_ids and len(created_ids) >= 2:
            tid = created_ids[1]
            st, updated, _ = call("PUT", f"/api/dishes/{tid}", {
                "price": 12.5, "meal_tags": ["午餐", "晚餐"], "tags": ["轻食"],
                "options": [{"option_name": "portion", "option_value": "大份", "is_default": 1}],
            })
            check("PUT 局部更新 price/tags/meal/options -> 200", st == 200 and updated["price"] == 12.5 and updated["tags"] == ["轻食"] and updated["meal_tags"] == ["午餐", "晚餐"] and updated["options"][0]["option_value"] == "大份", f"status={st}")
            st, _, _ = call("PUT", f"/api/dishes/{tid}", {"tags": ["不存在"]})
            check("PUT 未知标签 -> 422", st == 422)
            st, _, _ = call("PUT", "/api/dishes/999999", {"price": 1})
            check("PUT 不存在的 id -> 404", st == 404)
            st, _, _ = call("PUT", f"/api/dishes/{tid}", {"heaviness": "xxx"})
            check("PUT 非法 heaviness -> 422", st == 422)
            st, deleted, _ = call("DELETE", f"/api/dishes/{tid}")
            check("DELETE -> 200", st == 200 and deleted.get("ok") is True)
            st, _, _ = call("GET", f"/api/dishes/{tid}")
            check("删除后 GET -> 404", st == 404)
            st, _, _ = call("DELETE", f"/api/dishes/{tid}")
            check("重复 DELETE -> 404", st == 404)
            created_ids.remove(tid)

        # ---------------- /api/recommend ----------------
        base_profile = {
            "hometown": "", "currentCity": "", "cuisine": "不限", "taste": [], "goals": ["均衡"],
            "avoidHard": [], "avoidSoft": [], "budget": None, "mood": "平静", "headcount": 1,
            "diningCompanions": [], "portionSize": "medium", "age": None, "gender": None,
        }
        st, r, _ = call("POST", "/api/recommend", {"profile": base_profile, "opts": {"exploreRate": 0}})
        check("POST /api/recommend -> 200 且键为 dish/reason/source/strategy/debug/top/explore", st == 200 and set(r) == {"dish", "reason", "source", "strategy", "debug", "top", "explore"}, f"status={st} keys={sorted(r) if isinstance(r, dict) else r}")
        check("dish/reason/debug 与 top[0] 三处对齐", st == 200 and r.get("dish") and r.get("top")
              and r["dish"]["name"] == r["top"][0]["dish"]["name"]
              and r["reason"] == r["top"][0]["reason"]
              and r["debug"]["score"] == r["top"][0]["score"]
              and r["debug"]["hits"] == r["top"][0]["hits"],
              f"dish={r.get('dish', {}).get('name')} top0={(r.get('top') or [{}])[0].get('dish', {}).get('name')}")
        check("3+1：top 1~3 项且 explore 有 dish/为空", st == 200 and isinstance(r.get("top"), list) and 0 < len(r["top"]) <= 3 and all("dish" in e for e in r["top"]) and (r.get("explore") is None or "dish" in r["explore"]), f"top={len(r.get('top') or [])} explore={(r.get('explore') or {}).get('dish', {}).get('name') if r.get('explore') else None}")
        check("exploreRate=0 -> exploit / rule", r.get("strategy") == "exploit" and r.get("source") == "rule")
        check("返回的 dish 带 options 与 tags", bool(r["dish"] and "options" in r["dish"] and "tags" in r["dish"] and "meal_tags" in r["dish"]))

        st, r2, _ = call("POST", "/api/recommend", {"profile": base_profile, "opts": {"exploreRate": 1, "history": []}})
        check("exploreRate=1 + 空历史 -> explore", st == 200 and r2.get("strategy") == "explore")
        check("explore 文案不同", r2.get("reason") == "换换口味：你有段时间没吃这个了", str(r2.get("reason")))

        all_names = [d["name"] for d in dishes]
        # 「全部吃过」要按当前库里的完整菜名（含上面刚建的测试菜）来算
        _, dishes_now, _ = call("GET", "/api/dishes")
        all_names_now = [d["name"] for d in dishes_now]
        st, r3, _ = call("POST", "/api/recommend", {"profile": base_profile, "opts": {"exploreRate": 1, "history": all_names_now}})
        check("全部吃过 + exploreRate=1 -> 回退 exploit", st == 200 and r3.get("strategy") == "exploit")

        bad = 0
        for _ in range(15):
            _, rr, _ = call("POST", "/api/recommend", {"profile": {**base_profile, "avoidHard": ["沙拉"]}, "opts": {"exploreRate": 1, "history": []}})
            if rr["dish"]["name"] == "沙拉":
                bad += 1
        check("本人硬忌口 15 轮未被越过", bad == 0, f"越界={bad}")
        bad = 0
        for _ in range(15):
            _, rr, _ = call("POST", "/api/recommend", {"profile": {**base_profile, "diningCompanions": [{"name": "小明", "avoid": ["沙拉"]}]}, "opts": {"exploreRate": 1, "history": []}})
            if rr["dish"]["name"] == "沙拉":
                bad += 1
        check("搭子硬忌口 15 轮未被越过", bad == 0, f"越界={bad}")

        # 扩菜至 1000 后「川湘」池子里有 142 道，再用 avoidHard 逐个排除会越来越脆；
        # 改成断言规则本身：菜系不限 + 午餐 → 上限 = 均衡10 + 平静15 + 时段5（V4.5 软偏好降权）= 30，且带时段分的菜必带午餐标签
        st, r4, _ = call("POST", "/api/recommend", {"profile": {**base_profile, "meal_period": "午餐"}, "opts": {"exploreRate": 0}})
        check("meal_period=午餐：返回菜带午餐标签、score=30（均衡10+平静15+时段5）且有时段文案",
              st == 200 and r4.get("dish") and "午餐" in (r4["dish"].get("meal_tags") or [])
              and r4["debug"]["score"] == 30 and any("时段" in h for h in r4["debug"]["hits"]),
              f"dish={r4.get('dish', {}).get('name')} score={r4.get('debug', {}).get('score')}")
        # 早餐未命中：把库里「带早餐标签的菜名」动态全列进 avoidHard，池里只剩不带早餐的菜 → 不应加时段分
        breakfast_names = [d["name"] for d in dishes if "早餐" in (d.get("meal_tags") or [])]
        check("库里有早餐菜（>0 道）", len(breakfast_names) > 0, f"count={len(breakfast_names)}")
        st, r5, _ = call("POST", "/api/recommend", {"profile": {**base_profile, "meal_period": "早餐", "avoidHard": breakfast_names}, "opts": {"exploreRate": 0}})
        check("meal_period=早餐 无早餐菜可命中时不加时段分（上限 25 = 均衡10+平静15）",
              st == 200 and r5.get("dish") and "早餐" not in (r5["dish"].get("meal_tags") or [])
              and not any("时段" in h for h in r5["debug"]["hits"])
              and r5["debug"]["score"] == 25,
              f"dish={r5.get('dish', {}).get('name')} score={r5.get('debug', {}).get('score')} hits={r5.get('debug', {}).get('hits')}")

        st, r6, _ = call("POST", "/api/recommend", {"profile": {**base_profile, "cuisine": "川湘", "taste": ["辣", "重口"], "goals": ["减脂"], "budget": 25, "mood": "低落", "meal_period": "午餐"}, "opts": {"exploreRate": 0}})
        # 分级后：该画像理论满分 85（川湘20+减脂25+心情15+预算15+时段5+辣5；重口与减脂互斥），
        # 优秀线 >=85% = 72.25；V4.5 软偏好降权后库里可能没有同时命中全部主条件的优秀菜，
        # 此时 top[0] 取最高档（至少标准档 >=75%×85）。
        # 注意：同分档内 random.shuffle 排序——65 分档可能同时有「不带午餐的 65 分菜」和
        # 「带午餐的 60+5 分菜」，因此不能要求随机抽到的 top[0] 必带午餐标签；改为校验
        # 午餐标签与时段 hit 的因果一致性（时段加成本身由上面的 r4/r5 单独锁定）。
        d6 = r6.get("dish") or {}
        hits6 = (r6.get("debug") or {}).get("hits") or []
        meal_match6 = "午餐" in (d6.get("meal_tags") or [])
        meal_hit6 = any("这个时段吃正合适" in h for h in hits6)
        check("画像+时段组合：top[0] 至少标准档（≥75%×85）且带川湘标签与对应 hits（时段分与午餐标签一致）",
              st == 200 and bool(d6) and r6["debug"]["score"] * 100 >= 75 * 85
              and r6["debug"].get("tier") in ("excellent", "standard")
              and d6.get("cuisine") == "川湘"
              and any("符合你偏好的川湘口味" in h for h in hits6)
              and meal_hit6 == meal_match6,
              f"dish={d6.get('name')} score={(r6.get('debug') or {}).get('score')} tier={(r6.get('debug') or {}).get('tier')} meal_tags={d6.get('meal_tags')} hits={hits6}")

        st, r7, _ = call("POST", "/api/recommend", {"profile": {**base_profile, "budget": 1}, "opts": {"exploreRate": 0}})
        check("预算 1 元仍能推荐（预算放宽机制）", st == 200 and r7.get("dish") is not None, str(r7.get("dish", {}).get("name") if r7.get("dish") else None))

        # ---------------- /api/profile ----------------
        st, orig_profile, _ = call("GET", "/api/profile")
        check("GET /api/profile -> 200 且是画像结构", st == 200 and isinstance(orig_profile, dict) and "cuisine" in orig_profile and "avoidHard" in orig_profile and "diningCompanions" in orig_profile)

        st, updated, _ = call("PUT", "/api/profile", {
            "cuisine": "川湘", "taste": ["辣", "重口"], "goals": ["减脂"],
            "avoidHard": ["香菜", "不存在的词"], "avoidSoft": ["饭"],
            "budget": 25, "mood": "低落", "headcount": 2, "meal_period": "午餐",
            "portionSize": "中", "hometown": "西安", "currentCity": "西安",
            "diningCompanions": [{"name": "小明", "avoid": ["香菜", "海鲜"]}],
        })
        ok = (
            st == 200
            and updated["cuisine"] == "川湘"
            and set(updated["taste"]) == {"辣", "重口"}
            and updated["goals"] == ["减脂"]
            and updated["avoidHard"] == ["香菜"]           # 未知词被跳过
            and updated["avoidSoft"] == ["饭"]
            and updated["budget"] == 25 and updated["headcount"] == 2
            and updated["meal_period"] == "午餐" and updated["portionSize"] == "中"
            and updated["diningCompanions"] == [{"name": "小明", "avoid": ["海鲜", "香菜"]}]
        )
        check("PUT /api/profile 写入且未知标签跳过", ok, json.dumps(updated, ensure_ascii=False) if not ok else "")
        st, again, _ = call("GET", "/api/profile")
        check("GET /api/profile 与 PUT 返回一致", st == 200 and again == updated)

        # ---------------- /api/history ----------------
        st, hist0, _ = call("GET", "/api/history")
        check("GET /api/history -> 200 且是 {history:[...]}", st == 200 and isinstance(hist0.get("history"), list), json.dumps(hist0, ensure_ascii=False))
        with appdb.cursor() as cur:
            cur.execute("SELECT COALESCE(MAX(id), 0) AS m FROM pick_history")
            max_hist_id = cur.fetchone()["m"]

        st, h1, _ = call("POST", "/api/history", {"name": "麻辣烫", "source": "rule", "strategy": "exploit", "reason": "测试"})
        check("POST /api/history -> 200 且最新一条在前", st == 200 and h1.get("history") and h1["history"][0] == "麻辣烫", json.dumps(h1, ensure_ascii=False))
        st, _, _ = call("POST", "/api/history", {"name": "不存在菜"})
        check("POST /api/history 未知菜 -> 404", st == 404)

        for n in all_names:
            call("POST", "/api/history", {"name": n})
        st, h2, _ = call("GET", "/api/history")
        check("历史最多保留 8 条", len(h2["history"]) == 8 and h2["history"][0] == all_names[-1], f"history={h2.get('history')}")

        # ---------------- CORS 预检 ----------------
        st, _, hdrs = call("OPTIONS", "/api/dishes", headers={
            "Origin": "http://127.0.0.1:5173",
            "Access-Control-Request-Method": "POST",
            "Access-Control-Request-Headers": "content-type",
        })
        allow_origin = {k.lower(): v for k, v in hdrs.items()}.get("access-control-allow-origin")
        check("CORS 预检放行 127.0.0.1:5173", st == 200 and allow_origin == "http://127.0.0.1:5173", f"status={st} allow-origin={allow_origin}")

        # 收尾：删掉剩余的测试菜，确认 dishes 回到 2000
        for cid in list(created_ids):
            call("DELETE", f"/api/dishes/{cid}")
            created_ids.remove(cid)
        st, final_dishes, _ = call("GET", "/api/dishes")
        check("清理后 dishes 回到 2000 道", len(final_dishes) == 2000, f"count={len(final_dishes)}")

    finally:
        # 1) 删除本次测试新建的菜
        for cid in list(created_ids):
            try:
                call("DELETE", f"/api/dishes/{cid}")
            except Exception:
                pass
        # 2) 恢复画像
        if orig_profile is not None:
            try:
                call("PUT", "/api/profile", orig_profile)
            except Exception:
                pass
        # 3) 清掉本次写入的 pick_history 行
        if max_hist_id is not None:
            try:
                with appdb.cursor(commit=True) as cur:
                    cur.execute("DELETE FROM pick_history WHERE id > %s", (max_hist_id,))
            except Exception:
                pass
        proc.terminate()
        try:
            proc.wait(timeout=5)
        except Exception:
            proc.kill()

    passed = sum(1 for _, ok, _ in RESULTS if ok)
    print(f"\n合计 {passed}/{len(RESULTS)} 通过")
    return 0 if passed == len(RESULTS) else 1


if __name__ == "__main__":
    sys.exit(main())
