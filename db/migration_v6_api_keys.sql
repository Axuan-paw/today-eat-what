-- migration_v6_api_keys.sql · 账号级 API Key 安全库（V4.7）
-- 用途：同一个账号内按「用途 + 服务商」分别保留 API Key；切换模型/服务商时不会清空旧 Key，切回自动恢复。
-- 说明：表内保存 Key 本体（账号隐私信息）；HTTP 接口只返回已保存的服务商名称列表，绝不回显 Key，也不写日志。
-- 执行：可重复执行；后端首次使用也会自动 CREATE TABLE IF NOT EXISTS。
-- 兼容：旧 user_private_settings.llm_api_key / vision_api_key 里的当前激活 Key 会在读取/更新时自动回填进本表。

SET NAMES utf8mb4;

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

SELECT 'migration_v6_api_keys done' AS result;
