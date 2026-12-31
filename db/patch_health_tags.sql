-- ============================================================
-- V2 收尾 · T3：健康维度标签（docs/02-规划与手册/24-执行手册.md T3 + docs/04-数据与内容/25-扩菜清单草案.md §2.2）
-- 作者：HP-V22（由执行会话按 24/25 落库）｜ 日期：2026-12-30
--
-- 【性质】幂等补丁，可重复执行（INSERT IGNORE + UNIQUE / 联合主键）
--
-- 【为什么】health 类原本只有 减脂/增肌/控糖 三个「用户目标」，
--   菜上没有任何可判的「属性」→ 规则没法区分油炸 / 高蛋白 / 清淡
--
-- 【口径】health 类同时承载两类东西：
--   用户目标：减脂 / 增肌 / 控糖（这些不挂在菜上）
--   菜品属性：高蛋白 / 油炸 / 低脂 / 蔬菜（本次新增，只挂菜）
--
-- 【执行】
--   mysql --default-character-set=utf8mb4 -u root -p today_eat_what < db/patch_health_tags.sql
--
-- 【预期】tags 新增 4 行，dish_tags 新增 11 行
-- ============================================================

USE today_eat_what;

-- 一、补 4 个菜品属性词
INSERT IGNORE INTO tags (name, category) VALUES
('高蛋白','health'),
('油炸','health'),
('低脂','health'),
('蔬菜','health');


-- 二、给现有 12 道菜挂（共 11 行）

-- 油炸：炸鸡、汉堡套餐（2 行）
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '炸鸡' AS dish_name, '油炸' AS tag_name
  UNION ALL SELECT '汉堡套餐', '油炸'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = 'health';

-- 高蛋白：炸鸡、烤肉饭、兰州拉面、寿司（4 行）
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '炸鸡' AS dish_name, '高蛋白' AS tag_name
  UNION ALL SELECT '烤肉饭', '高蛋白'
  UNION ALL SELECT '兰州拉面', '高蛋白'
  UNION ALL SELECT '寿司',   '高蛋白'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = 'health';

-- 低脂：沙拉、番茄鸡蛋面、兰州拉面（3 行）
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '沙拉' AS dish_name, '低脂' AS tag_name
  UNION ALL SELECT '番茄鸡蛋面', '低脂'
  UNION ALL SELECT '兰州拉面',   '低脂'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = 'health';

-- 蔬菜：沙拉、番茄鸡蛋面（2 行）
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '沙拉' AS dish_name, '蔬菜' AS tag_name
  UNION ALL SELECT '番茄鸡蛋面', '蔬菜'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = 'health';


-- ============================================================
-- 三、核对
--   SELECT COUNT(*) FROM dish_tags dt JOIN tags t ON t.id = dt.tag_id
--     WHERE t.category = 'health';                    -- 期望 11
--   SELECT t.name, GROUP_CONCAT(d.name ORDER BY d.id) FROM dish_tags dt
--     JOIN tags t ON t.id = dt.tag_id JOIN dishes d ON d.id = dt.dish_id
--     WHERE t.category = 'health' GROUP BY t.name;
--   -- 期望：油炸=炸鸡,汉堡套餐 / 高蛋白=炸鸡,烤肉饭,兰州拉面,寿司
--   --       低脂=番茄鸡蛋面,兰州拉面,沙拉 / 蔬菜=沙拉,番茄鸡蛋面
-- ============================================================
