-- V4.3 账户安全：users 增加密保问题与答案哈希（幂等、只增列、不删改现有数据）
-- 用法（负责人确认后）：mysql -u root -p --default-character-set=utf8mb4 today_eat_what < db/migration_v5_account_security.sql
-- 说明：MySQL 8.0 不支持 ADD COLUMN IF NOT EXISTS，这里用 information_schema + PREPARE 做幂等判断。
SET NAMES utf8mb4;
SET @db := DATABASE();

SET @exists := (
  SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = @db AND TABLE_NAME = 'users' AND COLUMN_NAME = 'security_question'
);
SET @sql := IF(@exists = 0,
  "ALTER TABLE users ADD COLUMN security_question VARCHAR(200) NULL COMMENT '密保问题（V4.3 账户安全；忘记密码认证用）' AFTER password_hash",
  'SELECT 1 AS skipped_security_question');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @exists := (
  SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = @db AND TABLE_NAME = 'users' AND COLUMN_NAME = 'security_answer_hash'
);
SET @sql := IF(@exists = 0,
  "ALTER TABLE users ADD COLUMN security_answer_hash VARCHAR(255) NULL COMMENT '密保答案 PBKDF2 哈希（V4.3；不存明文、不回显）' AFTER security_question",
  'SELECT 1 AS skipped_security_answer_hash');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SELECT 'migration_v5_account_security done' AS result;
