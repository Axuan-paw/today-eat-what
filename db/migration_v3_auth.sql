-- migration_v3_auth.sql · V3.0 M3-d 配置隔离（最小用户体系）迁移（幂等，可重复执行）
-- 用途：users 表新增密码哈希列；新建会话表 user_sessions
-- 执行方式（先经负责人看 SQL 确认后再执行）：
--   cmd /c "mysql -u root -p --default-character-set=utf8mb4 today_eat_what < db\migration_v3_auth.sql"
-- 说明：
--   1) 老用户 Axuan 的 password_hash 保持 NULL（= 未设密码，匿名仍落默认用户，旧行为不变）。
--   2) 不删改任何现有数据。
--   3) MySQL 8.0 不支持 ADD COLUMN IF NOT EXISTS，这里用 information_schema + PREPARE 做幂等判断。

SET NAMES utf8mb4;
SET @db := DATABASE();

-- 1) users.password_hash（NULL = 还没设密码；格式 pbkdf2$迭代数$salt_hex$hash_hex）
SET @exists := (
  SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = @db AND TABLE_NAME = 'users' AND COLUMN_NAME = 'password_hash'
);
SET @sql := IF(@exists = 0,
  "ALTER TABLE users ADD COLUMN password_hash VARCHAR(255) NULL COMMENT 'PBKDF2 密码哈希（NULL=未设密码）' AFTER username",
  'SELECT 1 AS skipped_password_hash');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- 2) user_sessions（token 存库、7 天过期；删用户级联删会话）
CREATE TABLE IF NOT EXISTS user_sessions (
  token       CHAR(64) PRIMARY KEY COMMENT '会话 token（secrets.token_urlsafe(32)）',
  user_id     INT NOT NULL COMMENT '所属用户',
  created_at  DATETIME DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  expires_at  DATETIME NOT NULL COMMENT '过期时间（创建后 7 天）',
  KEY idx_user_sessions_user (user_id),
  KEY idx_user_sessions_expires (expires_at),
  CONSTRAINT fk_user_sessions_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='登录会话表（V3.0 M3-d）';

SELECT 'migration_v3_auth done' AS result;
