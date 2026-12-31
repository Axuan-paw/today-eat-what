-- 扩菜至 2000 道后的数据体检 SQL（只读，不修改任何数据）
-- 用法：mysql -u root -p --default-character-set=utf8mb4 today_eat_what < db/check_expand_2000.sql
-- 或进入 mysql 后：USE today_eat_what; SOURCE db/check_expand_2000.sql;
-- 基准日期：2026-12-31（扩菜 1000 -> 2000，新增 1000 道日常外卖常见菜之后）

SELECT '== 1. 总量（期望 2000 / 69 / 18101 / 190）==' AS section;
SELECT (SELECT COUNT(*) FROM dishes) AS dishes,
       (SELECT COUNT(*) FROM tags) AS tags,
       (SELECT COUNT(*) FROM dish_tags) AS dish_tags,
       (SELECT COUNT(*) FROM dish_options) AS dish_options;

SELECT '== 2. tags 按类目（期望 cuisine11 type15 taste7 health7 mood7 meal5 ingredient17）==' AS section;
SELECT category, COUNT(*) AS n FROM tags GROUP BY category ORDER BY n DESC, category;

SELECT '== 3. 每道菜的类目覆盖（cuisine/type/taste/mood/meal 都应为 2000；health 应 >=1400；ingredient 忌口词）==' AS section;
SELECT t.category, COUNT(DISTINCT dt.dish_id) AS covered
FROM tags t JOIN dish_tags dt ON dt.tag_id = t.id
GROUP BY t.category ORDER BY covered DESC;

SELECT '== 4. 缺 cuisine/type/taste/mood/meal 的菜（应全部为 0）==' AS section;
SELECT
  SUM(cuisine_n = 0) AS no_cuisine,
  SUM(type_n = 0) AS no_type,
  SUM(taste_n = 0) AS no_taste,
  SUM(mood_n = 0) AS no_mood,
  SUM(meal_n = 0) AS no_meal
FROM (
  SELECT d.id,
    SUM(t.category = 'cuisine') AS cuisine_n,
    SUM(t.category = 'type')    AS type_n,
    SUM(t.category = 'taste')   AS taste_n,
    SUM(t.category = 'mood')    AS mood_n,
    SUM(t.category = 'meal')    AS meal_n
  FROM dishes d
  LEFT JOIN dish_tags dt ON dt.dish_id = d.id
  LEFT JOIN tags t ON t.id = dt.tag_id
  GROUP BY d.id
) x;

SELECT '== 5. 一道菜多个 cuisine 或 type（应 0 行）==' AS section;
SELECT d.name, t.category, COUNT(*) AS n
FROM dishes d JOIN dish_tags dt ON dt.dish_id = d.id JOIN tags t ON t.id = dt.tag_id
WHERE t.category IN ('cuisine', 'type')
GROUP BY d.id, t.category HAVING n > 1;

SELECT '== 6. 重名菜（应 0 行）==' AS section;
SELECT name, COUNT(*) AS n FROM dishes GROUP BY name HAVING n > 1;

SELECT '== 7. 基础字段越界（应全部为 0）==' AS section;
SELECT
  SUM(price IS NULL OR price <= 0) AS bad_price,
  SUM(calories IS NULL OR calories < 40 OR calories > 1500) AS bad_kcal,
  SUM(spicy IS NULL OR spicy < 0 OR spicy > 5) AS bad_spicy,
  SUM(heaviness NOT IN ('light', 'medium', 'heavy')) AS bad_heaviness,
  SUM(serving NOT IN ('single', 'share')) AS bad_serving
FROM dishes;

SELECT '== 8. 类型分布（饭 358 / 面 399 / 粉 130，饭面粉合计 887 占 44.35%）==' AS section;
SELECT t.name AS type, COUNT(*) AS n
FROM dishes d JOIN dish_tags dt ON dt.dish_id = d.id JOIN tags t ON t.id = dt.tag_id AND t.category = 'type'
GROUP BY t.name ORDER BY n DESC;

SELECT '== 9. 菜系分布 ==' AS section;
SELECT t.name AS cuisine, COUNT(*) AS n
FROM dishes d JOIN dish_tags dt ON dt.dish_id = d.id JOIN tags t ON t.id = dt.tag_id AND t.category = 'cuisine'
GROUP BY t.name ORDER BY n DESC;

SELECT '== 10. 健康标签分布（health 覆盖 1427 道）==' AS section;
SELECT t.name AS health, COUNT(*) AS n
FROM dishes d JOIN dish_tags dt ON dt.dish_id = d.id JOIN tags t ON t.id = dt.tag_id AND t.category = 'health'
GROUP BY t.name ORDER BY n DESC;

SELECT '== 11. 时段分布（可多选，合计 > 2000 正常）==' AS section;
SELECT t.name AS meal, COUNT(*) AS n
FROM dishes d JOIN dish_tags dt ON dt.dish_id = d.id JOIN tags t ON t.id = dt.tag_id AND t.category = 'meal'
GROUP BY t.name ORDER BY n DESC;

SELECT '== 12. 价格分布（<=20 1006 / 20~35 728 / >35 266，最低 3 最高 168）==' AS section;
SELECT
  SUM(price <= 20) AS le20,
  SUM(price > 20 AND price <= 35) AS p20_35,
  SUM(price > 35) AS gt35,
  MIN(price) AS min_price,
  MAX(price) AS max_price
FROM dishes;

SELECT '== 13. 常见日常外卖样例存在性（期望 6）==' AS section;
SELECT COUNT(*) AS common_samples
FROM dishes
WHERE name IN ('鱼香肉丝盖饭', '排骨焖饭', '重庆豌杂面', '酸辣土豆丝', '卤肉卷饼', '黄焖鸡米饭');

SELECT '== 14. 可调项组：每道菜每个选项组恰好 1 个 is_default（应 0 行）==' AS section;
SELECT dish_id, option_name, SUM(is_default) AS default_n, COUNT(*) AS vals
FROM dish_options
GROUP BY dish_id, option_name
HAVING default_n <> 1;

SELECT '== 15. 可调项：选项值重复或超长（应 0 行）==' AS section;
SELECT dish_id, option_name, option_value, COUNT(*) AS n
FROM dish_options
GROUP BY dish_id, option_name, option_value HAVING n > 1 OR CHAR_LENGTH(option_value) > 20;
