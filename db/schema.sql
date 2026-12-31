-- ============================================================
-- 今天吃什么 · V2.0 B 阶段 建表脚本（MySQL 8）
-- 作者：DB 会话（数据库全流程负责人）
-- 日期：2026-10-13
-- 依据：docs/01-核心契约/01-设计终稿.md §7.1（V2-B 表设计修订 · HP-V22）
--
-- 表清单（V2 初版 10 张 + V3 登录会话/调用日志 2 张 + V4 推荐反馈 1 张 + V4.1 用户私有模型配置 1 张 = 现共 14 张）
--   基础表 3：users / dishes / tags
--   从表   4：user_profiles / dining_companions / dish_options / pick_history
--   中间表 3：dish_tags / companion_avoid_tags / user_preference_tags
--   安全/治理/记忆 4：user_sessions / llm_call_log / recommendation_feedback / user_private_settings
--
-- 【执行前须知】执行本脚本要项目负责人明确同意：
--   1) 脚本含 CREATE DATABASE，会在 MySQL 里新建一个库（不动现有任何数据）
--   2) 脚本不含任何 DROP / DELETE / TRUNCATE，但重复执行会因表已存在而报错
--   3) 数据库名：today_eat_what
--
-- 【与 §7.1 的一致性说明】（DB 会话填写，供 HP-V22 核对）
--   - 已按决策 6 完成 SQLite → MySQL 8 转写：
--       INTEGER PRIMARY KEY AUTOINCREMENT -> INT NOT NULL AUTO_INCREMENT PRIMARY KEY
--       每张表补 ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
--       pick_history 补上主键 id（原稿漏）
--   - 已按决策 1 新增第 10 张表 dish_options
--   - 已按决策 4 把 tags.category 扩为 6 类（新增 meal）；再按决策 10 扩为 7 类（新增 type）
--       已建好的库用 ALTER 改 CHECK，不要 DROP 重建（改结构不删数据）
--   - 【维护提醒】2026-10-14 发现本文件 tags 部分的「7 类」改动曾被回退成 6 类（其余改动未受影响）；
--       要改本文件请先告知 DB 会话，否则两边会互相覆盖——db/ 尚未纳入 git，覆盖了无版本可查
--   - 已按决策 5 在 user_profiles 增加 meal_period
--   - 【已定稿（决策 1 · 2026-10-13 负责人拍板）】dish_options.option_value 存文本（VARCHAR），
--       不指向 tags.id —— 可调值是另一类东西，避免「微辣 / 中辣」这类纯档位污染 tags.category 的语义
--   - 【spicy 收紧】dishes.spicy 建成 NOT NULL DEFAULT 0：
--       决策 2 已明确「永远有值，不辣的菜为 0」，可空会让 CHECK 出现「UNKNOWN 即通过」的模糊地带
--   - 【两处轻微增强，可删，删掉不影响其它表】
--       a) user_profiles.updated_at 加 ON UPDATE CURRENT_TIMESTAMP
--          （不加的话它永远等于创建时间，"最后更新时间"名不副实）
--       b) tags.category 加 CHECK 枚举（决策 4 + 10 已明确 7 个取值）
--       注：user_preference_tags.kind 故意不加 CHECK，因为决策 5 预留了将来的 kind='meal'
--   - 【pick_history 的删除行为（决策 8）】两个外键用 ON DELETE SET NULL（不是 CASCADE）：
--       删用户 / 菜下架时，历史记录保留、对应列置空，保证「只增不改」的流水不被连带清掉；
--       代价是该两列必须允许 NULL，以后查历史要处理「无主记录」
--   - 【未额外建索引】外键会自动带索引；本项目数据量小，按需再加
-- ============================================================

CREATE DATABASE IF NOT EXISTS today_eat_what
  DEFAULT CHARACTER SET utf8mb4
  DEFAULT COLLATE utf8mb4_0900_ai_ci;

USE today_eat_what;

-- ------------------------------------------------------------
-- 1. users 用户表
--    生活比喻：户口本的一页，一个人占一行
-- ------------------------------------------------------------
CREATE TABLE users (
  id            INT NOT NULL AUTO_INCREMENT PRIMARY KEY COMMENT '用户ID，自动编号',
  username      VARCHAR(50) NOT NULL COMMENT '用户名，唯一且必填',
  password_hash VARCHAR(255) NULL COMMENT 'PBKDF2 密码哈希（NULL=未设密码，V3.0 M3-d；格式 pbkdf2$迭代$salt_hex$hash_hex）',
  security_question VARCHAR(200) NULL COMMENT '密保问题（V4.3 账户安全；忘记密码认证用）',
  security_answer_hash VARCHAR(255) NULL COMMENT '密保答案 PBKDF2 哈希（V4.3；不存明文、不回显）',
  created_at    DATETIME DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  UNIQUE KEY uk_users_username (username)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='用户表（V3.0 支持最简登录/会话，匿名仍可用；V4.3 增加密保问题）';

-- 登录会话表（V3.0 M3-d）
CREATE TABLE user_sessions (
  token       CHAR(64) PRIMARY KEY COMMENT '会话 token（secrets.token_urlsafe(32)）',
  user_id     INT NOT NULL COMMENT '所属用户',
  created_at  DATETIME DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  expires_at  DATETIME NOT NULL COMMENT '过期时间（创建后 7 天）',
  KEY idx_user_sessions_user (user_id),
  KEY idx_user_sessions_expires (expires_at),
  CONSTRAINT fk_user_sessions_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='登录会话表（V3.0 M3-d）';

-- 模型调用日志表（V3.0 M3-e）：每次 LLM 调用（成功/失败，含 mock）写一行，不含 prompt/回复/key
CREATE TABLE llm_call_log (
  id                BIGINT NOT NULL AUTO_INCREMENT PRIMARY KEY COMMENT '调用ID，自动编号',
  created_at        DATETIME DEFAULT CURRENT_TIMESTAMP COMMENT '调用时间',
  user_id           INT NULL COMMENT '触发用户；匿名/系统调用为 NULL',
  provider          VARCHAR(20) COMMENT '模型提供方：deepseek|mock|custom...',
  model             VARCHAR(60) COMMENT '模型名',
  purpose           VARCHAR(20) NOT NULL COMMENT '用途：chat|tags|vision|test',
  ok                TINYINT(1) NOT NULL DEFAULT 0 COMMENT '1=成功；0=失败',
  error_code        VARCHAR(40) NULL COMMENT '失败错误码：timeout|http_401|rate_limited|bad_json|not_configured...',
  prompt_tokens     INT NULL COMMENT '输入 token 数（响应 usage.prompt_tokens）',
  completion_tokens INT NULL COMMENT '输出 token 数（响应 usage.completion_tokens）',
  latency_ms        INT NULL COMMENT '端到端耗时（毫秒，含重试）',
  estimated_cost    DECIMAL(10,6) NULL DEFAULT NULL COMMENT '预估成本（元，按 LLM_PRICE_JSON 估算；无价目为 0）',
  KEY idx_llm_log_time (created_at),
  KEY idx_llm_log_user (user_id),
  CONSTRAINT fk_llm_call_log_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='模型调用日志与用量（V3.0 M3-e 调用治理）';


-- ------------------------------------------------------------
-- 2. dishes 菜品表
--    只存「这道菜本身不会变的东西」；可调属性不在这里
-- ------------------------------------------------------------
CREATE TABLE dishes (
  id          INT NOT NULL AUTO_INCREMENT PRIMARY KEY COMMENT '菜品ID，自动编号',
  name        VARCHAR(50) NOT NULL COMMENT '菜名，唯一且必填',
  price       DECIMAL(6,2) COMMENT '静态参考价（不进模型，决策 3）',
  calories    INT COMMENT '热量，单位 kcal',
  spicy       TINYINT NOT NULL DEFAULT 0 COMMENT '基础辣度 0-5，不辣的菜为 0（决策 2）',
  heaviness   VARCHAR(10) COMMENT '轻重：light|medium|heavy',
  serving     VARCHAR(10) DEFAULT 'single' COMMENT 'single|share，默认 single',
  owner_id    INT NULL COMMENT 'NULL=系统菜；非空=用户自建菜（V3.0）',
  tags_complete TINYINT NOT NULL DEFAULT 1 COMMENT '1=标签完整；0=简略待补全（V3.0）',
  created_at  DATETIME DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  UNIQUE KEY uk_dishes_name (name),
  KEY idx_dishes_owner (owner_id),
  CONSTRAINT chk_dishes_spicy     CHECK (spicy BETWEEN 0 AND 5),
  CONSTRAINT chk_dishes_heaviness CHECK (heaviness IN ('light','medium','heavy')),
  CONSTRAINT chk_dishes_serving   CHECK (serving IN ('single','share')),
  CONSTRAINT fk_dishes_owner FOREIGN KEY (owner_id) REFERENCES users(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='菜品表';


-- ------------------------------------------------------------
-- 3. tags 标签表`today_eat_what`
--    一张表统管所有「形容词」，靠 category 分 7 栏
-- ------------------------------------------------------------
CREATE TABLE tags (
  id        INT NOT NULL AUTO_INCREMENT PRIMARY KEY COMMENT '标签ID，自动编号',
  name      VARCHAR(20) NOT NULL COMMENT '标签名，如 川菜 / 微辣 / 晚餐',
  category  VARCHAR(20) NOT NULL COMMENT '7 类：cuisine|taste|health|mood|ingredient|meal|type（决策 4 + 10）',
  UNIQUE KEY uk_tags_name_category (name, category),
  CONSTRAINT chk_tags_category CHECK (category IN
    ('cuisine','taste','health','mood','ingredient','meal','type'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='标签表：共享词库，菜/用户/搭子都引用它';


-- ------------------------------------------------------------
-- 4. user_profiles 用户画像
--    user_id 既是主键又是外键 → 数据库层面保证「一人只一份」
-- ------------------------------------------------------------
CREATE TABLE user_profiles (
  user_id       INT NOT NULL PRIMARY KEY COMMENT '用户ID：既是主键又是外键，一人只一份',
  hometown      VARCHAR(20) COMMENT '家乡（底层口味）',
  current_city  VARCHAR(20) COMMENT '现居地（现实供给）',
  budget        DECIMAL(6,2) COMMENT '这餐预算',
  mood          VARCHAR(20) COMMENT '当前心情（本次可改的上下文）',
  headcount     TINYINT DEFAULT 1 COMMENT '用餐人数，默认 1',
  portion_size  VARCHAR(5) COMMENT '饭量：小/中/大',
  age_range     VARCHAR(10) COMMENT '年龄段（不参与规则打分）',
  gender        VARCHAR(10) COMMENT '性别（不参与规则打分）',
  meal_period   VARCHAR(10) COMMENT '本餐时段，与 mood 同级（决策 5）',
  updated_at    DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '最后更新时间',
  CONSTRAINT fk_user_profiles_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='用户画像：与 users 一对一';


-- ------------------------------------------------------------
-- 5. dish_tags 菜品 ⇄ 标签（N:M）
--    一行 = 「这道菜贴了这个标签」这一个事实
-- ------------------------------------------------------------
CREATE TABLE dish_tags (
  dish_id  INT NOT NULL COMMENT '菜品ID → dishes.id',
  tag_id   INT NOT NULL COMMENT '标签ID → tags.id',
  PRIMARY KEY (dish_id, tag_id),
  CONSTRAINT fk_dish_tags_dish FOREIGN KEY (dish_id) REFERENCES dishes(id) ON DELETE CASCADE,
  CONSTRAINT fk_dish_tags_tag  FOREIGN KEY (tag_id)  REFERENCES tags(id)   ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='中间表：菜品 ⇄ 标签';


-- ------------------------------------------------------------
-- 6. dish_options 菜品可调属性（明细表，不是中间表）
--    规矩：有行 = 该属性可调；没行 = 固定不可调
-- ------------------------------------------------------------
CREATE TABLE dish_options (
  id            INT NOT NULL AUTO_INCREMENT PRIMARY KEY COMMENT '选项ID，自动编号',
  dish_id       INT NOT NULL COMMENT '菜品ID → dishes.id',
  option_name   VARCHAR(20) NOT NULL COMMENT '可调属性名：spicy_level|soup_base|cilantro|portion',
  option_value  VARCHAR(20) NOT NULL COMMENT '可选取值，如 中辣 / 清汤（决策 1：存文本，已定稿）',
  is_default    TINYINT(1) DEFAULT 0 COMMENT '是否默认取值：1=是，0=否',
  extra_price   DECIMAL(6,2) DEFAULT 0 COMMENT '加料加价，通常 0',
  UNIQUE KEY uk_dish_options (dish_id, option_name, option_value),
  CONSTRAINT fk_dish_options_dish FOREIGN KEY (dish_id) REFERENCES dishes(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='菜品可调属性（决策 1：属性的可变性）';


-- ------------------------------------------------------------
-- 7. dining_companions 搭子表（1:N）
--    搭子不是系统用户，所以不能塞进 users
-- ------------------------------------------------------------
CREATE TABLE dining_companions (
  id       INT NOT NULL AUTO_INCREMENT PRIMARY KEY COMMENT '搭子ID，自动编号',
  user_id  INT NOT NULL COMMENT '这是谁的搭子 → users.id',
  name     VARCHAR(30) NOT NULL COMMENT '搭子称呼，如 小明',
  CONSTRAINT fk_dining_companions_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='搭子表：一个用户有多个搭子';


-- ------------------------------------------------------------
-- 8. companion_avoid_tags 搭子 ⇄ 忌口标签（N:M）
-- ------------------------------------------------------------
CREATE TABLE companion_avoid_tags (
  companion_id INT NOT NULL COMMENT '搭子ID → dining_companions.id',
  tag_id       INT NOT NULL COMMENT '忌口标签ID → tags.id',
  PRIMARY KEY (companion_id, tag_id),
  CONSTRAINT fk_companion_avoid_companion FOREIGN KEY (companion_id) REFERENCES dining_companions(id) ON DELETE CASCADE,
  CONSTRAINT fk_companion_avoid_tag       FOREIGN KEY (tag_id)       REFERENCES tags(id)              ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='中间表：搭子 ⇄ 忌口标签';


-- ------------------------------------------------------------
-- 9. user_preference_tags 用户 ⇄ 标签（N:M）
--    比另两张中间表多一个 kind，区分「喜欢」和「忌口」
-- ------------------------------------------------------------
CREATE TABLE user_preference_tags (
  user_id  INT NOT NULL COMMENT '用户ID → users.id',
  tag_id   INT NOT NULL COMMENT '标签ID → tags.id',
  kind     VARCHAR(10) NOT NULL COMMENT '用途：taste|goal|avoid_hard|avoid_soft（预留 meal，故不设 CHECK）',
  PRIMARY KEY (user_id, tag_id, kind),
  CONSTRAINT fk_user_pref_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  CONSTRAINT fk_user_pref_tag  FOREIGN KEY (tag_id)  REFERENCES tags(id)  ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='中间表：用户 ⇄ 标签，靠 kind 区分用途';


-- ------------------------------------------------------------
-- 10. pick_history 抽取历史
--     只增不改的流水账；原稿缺主键，本次补上（决策 6）
--     两个外键用 ON DELETE SET NULL（决策 8）：删用户 / 菜下架时，历史留下、该列置空
-- ------------------------------------------------------------
CREATE TABLE pick_history (
  id          INT NOT NULL AUTO_INCREMENT PRIMARY KEY COMMENT '记录ID：原稿漏主键，本次补上',
  user_id     INT NULL COMMENT '谁抽的 → users.id（可空：删用户时置空，历史留下）',
  dish_id     INT NULL COMMENT '抽到哪道菜 → dishes.id（可空：菜下架时置空，历史留下）',
  source      VARCHAR(10) COMMENT '来源：llm|rule|random',
  strategy    VARCHAR(10) COMMENT '策略：exploit|explore|fallback',
  reason      TEXT COMMENT '推荐理由',
  created_at  DATETIME DEFAULT CURRENT_TIMESTAMP COMMENT '抽取时间',
  CONSTRAINT fk_pick_history_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE SET NULL,
  CONSTRAINT fk_pick_history_dish FOREIGN KEY (dish_id) REFERENCES dishes(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='抽取历史流水：V3.0 长期记忆的地基';


-- ------------------------------------------------------------
-- 11. recommendation_feedback 推荐反馈（V4 / M4-d）
--     记录「就吃这个 / 不感兴趣 / 换一批」，为后续记忆调权留数据；
--     只存菜名与动作，不存对话原文；匿名用户记为默认用户（users 最小 id），删用户时置空。
-- ------------------------------------------------------------
CREATE TABLE recommendation_feedback (
  id          BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY COMMENT '记录ID',
  user_id     INT NULL COMMENT '谁点的 → users.id（匿名记默认用户；删用户时置空）',
  dish_id     INT NULL COMMENT '关联菜品 → dishes.id（可空：换一批可为空）',
  dish_name   VARCHAR(80) NOT NULL DEFAULT '' COMMENT '菜品名称快照',
  action      VARCHAR(16) NOT NULL COMMENT '动作：accept|skip|another',
  source      VARCHAR(16) NULL COMMENT '推荐来源：llm|rule|random',
  created_at  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '反馈时间',
  KEY idx_feedback_user_time (user_id, created_at),
  KEY idx_feedback_dish (dish_id),
  CONSTRAINT fk_feedback_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE SET NULL,
  CONSTRAINT fk_feedback_dish FOREIGN KEY (dish_id) REFERENCES dishes(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='推荐反馈（就吃这个/不感兴趣/换一批）';


-- ------------------------------------------------------------
-- 12. user_private_settings 用户私有模型配置（V4.1）
--     一人一条；存该用户自己的模型配置与 API Key（隐私信息）。
--     接口永不回显 Key 字面量；匿名临时 Key 仅在服务端内存暂存 30 分钟，不落此表。
-- ------------------------------------------------------------
CREATE TABLE user_private_settings (
  user_id           INT NOT NULL PRIMARY KEY COMMENT '所属用户 → users.id，一人一条',
  llm_provider      VARCHAR(20) NOT NULL DEFAULT 'deepseek' COMMENT '文本模型 provider',
  llm_base_url      VARCHAR(300) NOT NULL DEFAULT '' COMMENT '文本模型 Base URL',
  llm_model         VARCHAR(100) NOT NULL DEFAULT '' COMMENT '文本模型名',
  llm_api_key       VARCHAR(300) NULL COMMENT '文本模型 API Key（隐私信息，仅后端使用）',
  vision_provider   VARCHAR(20) NOT NULL DEFAULT '' COMMENT '视觉模型 provider；空=复用文本',
  vision_model      VARCHAR(100) NOT NULL DEFAULT '' COMMENT '视觉模型名',
  vision_base_url   VARCHAR(300) NOT NULL DEFAULT '' COMMENT '视觉模型 Base URL',
  vision_api_key    VARCHAR(300) NULL COMMENT '视觉模型 API Key（隐私信息，仅后端使用）',
  created_at        DATETIME DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  updated_at        DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '最后更新时间',
  CONSTRAINT fk_user_private_settings_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='用户私有模型配置与 API Key（隐私信息，仅本人读写）';


-- ------------------------------------------------------------
-- 13. user_api_keys 账号级 API Key 库（V4.7）
--     按「用户 + 用途(llm/vision) + 服务商」保留 Key；切换模型/服务商不丢 Key，切回自动恢复。
--     接口只返回已保存的服务商名称列表，不回显 Key 字面量；db/migration_v6_api_keys.sql 幂等迁移。
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS user_api_keys (
  user_id    INT NOT NULL COMMENT '所属用户 → users.id',
  kind       VARCHAR(16) NOT NULL COMMENT '用途：llm=文本模型，vision=独立视觉模型',
  provider   VARCHAR(20) NOT NULL COMMENT '服务商：deepseek|kimi|openai|ollama|custom',
  api_key    VARCHAR(300) NOT NULL COMMENT 'API Key（账号隐私信息，不通过接口回显、不写日志）',
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  updated_at DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '最后更新时间',
  PRIMARY KEY (user_id, kind, provider),
  CONSTRAINT fk_user_api_keys_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='账号级 API Key 库（按服务商分别保留，切换模型不丢 Key）';


-- ============================================================
-- 执行后的自查（手动跑这几条，别猜）
--   SHOW TABLES;                                   -- 应该正好 15 张（含 user_sessions、llm_call_log、recommendation_feedback、user_private_settings、user_api_keys）
--   SELECT COUNT(*) FROM information_schema.tables
--     WHERE table_schema='today_eat_what';         -- 应该返回 15
--   SHOW CREATE TABLE user_profiles;               -- 看 user_id 是不是既 PK 又 FK
--   SHOW CREATE TABLE dish_tags;                   -- 看联合主键和两个外键
--   SHOW CREATE TABLE user_private_settings;       -- 看 user_id 为 PK 且 FK ON DELETE CASCADE
--   SHOW CREATE TABLE user_api_keys;               -- 看联合主键 (user_id, kind, provider) 与外键
-- ============================================================
