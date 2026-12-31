# 今天吃什么 · AI 美食推荐助手

一个接入大语言模型的 C 端「今天吃什么」点餐推荐应用：先理解你的偏好、预算、心情和本餐场景，再从 **2000 道**日常菜品里做 3+1 推荐；没有配置云端 Key 时也能用本地 Ollama 或规则引擎正常运行。

> 当前版本：**V4.7**（2026-12-31，账号级 API Key 库 + 首页随机日常问题 + 大模型生成池）
> 完整设计与验收记录见 `docs/`；收口清单见 `docs/02-规划与手册/49-收口验收与后续路线规划.md`。

## 功能

- **对话推荐**：多轮上下文、3+1 推荐（3 道主推 + 1 道惊喜）、换一批、追问解释（为什么推荐 / 辣不辣 / 多少钱）、反馈记录。
- **规则引擎兜底**：按画像和本轮临时条件（预算、菜系、口味、忌口、时段、人数等）动态加权分档（优秀 / 标准 / 合格），`mood/口味/时段` 为软偏好，硬忌口始终过滤。
- **菜品库**：2000 道常见外卖菜品，69 个标签、190 组可调项；支持用户自建菜与「我的菜」。
- **模型配置按身份隔离**：登录用户配置存 `user_private_settings`，API Key 另按服务商存账号级 Key 库 `user_api_keys`（切换模型/服务商不清空旧 Key，切回自动恢复；显式 `api_key=""` 才删除当前服务商 Key）；匿名配置与临时 Key 库只放后端内存（TTL 30 分钟）；Key 不回显、不写日志；登录时自动认领匿名配置，账号缺 Key 时自动补全缺失字段（不覆盖账号已有 Key，旧配置行回填只补空位）。
- **首页随机日常问题**：每次打开随机展示 6 条快捷问题；有可用大模型时生成 10 条日常问题池（缓存 30 分钟、失败负缓存 2 分钟）并随机抽取，模型不可用/坏 JSON/超时回退本地 38 条题库。
- **模型调用治理**：超时、重试、限流、并发限制、用量统计、失败降级与规则回退。
- **账号与安全**：注册 / 登录 / 退出、修改密码、密保问题找回（答案 PBKDF2 哈希、失败限流）。
- **识图（仅云端视觉 API）**：上传外卖截图识别菜品；未配置视觉 Key、或视觉 Provider 指向本地 Ollama 时明确提示、不编造。本地 Ollama 仅用于文本对话。
- **其他**：口味/本餐时段低权重软偏好、本机时间自动时段、临时口味/汤类关键词、删除/编辑二次确认、建议问题、390px 移动端布局。

## 技术栈

- 前端：单文件原生 HTML + CSS + JavaScript（无构建、无 npm 运行依赖）
- 后端：Python 3.10+（开发环境 3.14）+ FastAPI + Uvicorn + PyMySQL 原生 SQL
- 数据库：MySQL 8（`utf8mb4`）
- 模型：本地 Ollama（默认 `qwen2.5:7b-instruct`，仅文本）；云端 OpenAI 兼容 API（DeepSeek / Kimi / OpenAI / 自定义）；视觉仅支持云端 OpenAI 兼容 API

## 目录结构

```text
today-eat-what/
├── backend/                 # FastAPI 后端
│   ├── main.py
│   ├── requirements.txt
│   ├── .env.example         # 环境变量模板（复制为 .env 后填写，勿提交 .env）
│   └── app/
│       ├── api_key_vault.py / settings.py / rules.py / intent.py / prompts.py / llm.py / home_prompts.py / auth.py / db.py / repo.py
│       └── routers/         # auth / chat / dishes / profile / recommend / settings / system / vision
├── frontend/                # 单文件前端
│   ├── index.html
│   └── config.example.js    # 可选：本地 API 地址模板（复制为 config.local.js）
├── db/                      # schema / seed / 扩菜补丁 / 迁移 SQL / 校验脚本
├── tests/                   # 回归测试（Python + Node）
├── launcher/                # Windows 一键启动器源码（launcher.py / 首次配置向导 / VBS / 图标）
├── tools/                   # 便携启动包构建脚本
├── docs/                    # 设计、执行手册、交付记录与看板
└── README.md
```

## 本地启动

前置：Python 3.10+、MySQL 8、Node（仅跑前端逻辑测试时需要）、可选 Ollama（本地文本模型）。

### 1. 准备数据库

创建数据库 `today_eat_what`（`utf8mb4`），按以下顺序用 `--default-character-set=utf8mb4` 导入 SQL（Windows 可用 `cmd /c "mysql ... < db\\xxx.sql"` 或 mysql 客户端 `source`）：

```text
db/schema.sql
db/seed.sql
db/patch_expand_dishes.sql
db/patch_health_tags.sql
db/patch_mood_tags.sql
db/patch_expand_200.sql
db/patch_expand_1000.sql
db/patch_expand_2000.sql
db/migration_v3.sql
db/migration_v3_auth.sql
db/migration_v3_llm.sql
db/migration_v4_feedback.sql
db/migration_v4_private_settings.sql
db/migration_v5_account_security.sql
db/migration_v6_api_keys.sql
```

> 本仓库开发机已有完整库时无需重复导入；补丁均设计为可重复执行/幂等（以对应交付记录为准）。

### 2. 启动后端

```powershell
cd backend
python -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
Copy-Item .env.example .env   # 填写 DB_*；LLM_* 可留默认，登录后也可在设置页配置
.\.venv\Scripts\python.exe -m uvicorn main:app --host 127.0.0.1 --port 8000
```

健康检查：`GET http://127.0.0.1:8000/api/health` -> `{"status":"ok"}`。

### 3. 启动前端

```powershell
python -m http.server 5173 --directory frontend
```

浏览器打开 `http://127.0.0.1:5173/index.html`。若前端由其他地址提供，请复制 `frontend/config.example.js` 为 `frontend/config.local.js` 并填写 `apiBase`（后端 CORS 当前放行 `127.0.0.1:5173` / `localhost:5173`）。

### 4. 可选：本地 Ollama

```powershell
ollama pull qwen2.5:7b-instruct
ollama serve
```

默认文本模型为本地 Ollama；未启动时系统自动降级规则引擎并提示。视觉识别不接本地 Ollama。

### 5. 一键启动包（Windows 便携版）

构建命令（仓库根目录，需要已有 `backend\.venv` 依赖）：

```powershell
backend\.venv\Scripts\python.exe tools\build_portable.py
```

产物：

- 目录：`dist\今天吃什么-v4.7-便携启动包\`（可直接双击使用；包名与当前版本一致）
- 压缩包：`dist\今天吃什么-v4.7-便携启动包.zip`（不含任何私密配置）

包内自带便携 Python 3.14、后端依赖、前端页面、启动器与图标，不需要另装 Python。首次运行弹出数据库配置向导，只把 `DB_*` 保存到包内 `data\config.env`（该目录不进入 zip，发给别人前删除 `data` 即可）。之后双击桌面「今天吃什么」或包内「启动今天吃什么.bat」会自动启动后端 `:8000` + 前端 `:5173` 并打开浏览器；包内「停止今天吃什么.bat」只停止由启动器拉起的进程；移动启动包后双击「创建桌面快捷方式.bat」可重建快捷方式（使用当前包位置和图标）。

## 配置与边界

- **不要提交** `backend/.env`、`frontend/config.local.js`、`.tmpcheck/`、`截图/外卖截图/` 等本地/私密文件。
- API Key 当前以明文列存放在本地 `user_private_settings` 与 `user_api_keys`（**演示定位，上线前需改为加密存储或密钥管理服务**）；匿名配置仅后端内存暂存（TTL 30 分钟）；会话 token 存库 7 天；密保仅 10 次失败限流、无验证码/邮箱。
- 模型调用限流/重试/并发为单进程内存实现，不做分布式限流。
- 当前不做：本地视觉识别、验证码/邮件找回、多用户后台、真实下单支付。

## 测试

在仓库根目录运行（需 MySQL 已初始化、后端依赖已安装）：

> 注意：V4.6 清理时删除了 `backend/.env`，直接跑测试会报 `Access denied for user 'root' (using password: NO)`。请先按 `backend/.env.example` 新建 `backend/.env` 填好 DB_*，或从 `dist\今天吃什么-v4.6-便携启动包\data\config.env` 只把 `DB_*` 注入当前 PowerShell 进程环境（完整命令见 `docs/03-交付与记录/53-V4.7阶段交付报告（供DSH审阅）.md` §4.2，不要打印/提交私有值）。

```powershell
$env:PYTHONPYCACHEPREFIX = "D:\projects\today-eat-what\.tmpcheck\pycache"
backend\.venv\Scripts\python.exe tests\v11-key-vault-home-prompts-test.py
backend\.venv\Scripts\python.exe tests\v10-reply-tone-test.py
backend\.venv\Scripts\python.exe tests\v5-private-settings-test.py
backend\.venv\Scripts\python.exe tests\v2d-parity.py
# 其余：v2f / v3-rules / v3-dishes / v3-auth / v3-governance / v3-api / v4-eval / v4-api / v4-alpha / v5 / v6 / v7 / v8 / v9 / v4-local-smoke
node tests\t6-logic-verify.js
```

各测试会自行清理插入的临时数据；不要对生产库执行。完整回归数字与验收记录见 `docs/06-状态与看板/19-当前进度看板.md` 与 `docs/02-规划与手册/49-收口验收与后续路线规划.md`。
