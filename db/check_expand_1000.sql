-- 扩菜至 1000 道后的数据体检 SQL（只读，不修改任何数据）
-- 用法：mysql -u root -p --default-character-set=utf8mb4 today_eat_what < db/check_expand_1000.sql
-- 或进入 mysql 后：USE today_eat_what; SOURCE db/check_expand_1000.sql;
-- 基准日期：2026-12-30（扩菜 200 -> 1000，新增 800 道之后）

SELECT '== 1. 总量（期望 1000 / 69 / 9236 / 190）==' AS section;
SELECT (SELECT COUNT(*) FROM dishes) AS dishes,
       (SELECT COUNT(*) FROM tags) AS tags,
       (SELECT COUNT(*) FROM dish_tags) AS dish_tags,
       (SELECT COUNT(*) FROM dish_options) AS dish_options;

SELECT '== 2. tags 按类目（期望 cuisine11 type15 taste7 health7 mood7 meal5 ingredient17）==' AS section;
SELECT category, COUNT(*) AS n FROM tags GROUP BY category ORDER BY n DESC, category;

SELECT '== 3. 每道菜的类目覆盖（cuisine/type/taste/mood/meal 都应为 1000；health 应 >=600；ingredient 忌口词）==' AS section;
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

SELECT '== 8. 扩菜专项（期望 疲惫 62 / 油炸 70 / health 覆盖 655 / <=20元高蛋白非油炸 114 / 菜上 goal 词 0 / REVIEW- 0）==' AS section;
SELECT
  (SELECT COUNT(*) FROM dish_tags dt JOIN tags t ON t.id = dt.tag_id WHERE t.category = 'mood' AND t.name = '疲惫') AS mood_pilao,
  (SELECT COUNT(*) FROM dish_tags dt JOIN tags t ON t.id = dt.tag_id WHERE t.category = 'health' AND t.name = '油炸') AS health_youzha,
  (SELECT COUNT(DISTINCT dt.dish_id) FROM dish_tags dt JOIN tags t ON t.id = dt.tag_id WHERE t.category = 'health') AS health_covered,
  (SELECT COUNT(*) FROM dishes d WHERE d.price <= 20
     AND EXISTS (SELECT 1 FROM dish_tags dt JOIN tags t ON t.id = dt.tag_id WHERE dt.dish_id = d.id AND t.category = 'health' AND t.name = '高蛋白')
     AND NOT EXISTS (SELECT 1 FROM dish_tags dt JOIN tags t ON t.id = dt.tag_id WHERE dt.dish_id = d.id AND t.category = 'health' AND t.name = '油炸')
  ) AS cheap_highprotein_nofried,
  (SELECT COUNT(*) FROM dish_tags dt JOIN tags t ON t.id = dt.tag_id WHERE t.name IN ('减脂', '增肌', '控糖')) AS goal_words_on_dishes,
  (SELECT COUNT(*) FROM dishes WHERE name LIKE 'REVIEW-%' OR name LIKE 'V3-%') AS tmp_dishes;

SELECT '== 9. 没挂任何菜的标签（期望只剩 health 的 减脂 / 增肌 / 控糖 3 个 goal 词）==' AS section;
SELECT t.category, t.name
FROM tags t LEFT JOIN dish_tags dt ON dt.tag_id = t.id
GROUP BY t.id, t.category, t.name
HAVING COUNT(dt.dish_id) = 0
ORDER BY t.category, t.name;

SELECT '== 10. 菜系分布 ==' AS section;
SELECT t.name AS cuisine, COUNT(*) AS n
FROM dishes d JOIN dish_tags dt ON dt.dish_id = d.id JOIN tags t ON t.id = dt.tag_id AND t.category = 'cuisine'
GROUP BY t.name ORDER BY n DESC;

SELECT '== 11. 类型分布（前端按类型分组的依据）==' AS section;
SELECT t.name AS type, COUNT(*) AS n
FROM dishes d JOIN dish_tags dt ON dt.dish_id = d.id JOIN tags t ON t.id = dt.tag_id AND t.category = 'type'
GROUP BY t.name ORDER BY n DESC;

SELECT '== 12. 时段分布（可多选，合计 > 1000 正常）==' AS section;
SELECT t.name AS meal, COUNT(*) AS n
FROM dishes d JOIN dish_tags dt ON dt.dish_id = d.id JOIN tags t ON t.id = dt.tag_id AND t.category = 'meal'
GROUP BY t.name ORDER BY n DESC;

SELECT '== 13. 可调项组：每道菜每个选项组恰好 1 个 is_default（应 0 行）==' AS section;
SELECT dish_id, option_name, SUM(is_default) AS default_n, COUNT(*) AS vals
FROM dish_options
GROUP BY dish_id, option_name
HAVING default_n <> 1;

SELECT '== 14. 可调项：选项值重复或超长（应 0 行）==' AS section;
SELECT dish_id, option_name, option_value, COUNT(*) AS n
FROM dish_options
GROUP BY dish_id, option_name, option_value HAVING n > 1 OR CHAR_LENGTH(option_value) > 20;

SELECT '== 15. 油炸 70 道名单（与 docs/03-交付与记录/36-扩菜至1000记录.md 一致）==' AS section;
SET SESSION group_concat_max_len = 100000;
SELECT t.name, COUNT(*) AS n, GROUP_CONCAT(d.name ORDER BY d.id SEPARATOR '、') AS dishes
FROM dish_tags dt JOIN tags t ON t.id = dt.tag_id JOIN dishes d ON d.id = dt.dish_id
WHERE t.category = 'health' AND t.name = '油炸'
GROUP BY t.name;
