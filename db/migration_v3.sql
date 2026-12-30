-- migration_v3.sql · V3.0 结构迁移（幂等，可重复执行）
-- 用途：dishes 表新增 owner_id（用户自建菜）与 tags_complete（标签是否完整）
-- 执行方式（先经负责人看 SQL 确认后再执行）：
--   cmd /c "mysql -u root -p --default-character-set=utf8mb4 today_eat_what < db\migration_v3.sql"
-- 说明：MySQL 8.0 不支持 ADD COLUMN IF NOT EXISTS，这里用 information_schema + PREPARE 做幂等判断。
-- 老 1000 道菜默认 owner_id=NULL / tags_complete=1，无需回填；不删任何数据。

SET NAMES utf8mb4;
SET @db := DATABASE();

-- 1) dishes.owner_id
SET @exists := (
  SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = @db AND TABLE_NAME = 'dishes' AND COLUMN_NAME = 'owner_id'
);
SET @sql := IF(@exists = 0,
  "ALTER TABLE dishes ADD COLUMN owner_id INT NULL COMMENT 'NULL=系统菜；非空=用户自建菜' AFTER serving",
  'SELECT 1 AS skipped_owner_id');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- 2) dishes.tags_complete
SET @exists := (
  SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = @db AND TABLE_NAME = 'dishes' AND COLUMN_NAME = 'tags_complete'
);
SET @sql := IF(@exists = 0,
  "ALTER TABLE dishes ADD COLUMN tags_complete TINYINT NOT NULL DEFAULT 1 COMMENT '1=标签完整；0=简略待补全' AFTER owner_id",
  'SELECT 1 AS skipped_tags_complete');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- 3) 索引 idx_dishes_owner（外键也需要索引）
SET @exists := (
  SELECT COUNT(*) FROM information_schema.STATISTICS
  WHERE TABLE_SCHEMA = @db AND TABLE_NAME = 'dishes' AND INDEX_NAME = 'idx_dishes_owner'
);
SET @sql := IF(@exists = 0,
  'ALTER TABLE dishes ADD INDEX idx_dishes_owner (owner_id)',
  'SELECT 1 AS skipped_idx');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- 4) 外键 fk_dishes_owner（可选，33/34 推荐）：删用户时把其自建菜归为系统菜（owner_id=NULL），不删菜
SET @exists := (
  SELECT COUNT(*) FROM information_schema.TABLE_CONSTRAINTS
  WHERE CONSTRAINT_SCHEMA = @db AND TABLE_NAME = 'dishes' AND CONSTRAINT_NAME = 'fk_dishes_owner'
);
SET @sql := IF(@exists = 0,
  'ALTER TABLE dishes ADD CONSTRAINT fk_dishes_owner FOREIGN KEY (owner_id) REFERENCES users(id) ON DELETE SET NULL',
  'SELECT 1 AS skipped_fk');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SELECT 'migration_v3 done' AS result;
