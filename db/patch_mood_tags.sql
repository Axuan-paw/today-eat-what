-- ============================================================
-- V2 收尾 · T2：给现有 12 道菜补 mood 标签（docs/02-规划与手册/24-执行手册.md T2）
-- 作者：HP-V22（由执行会话按 24/25 落库）｜ 日期：2026-12-30
--
-- 【性质】幂等补丁，可重复执行：
--   tags 用 UNIQUE(name, category) + INSERT IGNORE
--   dish_tags 主键 (dish_id, tag_id) + INSERT IGNORE
--   重复跑只会「0 行受影响」，不会报错、也不会插重复行
--
-- 【为什么】dish_tags 里原本 mood 标签 0 条 → 心情 +15 规则永远是 0 分；
--   前端默认心情「平静」、下拉里的「疲惫」也不在 tags 词表里
--
-- 【执行】
--   mysql --default-character-set=utf8mb4 -u root -p today_eat_what < db/patch_mood_tags.sql
--   （或让后端用 pymysql 读本文件执行，见 docs/02-规划与手册/24-执行手册.md T2）
--
-- 【预期】tags 新增 2 行（平静 / 疲惫），dish_tags 新增 10 行
-- ============================================================

USE today_eat_what;

-- 一、补两个缺失的心情词
INSERT IGNORE INTO tags (name, category) VALUES
('平静','mood'),
('疲惫','mood');


-- 二、按 V1 DEFAULT_DISHES.suitableMood 给 8 道菜挂 mood（共 10 行）
--     黄焖鸡米饭 / 盖浇饭 / 兰州拉面 / 饺子 这 4 道 V1 里 suitableMood 就是空，不挂

-- 麻辣烫：低落、想解压（2）
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '麻辣烫' AS dish_name, '低落' AS tag_name
  UNION ALL SELECT '麻辣烫', '想解压'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = 'mood';

-- 番茄鸡蛋面：没胃口（1）
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '番茄鸡蛋面' AS dish_name, '没胃口' AS tag_name
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = 'mood';

-- 螺蛳粉：想解压（1）
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '螺蛳粉' AS dish_name, '想解压' AS tag_name
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = 'mood';

-- 汉堡套餐：想犒劳自己（1）
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '汉堡套餐' AS dish_name, '想犒劳自己' AS tag_name
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = 'mood';

-- 寿司：开心（1）
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '寿司' AS dish_name, '开心' AS tag_name
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = 'mood';

-- 炸鸡：低落、想解压（2）
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '炸鸡' AS dish_name, '低落' AS tag_name
  UNION ALL SELECT '炸鸡', '想解压'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = 'mood';

-- 烤肉饭：想犒劳自己（1）
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '烤肉饭' AS dish_name, '想犒劳自己' AS tag_name
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = 'mood';

-- 沙拉：没胃口（1）
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '沙拉' AS dish_name, '没胃口' AS tag_name
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = 'mood';


-- ============================================================
-- 三、核对（跑完手动确认）
--   SELECT COUNT(*) FROM dish_tags dt JOIN tags t ON t.id = dt.tag_id
--     WHERE t.category = 'mood';                     -- 期望 10
--   SELECT t.name, d.name FROM dish_tags dt
--     JOIN tags t ON t.id = dt.tag_id JOIN dishes d ON d.id = dt.dish_id
--     WHERE t.category = 'mood' ORDER BY d.id;       -- 期望 8 道菜、10 行
-- ============================================================
