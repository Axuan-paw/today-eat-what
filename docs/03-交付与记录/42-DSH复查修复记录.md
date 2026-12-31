# 42 · DSH 复查问题修复记录（2026-12-31）

> 触发：DSH 对 HEAD `41481c1` + docs 整理提交的只读复查结论（2026-12-31）
> 处理范围：DSH 指出的 2 个真实 bug（P0）+ 2 处文档滞后（P0）+ 1 项测试卫生；P1 反馈调权与 P2 维持原计划

---

## 1. 结论摘要

DSH 复查总体通过（概率分档前后端同口径、测试证据一致、安全/隐私边界可接受），但要求**修完再进 P0 验收收口**。本次已修复：

| # | 来源 | 问题 | 修复 |
|---|---|---|---|
| 1 | DSH §2（P0） | `chat._parse_llm_result` 先补 explore、后做优秀替换：当 top 无优秀且漏 explore（或 explore 恰为唯一优秀）时，优秀菜可能同时出现在 top 与 explore | 调整顺序：先做优秀替换并置顶，再统一校验 explore 与**最终 top** 去重；若冲突/缺失且候选 ≥4，从不在最终 top 的候选里补 1 道 explore，否则置 null。补 2 条 `_parse_llm_result` 单测 |
| 2 | DSH §3（P0） | `filter_dishes`（及复用的 `intent.build_pool`）在打分前按菜系硬过滤，自建简略菜 `cuisine=其他` + 画像限定具体菜系时进不了池，65% 保底空转 | 后端 `filter_dishes` 与前端 `filterDishes` 同口径：`tags_complete == 0` 且菜系为空/「其他」的菜跳过菜系硬过滤（视为菜系未知）；明确菜系与已补全菜照旧。补 1 条规则+intent+recommend 断言 |
| 3 | DSH §4（测试卫生） | `v3-dishes-test` 清理 `llm_call_log` 的 cursor 没带 `commit=True`，跑完残留 2 条 mock tags 日志 | 改为 `db.cursor(commit=True)`；库内已有 2 条残留已清，复跑 `v3-dishes-test` 后 `llm_call_log=0` |
| 4 | DSH §5（P0 文档） | `docs/01` §3.1/§6.3/§6.4 仍写旧「档位优先/取最高/score≥40」；`docs/19` 测试数字与当前状态滞后 | 重写 `docs/01-核心契约/01-设计终稿.md` §3.1/§6.2/§6.3/§6.4（槽位概率、缺档归一化、65% 保底、当前 explore 口径、简略菜菜系口径）；重写 `docs/06-状态与看板/19-当前进度看板.md` 当前状态/数据现状/下一步 |

未改（按 DSH 建议保留）：匿名反馈记默认用户、设置全局共享、token 明文 7 天、反馈只写不读——在“个人项目写简历”定位下可接受，不在本轮动；P1 反馈调权按新阶段推进；本地视觉模型不作打 tag 前置。

---

## 2. 代码改动位置

- `backend/app/routers/chat.py::_parse_llm_result`
  - raw_explore 校验仍保留（explore 不能与 raw top 重复，否则 `ValueError`）。
  - 优秀替换时优先选不与当前 explore 冲突的优秀候选；唯一优秀即 explore 时允许换位，随后 explore 因与最终 top 重复被清空并按候选补位或置 null。
  - 最后 `final_top_ids` 统一去重；`len(cand_map) >= 4` 时补 explore，且必须不在最终 top 中。
- `backend/app/rules.py::filter_dishes`
  - 菜系过滤条件增加：`incomplete_unknown_cuisine = tags_complete == 0 and (not cuisine or cuisine == "其他")` 时跳过菜系硬过滤；硬忌口与预算照旧。
- `frontend/index.html::filterDishes`
  - 与后端同口径的 `incompleteUnknownCuisine` 判断。
- `tests/v4-api-test.py`
  - 新增 2 条：`top` 无优秀且漏 `explore`；`top` 无优秀且 `explore` 恰是唯一优秀；均断言优秀在 `top[0]` 且 top 与 explore 无交集。
- `tests/v3-rules-test.py`
  - 新增 1 条：`tags_complete=0` + `cuisine=其他` + 画像川湘 → 进 `filter_dishes` / `intent.build_pool` 池，65% 保底（65/pass/`incompleteDefault`/暂估 hits），`recommend` 的 `pool_size` 正确；`cuisine=西式` 的待补全菜与已补全的「其他」仍被菜系过滤。
- `tests/v3-dishes-test.py`
  - 清理语句 `with appdb.cursor() as cur` → `with appdb.cursor(commit=True) as cur`。
- `docs/01-核心契约/01-设计终稿.md`、`docs/06-状态与看板/19-当前进度看板.md` 同步；`docs/README.md` 索引加入 42。

---

## 3. 验证结果（2026-12-31 最新全量回归）

| 测试 | 结果 |
|---|---|
| `node tests\t6-logic-verify.js` | 10/10 |
| `backend\.venv\Scripts\python.exe tests\v2d-parity.py` | ALL OK（12000 组 0 失败） |
| `tests\v2f-api-test.py` | 46/46 |
| `tests\v3-rules-test.py` | **24/24**（原 23 + 新增待补全菜系 1） |
| `tests\v3-dishes-test.py` | 27/27（跑后 `llm_call_log=0`） |
| `tests\v3-auth-test.py` | 29/29 |
| `tests\v3-governance-test.py` | 15/15 |
| `tests\v3-api-test.py` | 21/21 |
| `tests\v4-eval-test.py` | 33/33 |
| `tests\v4-api-test.py` | **19/19**（原 17 + 新增 explore 去重 2） |
| `tests\v4-alpha-test.py` | 24/24 |
| `tests\v4-local-smoke.py` | **待复跑**：Ollama 服务未启动（连接被拒）；概率改动前最近一次 10/10 |

数据状态：`dishes=1000`、`users=1`、`recommendation_feedback=0`、`llm_call_log=0`、`user_sessions=0`；`.env` 字节级未变；parity 临时文件已清。

---

## 4. 下一步（与 DSH 结论对齐）

1. **P0 验收收口**：真实浏览器人工点验 → 启动 Ollama 跑 `tests\v4-local-smoke.py`（对齐 10/10）→ 修验收发现项 → 打 tag `v3.0.0` → `v4.0.0`（push/tag 由负责人做）。真实云端 Key 若暂时没有，在交付记录如实标注「未联调（mock + 本地 7B 已覆盖）」；本地视觉 `qwen2.5vl:3b` 不作打 tag 前置。
2. **P1 先做反馈调权**：把 `recommendation_feedback` 从只写变成会用（skip 菜品短期降权/屏蔽、accept 轻推、上下限防跑偏、不改长期画像）。
3. **P2 维持**：外卖识图独立分类、上线部署、简历材料；待完成 P0/P1 后再排期。

---

## 5. 给 DSH 的复核要点（针对本次修复）

```text
本次只需复核以下 4 点（其余维持上次结论）：
1) backend/app/routers/chat.py::_parse_llm_result：优秀替换是否在 explore 去重前；构造 cand_map {2:优秀,1:标准}，data.top=[{dish_id:1}] + explore=null / explore={dish_id:2}，断言 top[0]=2 且 top 与 explore 无交集。可跑 tests\v4-api-test.py（期望 19/19，含 2 条新断言）。
2) backend/app/rules.py::filter_dishes + frontend/index.html::filterDishes：tags_complete=0 且菜系为空/其他 时跳过菜系硬过滤；verify tests\v3-rules-test.py 24/24；且 v2d-parity.py 仍 ALL OK。
3) tests/v3-dishes-test.py：清理 llm_call_log 已 commit=True；跑完查 llm_call_log 应为 0。
4) docs/01-核心契约/01-设计终稿.md §3.1/§6.2/§6.3/§6.4 与 docs/06-状态与看板/19-当前进度看板.md：是否与当前代码/测试数字一致。
期望回归数字：t6 10/10、parity ALL OK、v2f 46/46、v3-rules 24/24、v3-dishes 27/27、v3-auth 29/29、v3-governance 15/15、v3-api 21/21、v4-eval 33/33、v4-api 19/19、v4-alpha 24/24；本地 7B 冒烟待 Ollama 启动后复跑。
```
