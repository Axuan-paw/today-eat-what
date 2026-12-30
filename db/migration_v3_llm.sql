-- migration_v3_llm.sql · V3.0 M3-e 调用治理（用量与成本记录）迁移（幂等，可重复执行）
-- 用途：新建 llm_call_log 表，记录每次模型调用（成功/失败）的 tokens、耗时、预估成本
-- 执行方式（先经负责人看 SQL 确认后再执行）：
--   cmd /c "mysql -u root -p --default-character-set=utf8mb4 today_eat_what < db\migration_v3_llm.sql"
-- 说明：只记用量与元信息，不落 prompt / 回复原文 / api_key；user_id 可为 NULL（匿名/测试调用），删用户置 NULL。

SET NAMES utf8mb4;

CREATE TABLE IF NOT EXISTS llm_call_log (
  id                 BIGINT AUTO_INCREMENT PRIMARY KEY,
  created_at         DATETIME DEFAULT CURRENT_TIMESTAMP COMMENT '调用时间',
  user_id            INT NULL COMMENT '所属用户；NULL=匿名/测试',
  provider           VARCHAR(20) NULL COMMENT 'provider：deepseek/kimi/openai/ollama/custom/mock',
  model              VARCHAR(60) NULL COMMENT '模型名',
  purpose            VARCHAR(20) NOT NULL COMMENT '用途：chat|tags|vision|test',
  ok                 TINYINT(1) NOT NULL DEFAULT 0 COMMENT '1=成功；0=失败',
  error_code         VARCHAR(40) NULL COMMENT '失败错误码（timeout/http_401/rate_limited/bad_json 等）',
  prompt_tokens      INT NULL,
  completion_tokens  INT NULL,
  latency_ms         INT NULL COMMENT '耗时（毫秒）',
  estimated_cost     DECIMAL(10,6) NULL COMMENT '预估成本（元，按 LLM_PRICE_JSON 计算；未配价目为 0）',
  KEY idx_llm_log_time (created_at),
  KEY idx_llm_log_user (user_id),
  CONSTRAINT fk_llm_call_log_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='模型调用用量与成本日志（V3.0 M3-e，不存 prompt/回复原文/key）';

SELECT 'migration_v3_llm done' AS result;
