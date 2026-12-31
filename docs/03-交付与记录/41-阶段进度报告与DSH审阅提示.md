# 41 · 阶段进度报告（V4 深化 + 规则引擎调优）与 DSH 审阅提示

> 报告时间：2026-12-31
> 审阅对象：当前本地仓库 `D:\projects\today-eat-what`，HEAD `41481c1`（本地提交，未 push）
> 基线：V3 封版 + 审计修补 `408735c`；V4 及之后提交：`bf24f15`、`29adfa5`、`8a37dfd`、`41481c1`
> 用途：交给 DSH 独立审阅，确认当前实现与口径是否成立，并据此拍板下一步做哪一项

---

## 1. 结论摘要

- **已完成**：V4.0 LLM 深化 M4-a ~ M4-d 全部落地（本地 Ollama 接通、多轮对话与换一批、意图解析与临时条件、追问解释/反馈/评测）；随后按负责人反馈完成规则引擎三处体验调优（分档百分制、待补全自建菜 65% 保底、槽位概率分档 + 缺档按原权重比例归一化）。
- **代码状态**：全部改动为本地 commit，**未 push、未打 tag**。
- **测试状态**：2026-12-31 最新全量回归（除本地 7B 冒烟）全部通过：t6 10/10、parity 12000 组 0 失败、v2f 46/46、v3-rules 23/23、v3-dishes 27/27、v3-auth 29/29、v3-governance 15/15、v3-api 21/21、v4-eval 33/33、v4-api 17/17、v4-alpha 24/24。
- **未完成/待人工验收**：真实浏览器人工点击验收、真实云端 API Key 联调、本地视觉模型（`qwen2.5vl:3b`）真实识图联调；概率分档改动后本地 7B 冒烟因 Ollama 服务未启动未复跑（最近一次成功为 10/10，在概率改动前）。
- **数据库状态**：回归后已清理为 `dishes=1000`、`users=1`、`recommendation_feedback=0`、`llm_call_log=0`、`user_sessions=0`；`backend/.env` 保持原样。
- **需要 DSH 重点拍板**：① 概率分档/保底分与契约是否一致；② `docs/01-核心契约/01-设计终稿.md` §6 仍是旧口径，是否在打 tag 前同步；③ 下一步优先级：先验收收口，还是先做反馈调权等 P1 功能；④ 已知隐私/匿名边界是否接受。

---

## 2. 当前项目形态

- 技术栈：FastAPI + PyMySQL + MySQL（库 `today_eat_what`）+ 单文件前端 `frontend/index.html`；无新增第三方依赖。
- 7 个页面：对话（3+1 推荐、换一批、收起/展开、就吃这个/不感兴趣、追问解释、临时条件提示、📷 识图入口）、智能推荐、随机抽、偏好、管理（约 1000 道系统菜可搜索/筛选/分页/编辑不可删；我的菜品可增删改查、简略/详细添加、✨让模型补全标签）、设置（文本/视觉 Provider、用量、能力检查、测试连接）、最近。
- 默认离线规则引擎可用；接入模型后走 LLM，失败/超时/坏 JSON 自动降级规则并标注「规则推荐」。
- 数据规模：1000 道系统菜、69 个标签、9236 条 dish_tags、190 条 dish_options；13 张表（V4 新增 `recommendation_feedback`）。

---

## 3. 本轮完成的工作

### 3.1 V4.0 LLM 深化（提交 `bf24f15`）

| 里程碑 | 内容 | 关键文件 |
|---|---|---|
| **M4-a 本地 Ollama** | 本机 Ollama 0.13.5 + `qwen2.5:7b-instruct`（4.36GB）接通；能力检查 `local_ok`；OpenAI 兼容 `/v1/chat/completions`，本地免 Key；本地对话候选 18 道、对话/意图/解释超时 120s（前端 125s）、设置页测试连接 90s（前端 100s）；视觉 Provider 独立配置（`vision_provider/vision_model/vision_base_url/vision_api_key`，独立时绝不回退文本 Key） | `llm.py`、`settings.py`、`routers/settings.py`、`frontend/index.html`、`tests/v4-local-smoke.py` |
| **M4-b 多轮 / 换一批** | 前端内存保留最近 6 条对话（3 轮，不落库、不写 localStorage），请求带 `opts.conversation`；「换一批」走 `action=another`，避开 `recentShown` 最近 12 道；卡片支持「收起/展开」 | `prompts.py`、`routers/chat.py`、`frontend/index.html` |
| **M4-c 意图与临时条件** | 新建 `intent.py`：规则解析菜系/预算/口味/目标/时段/人数/忌口/辣度/不重油/换一批/追问；LLM 白名单补缺；临时画像不写回长期偏好；硬过滤 + 逐级放宽（辣度/清淡→预算→菜系→长期画像），硬忌口始终保留；返回中文 `intent.applied/relaxed` 提示 | `intent.py`（新建）、`prompts.py`、`routers/chat.py`、`frontend/index.html` |
| **M4-d 解释 / 反馈 / 评测** | 追问「为什么/辣不辣/多少钱/热量/份量」走 `strategy=explain`（`dish=null, top=[], explore=null`），模型失败回退规则文本；新增 `POST /api/chat/feedback`（accept/skip/another 写 `recommendation_feedback`，不存对话原文）；新增固定评测 32 条、V4 接口 17 条、Alpha 24 条、本地冒烟脚本 | `routers/chat.py`、`prompts.py`、`frontend/index.html`、`db/migration_v4_feedback.sql`、`tests/v4-*` |

### 3.2 规则引擎与体验调优（提交 `29adfa5` → `8a37dfd` → `41481c1`）

| 提交 | 改动 |
|---|---|
| `29adfa5` | ① 推荐分级改为按当前画像动态理论满分 `profile_max_score` 的百分比：优秀 ≥85%、标准 ≥75%、合格 ≥60%（无合格退回最高分同分档 fallback）；② 待补全自建菜（`tags_complete=0`）65% 保底分；③ 修复 `spicy=0` 被误判清淡 |
| `8a37dfd` | 3 道主推从“档间轮转”改为**槽位概率分档**（第1道 100% 优秀、第2道 40/50/10、第3道 35/40/25），explore 按 35/40/25 再抽 1 道；LLM prompt/解析层同步保证有优秀候选时 top 含优秀且优秀置顶 |
| `41481c1` | 缺档口径修正：某档缺失或被前面槽位抽空时，不再把该档权重全推给下一档，而是剔除该档后**其余档位按各自原始权重比例归一化**（例：无优秀时第2道标准:合格 = 50:10 → 83.3%/16.7%，第3道 = 40:25 → 61.5%/38.5%）；第1道仍按档位顺序降级（标准优先，其次合格） |

---

## 4. 关键规则口径（请 DSH 对照代码核对）

### 4.1 分级与评分

- 理论满分 `profile_max_score`：菜系 20 + 心情 15 + 预算 15 + 时段 15 + 口味 15 / 重口 15 + 目标（减脂 25 / 增肌 20 / 均衡 10 / 控糖 15），取非重口路线与重口路线中的较大值。
- 分级：`score ÷ 理论满分` ≥85% 优秀、≥75% 标准、≥60% 合格；全池都不足 60% 时退回 `fallback`（最高分同分档）。
- `qualified_scored` 对 `tags_complete=0` 的菜：分数只升不降到 `round(理论满分 × 65%)`（`INCOMPLETE_DEFAULT_PCT=65`），hits 首位写「标签待补全，按默认中等匹配暂估」，并带 `incompleteDefault=true`；`score_dish` 对它只按菜系/价格/软忌口等真实字段计分（跳过目标/心情/口味/时段，避免 `spicy=0` 误伤）。补全后 `tags_complete=1` 恢复正常评分。

### 4.2 3+1 抽档概率（前后端同口径）

| 槽位 | 优秀 | 标准 | 合格 |
|---|---:|---:|---:|
| 第 1 道 | **100%**（无优秀→100% 标准；无标准→100% 合格） | 0 | 0 |
| 第 2 道 | 40% | 50% | 10% |
| 第 3 道 | 35% | 40% | 25% |
| explore（第 4 道） | 35% | 40% | 25% |

- 缺档/被抽空：只在仍有菜的档位之间按各自原始权重比例归一化；若权重全为 0（仅第1道会如此）按 `TIER_ORDER = 优秀→标准→合格` 取第一个可用档；只剩 `fallback` 时用 `fallback`。
- 档内：未在 `recentShown` 的优先、没吃过的优先、同层随机；弹出即移除，**同一轮 top3+explore 不重复**。
- `strategy=explore` 掷骰子只在 top3 内把一道没吃过的菜轮换到主位，不改变档位分布；`dish/reason/debug` 严格等于 `top[0]`。
- 常量位置：后端 `backend/app/rules.py`（`TOP_TIER_WEIGHTS`、`EXPLORE_TIER_WEIGHTS`、`TIER_ORDER`、`_pick_weighted_tier`、`_pick_for_slot`、`recommend`）；前端 `frontend/index.html` 同名常量与 `pickWeightedTier/pickForSlot/recommend`。
- LLM 路径：`candidate_scored` 仍按 优秀→标准→合格 轮转提供候选（本地 18 / 云端 40），候选行带【优秀/标准/合格】；`prompts.SYSTEM_CHAT` 要求有优秀时第1道必优秀、第2/3道分散；`chat.py::_parse_llm_result` 在有优秀候选但 top 无优秀时，用第一道优秀替换 top 最后一条，并把优秀换到 `top[0]`（菜和理由一起移动）。模型漏 explore 且候选 ≥4 时从候选池补 1 道未在 top 的菜。

### 4.3 防重复与提示

- `recentShown` 由前端 `RECENT_SHOWN_LIMIT=12` 控制（最近 3 轮 3+1 的全部菜名，存 localStorage）；后端只接收列表，不设上限。
- 菜品不足时 `debug.pool_size` 供前端提示「菜品数量不足」；只有可选菜太少/全部最近展示过时才允许重复。

---

## 5. 验证证据（2026-12-31 最新全量回归）

| 测试 | 命令（仓库根） | 结果 |
|---|---|---|
| T6 前端逻辑 | `node tests\t6-logic-verify.js` | 10/10 |
| 前后端评分对拍 | `backend\.venv\Scripts\python.exe tests\v2d-parity.py` | ALL OK（12×1000=12000 组 0 失败） |
| V2-F 接口 | `backend\.venv\Scripts\python.exe tests\v2f-api-test.py` | 46/46 |
| V3 规则 | `backend\.venv\Scripts\python.exe tests\v3-rules-test.py` | 23/23（含概率统计断言） |
| V3 菜品 | `backend\.venv\Scripts\python.exe tests\v3-dishes-test.py` | 27/27 |
| V3 鉴权 | `backend\.venv\Scripts\python.exe tests\v3-auth-test.py` | 29/29 |
| V3 治理/用量 | `backend\.venv\Scripts\python.exe tests\v3-governance-test.py` | 15/15 |
| V3 接口 | `backend\.venv\Scripts\python.exe tests\v3-api-test.py` | 21/21 |
| V4 固定评测 | `backend\.venv\Scripts\python.exe tests\v4-eval-test.py` | 33/33 |
| V4 接口 | `backend\.venv\Scripts\python.exe tests\v4-api-test.py` | 17/17 |
| V4 Alpha | `backend\.venv\Scripts\python.exe tests\v4-alpha-test.py` | 24/24（Node 前端 16 + Python 后端 8） |
| 本地 Ollama 冒烟 | `backend\.venv\Scripts\python.exe tests\v4-local-smoke.py` | 最近成功 10/10（概率改动前）；概率改动后尝试时 Ollama 服务未启动（WinError 10061），**待复跑** |

概率统计实测（`v3-rules-test.py`）：

- 三档充足 N=4000：第1道 100% 优秀；第2道实测 优 41.0% / 标 49.1% / 合 9.9%；第3道 优 35.7% / 标 39.3% / 合 25.0%；同轮重复 0。
- 无优秀 N=3000：第1道 3000/3000 标准；第2道标准 82.9%（期望 83.3%）；第3道标准 60.6%（期望 61.5%）。

测试卫生说明：`v2d-parity.py` 运行后会在仓库根生成 8 位随机名 4 字节临时文件（已删）；全量回归后 `v3-dishes-test.py` 残留 2 条 mock `tags` 调用日志（已手工清理），是否在测试收尾统一清掉可一并审阅。

---

## 6. 已发现并修复的问题（Alpha 阶段，摘要）

| # | 现象 | 根因与修复 |
|---|---|---|
| 1 | 偏好保存 422（`portionSize='medium'` 超 5 字符） | 前端默认/回退统一为 `"中"` 并兼容旧缓存，测试锁住 |
| 2 | `POST /api/chat/feedback` 返回 ok 但反馈未落库 | `chat_feedback` 改为 `db.cursor(commit=True)` |
| 3 | 「这个辣不辣」被当成想吃辣；「够几个人吃」被当成 4 人聚餐 | `intent.py` 先识别追问问句并剥离问句词，再解析条件 |
| 4 | 「不要太辣/别太辣/少放点辣/不要吃辣」被解析成想吃辣；「不想吃太油」不触发清淡 | 扩充否定/微辣/清淡正则与短语移除表，补 4 条评测用例 |
| 5 | 本地 7B 冷启动时设置页「测试连接」60s 超时 | 后端 90s / 前端 100s；对话/意图/解释 120s / 125s |
| 6 | 本地 7B 偶发只返回 2 道 top 或漏 explore | prompt 强约束数量；解析层从候选池兜底补 explore（不编造候选外菜） |
| 7 | 待补全菜 `spicy=0` 被误判清淡、分数偏低永远进不了推荐 | 待补全菜跳过不确定维度，另加 65% 理论满分保底 |

---

## 7. 未完成 / 未验收 / 已知限制

| # | 项 | 现状 | 影响/建议 |
|---|---|---|---|
| 1 | 真实浏览器手工验收 | 仅用 Node 加载真实前端脚本 + DOM 桩 + 真实后端完成 Alpha；尚未 Chrome/Edge 人眼点验 | 样式、滚动、移动端布局、真实交互仍需负责人验收 |
| 2 | 真实云端 Key 联调 | DeepSeek/Kimi/OpenAI 真实 Key 尚未联调，目前 mock + 本地 7B 已覆盖 | 负责人验收项 |
| 3 | 本地视觉模型 | `vision_provider` 配置已测；`qwen2.5vl:3b` 未拉取、真实识图未联调 | 视需要做，或先用云端视觉 Key |
| 4 | 本地 7B 冒烟复跑 | Ollama 服务当前未启动（连接被拒）；概率改动后未复跑 | 启动 Ollama 后跑一次 `tests\v4-local-smoke.py` |
| 5 | `docs/01-核心契约/01-设计终稿.md` §6 口径 | 仍写旧的“档位优先/取最高/同分随机”，与当前概率分档不一致（该文档由 HP/负责人维护，本轮修改） | 打 tag 前建议由 HP 同步 §6.2/§6.3/§6.4（`docs/05-运维与提示词/38-用户使用提示词包.md`、`docs/03-交付与记录/40-V4交付记录.md` 已同步） |
| 6 | `docs/06-状态与看板/19-当前进度看板.md` | 仍停在 V4 初版描述与旧测试数字（如 v3-rules 20/20），未同步概率分档/最新回归 | 建议与 `docs/01-核心契约/01-设计终稿.md` 一并更新，避免交接误读 |
| 7 | 自建菜硬过滤边界 | `filter_dishes` / `intent.build_pool` 在打分前按菜系/预算硬过滤：自建菜菜系选「其他」而画像限定「川湘」时进不了池，65% 保底无效 | 是否放宽属产品口径，需负责人拍板 |
| 8 | 反馈只写不读 | `recommendation_feedback` 只留数，无读取/调权/屏蔽「不感兴趣」的接口 | 可作下一阶段 P1 |
| 9 | 匿名反馈归属 | 匿名反馈记默认用户（`users` 最小 id，当前 1）；已登录记本人；删用户外键置 NULL | 沿用 V3 审计口径；是否调整需拍板 |
| 10 | 安全/隐私边界 | 设置页模型配置全局共享；会话 token 明文存库 7 天；单进程限流；系统菜全局可编辑；同名菜唯一 | 沿用 V3 记录，简历项目可接受，若要上线需收口 |
| 11 | 反馈与标签补全的产品想法 | 外卖识图单开「外卖菜品」分类；LLM 不可用时自动批量补全待补全标签（目前已有默认分 + 手动/单菜补全） | 已记录为预留想法，未排期 |

---

## 8. 请 DSH 重点审阅的 6 个问题

1. **概率分档实现是否与口径逐条一致**：重点看 `rules._pick_weighted_tier` 的缺档归一化、`_pick_for_slot` 弹出即移除、`recommend` 中 explore 掷骰子只换位不改档位，以及前端 `pickWeightedTier/pickForSlot/recommend` 是否同口径；是否存在边界（仅剩 fallback、某档只剩 1 道、top 不足 3 道）行为异常。
2. **LLM 路径是否稀释了规则口径**：`candidate_scored` 只取轮转前 18/40 道是否可能把合格档/待补全菜截掉；`_parse_llm_result` 替换 top 最后一条并置顶优秀是否会破坏“不重复/explore 不重复”；7B 偶发返回 2 道是否还有漏网。
3. **65% 保底分的合理性与前置过滤矛盾**：保底是否真的让待补全菜进入推荐池；自建菜菜系「其他」被硬过滤的情况是否应在本阶段修（放宽硬过滤/提示用户选菜系），还是登记为已知限制。
4. **安全与隐私边界**：匿名反馈记默认用户、全局共享模型设置、token 明文 7 天、无反馈读取，这些在“个人项目写简历”的定位下是否可接受；有没有低成本必须补的项。
5. **文档与契约一致性**：`docs/01-核心契约/01-设计终稿.md` §6 与代码不一致、`docs/06-状态与看板/19-当前进度看板.md` 数字滞后，是否需要在打 `v3.0.0` / `v4.0.0` tag 前同步；是否还有其他交接文档会误导复现。
6. **测试证据是否足够**：现有 24 条 Alpha、33 条评测、17 条接口测试是否覆盖了“真实用户会点的路径”；真实浏览器和本地 7B 复跑是否必须作为打 tag 的前置门槛。

---

## 9. 下一步候选方案（请 DSH 给定优先级）

| 优先级 | 方案 | 内容 | 预计产出 |
|---|---|---|---|
| **P0** | 验收收口 | 真实浏览器 + 真实 Key / 本地 7B 复跑 + 本地视觉（可选）；修验收发现的问题；同步 `docs/01-核心契约/01-设计终稿.md` §6 与 `docs/06-状态与看板/19-当前进度看板.md`；打 tag `v3.0.0` → `v4.0.0` | 可演示、可复现的封版；push/tag 由负责人做 |
| **P1** | 反馈闭环调权 | 读取 `recommendation_feedback`：skip 菜品降权/短期屏蔽、accept 轻推；带上下限防跑偏；不改长期画像 | 个性化推荐从“只写入”变“会用” |
| **P1** | LLM 不可用体验补齐 | 待补全菜已可 65% 保底进池；补「模型不可用 → 提示并按默认标签暂估、接通后自动更正」的自动批量补全（需确认是否做） | 弱网/无 Key 场景体验闭环 |
| **P2** | 外卖识图独立菜品 | 外卖识别结果加入用户菜单，单开「外卖菜品」分类/来源，不混系统家常菜 | 产品新场景（预留想法） |
| **P2** | 上线与简历收尾 | 公网部署（服务器/Serverless + 生产 CORS）、README/演示材料、移动端适配复查 | 可投递链接与面试材料 |

**建议路径**：先让 DSH 审阅本报告 → 处理审阅意见与 P0 验收项（真实浏览器 / 7B 复跑 / 文档契约）→ 视剩余时间做 P1 反馈调权或标签补全 → 最后打 tag、部署、整理简历材料。不建议在未验收前继续加 P2 新场景。

---

## 10. 给 DSH 的只读复查提示词（可直接整段复制）

```text
你是独立复查人。请对「今天吃什么」项目的当前状态做只读复查，不要修改任何文件、不要提交、不要 git push。

【项目】D:\projects\today-eat-what（Windows / PowerShell，Bash 不可用）
- 技术栈：FastAPI(backend/app) + PyMySQL + MySQL 本地库 today_eat_what + 单文件前端 frontend/index.html + tests/。
- Python 只能用 backend\.venv\Scripts\python.exe（本机无全局 python）；Node 可用。
- 当前 HEAD：41481c1（本地提交，未 push）。请先 git log --oneline -6 与 git status --short 确认工作区干净；本轮改动范围：
  bf24f15 V4 LLM深化（多轮/换一批、意图解析与临时条件、解释与反馈、本地 Ollama）
  29adfa5 分档均衡 + 待补全自建菜 65% 保底
  8a37dfd 槽位概率分档（首道必优秀、后两道混合标准/合格）
  41481c1 缺档按剩余档原权重比例归一化

【背景与口径】详见 docs\03-交付与记录\41-阶段进度报告与DSH审阅提示.md（本报告）。
核心口径：
- 分级按当前画像理论满分 profile_max_score 的 85%/75%/60% 划分优秀/标准/合格；全不足 60% 时 fallback 最高分同分档。
- 3 道主推按槽位概率：第1道 100% 优秀（无则标准→合格降级）；第2道 优40/标50/合10；第3道 优35/标40/合25；explore 35/40/25。
- 缺档或被前面抽空时，剔除该档后剩余档位按原始权重比例归一化（无优秀时第2道 标准83.3/合格16.7，第3道 标准61.5/合格38.5）；同轮不重复；最近展示 recentShown（前端窗口 12）优先避开。
- 待补全自建菜 tags_complete=0：score_dish 只按真实字段计分，qualified_scored 保底理论满分 65%（hits 首位标注暂估），补全后恢复正常。
- LLM 路径：candidate_scored 按档轮转提供 18/40 候选并标【优秀/标准/合格】；SYSTEM_CHAT 要求第1道优秀、后两道分散；_parse_llm_result 有优秀但 top 无优秀时用优秀替换最后一条并置顶；失败/超时/坏 JSON 回退规则。

【必读文件】
docs\03-交付与记录\41-阶段进度报告与DSH审阅提示.md、docs\03-交付与记录\40-V4交付记录.md、docs\05-运维与提示词\38-用户使用提示词包.md
backend\app\rules.py（TOP_TIER_WEIGHTS、_pick_weighted_tier、_pick_for_slot、qualified_scored、score_dish、recommend、profile_max_score、grade_of_score）
backend\app\routers\chat.py（candidate_scored 调用、_parse_llm_result、explain、feedback、超时/回退）
backend\app\intent.py、backend\app\prompts.py、backend\app\llm.py
frontend\index.html（TOP_TIER_WEIGHTS、profileMaxScore/gradeOfScore/qualifiedScored、tierGroup、buildTierPools、pickWeightedTier、pickForSlot、recommend、RECENT_SHOWN_LIMIT）
tests\v3-rules-test.py、tests\v4-eval-test.py、tests\v4-api-test.py、tests\v4-alpha-test.py、tests\v4-local-smoke.py

【请按序检查并给“通过/有问题+证据”】
1. 规则正确性：对照报告 §4 逐条核对后端与前端概率分档、缺档归一化、fallback、同轮去重、explore 不重复与 top[0] 对齐。可运行：
   backend\.venv\Scripts\python.exe tests\v3-rules-test.py（期望 23/23）
   node tests\t6-logic-verify.js（期望 10/10）
   backend\.venv\Scripts\python.exe tests\v2d-parity.py（期望 ALL OK，跑完检查 git status 是否有 8 位随机名临时文件，如有请告知但不要改文件）
2. 规则与 LLM 路径一致性：candidate_scored 截断 18/40 是否可能漏掉合格档/待补全菜；_parse_llm_result 替换逻辑是否保证 top 仍不重复、explore 不重复；若可安全只读调用，验证 mock/规则接口行为。
3. 待补全菜 65% 保底：核对 score_dish 跳过不确定项、qualified_scored 保底与 hits 标注；检查 filter_dishes/intent.build_pool 在打分前的菜系/预算硬过滤是否会让“自建菜菜系=其他 + 画像限定川湘”永远进不了池（报告 §7.7），评估是否应在验收前修。
4. 数据与隐私边界：连库只读核对 dishes=1000、users=1、recommendation_feedback=0、llm_call_log=0；检查匿名反馈归属、全局设置、token 明文 7 天、反馈只写不读等是否与报告 §7 一致；检查前端/后端/日志无 API Key 泄露路径。
5. 文档一致性：docs\01-核心契约\01-设计终稿.md §6 仍是旧口径（档位优先/取最高）、docs\06-状态与看板\19-当前进度看板.md 测试数字滞后，判断打 tag 前必须同步哪些；报告 §4 与 docs\05-运维与提示词\38-用户使用提示词包.md、docs\03-交付与记录\40-V4交付记录.md 是否有互相矛盾。
6. 测试覆盖与验收门槛：运行（除本地 Ollama 冒烟外）全量回归并核对结果是否与报告 §5 一致：v2f 46/46、v3-dishes 27/27、v3-auth 29/29、v3-governance 15/15、v3-api 21/21、v4-eval 33/33、v4-api 17/17、v4-alpha 24/24。判断真实浏览器、真实云端 Key、本地 7B 复跑（当前 Ollama 服务未启动）、本地视觉模型是否应作为打 tag 的前置门槛。
7. 给出明确结论：是否建议按当前状态进入 P0 验收收口；P1 先做“反馈调权”还是“LLM 不可用标签补全”；有没有必须先修的 P0/P1 问题（列文件+行号+复现）。

【限制】只读复查，不要写文件、不要改数据库、不要提交、不要 push；不要输出任何密钥/token 值；测试跑完如有临时文件或残留数据请只报告不清理。
```
