-- migration_v4_private_settings.sql · 用户私有模型配置（隐私信息）迁移（幂等，可重复执行）
-- 用途：登录用户把整套文本/视觉模型配置 + API Key 存入本人私有记录（仅本人读写，接口不回显 Key 字面量）。
-- 说明：匿名用户的临时 Key 不落库、不写 backend/.env，只保存在服务端进程内存（30 分钟 TTL）；
--       登录后可在前端点「立即登录」把匿名临时配置认领到本表（账号已有配置时不覆盖）。
-- 执行：由后端 venv Python 通过 db 连接执行 db/migration_v4_private_settings.sql（或 mysql 客户端 < 本文件）。

SET NAMES utf8mb4;

CREATE TABLE IF NOT EXISTS user_private_settings (
  user_id           INT NOT NULL COMMENT '所属用户 → users.id，一人一条',
  llm_provider      VARCHAR(20) NOT NULL DEFAULT 'deepseek' COMMENT '文本模型 provider：deepseek|kimi|openai|ollama|custom',
  llm_base_url      VARCHAR(300) NOT NULL DEFAULT '' COMMENT '文本模型 Base URL',
  llm_model         VARCHAR(100) NOT NULL DEFAULT '' COMMENT '文本模型名',
  llm_api_key       VARCHAR(300) NULL COMMENT '文本模型 API Key（隐私信息，仅后端使用，不通过接口回显）',
  vision_provider   VARCHAR(20) NOT NULL DEFAULT '' COMMENT '视觉模型 provider；空=复用文本',
  vision_model      VARCHAR(100) NOT NULL DEFAULT '' COMMENT '视觉模型名',
  vision_base_url   VARCHAR(300) NOT NULL DEFAULT '' COMMENT '视觉模型 Base URL',
  vision_api_key    VARCHAR(300) NULL COMMENT '视觉模型 API Key（隐私信息，仅后端使用，不通过接口回显）',
  created_at        DATETIME DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  updated_at        DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '最后更新时间',
  PRIMARY KEY (user_id),
  CONSTRAINT fk_user_private_settings_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='用户私有模型配置与 API Key（隐私信息，仅本人读写；不存对话原文）';

SELECT 'migration_v4_private_settings done' AS result;
