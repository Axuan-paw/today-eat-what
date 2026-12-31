-- ============================================================
-- V2 收尾 · T5：扩菜 12 → 32 道（docs/04-数据与内容/25-扩菜清单草案.md §三 定稿版）
-- 作者：HP-V22（由执行会话按 25 落库）｜ 日期：2026-12-30
--
-- 【性质】幂等补丁，可重复执行：
--   tags      UNIQUE(name, category) + INSERT IGNORE
--   dishes    UNIQUE(name) + INSERT IGNORE
--   dish_tags 主键 (dish_id, tag_id) + INSERT IGNORE
--   dish_options UNIQUE(dish_id, option_name, option_value) + INSERT IGNORE
--   重复跑只会「0 行受影响」，不会插重复行、不会报错
--
-- 【不动 seed.sql】seed 是「空库初始化」的一次性脚本，重复执行会撞 UNIQUE；
--   本次扩菜全部走本补丁，seed 保持 2026-10-16 已核对通过的状态
--
-- 【执行】
--   mysql --default-character-set=utf8mb4 -u root -p today_eat_what < db/patch_expand_dishes.sql
--
-- 【预期增量】tags +5（type 粥/小食/家常菜、cuisine 江浙/粤式）
--             dishes +20、dish_tags +153、dish_options +30
--   → 执行后：tags 57 / dishes 32 / dish_tags 229 / dish_options 63
--   （docs/04-数据与内容/25-扩菜清单草案.md §四 写 tags=56 是漏算了「粤式」——25 的新菜里皮蛋瘦肉粥、清蒸鱼都用粤式，
--     而库里 cuisine 词表原本只有 川湘/北方/西北/西式/日韩/其他。实际应为 57，见汇报。）
-- ============================================================

USE today_eat_what;

-- ============================================================
-- 一、补词表：type 3 个 + cuisine 2 个
--     江浙 / 粤式 其实前端「菜系」下拉里早就有（index.html 的 profileCuisine），
--     但 tags 表里一直没有 → 选这两个菜系时过滤后必然为空，这次补上才对得上
-- ============================================================
INSERT IGNORE INTO tags (name, category) VALUES
('粥','type'),
('小食','type'),
('家常菜','type'),
('江浙','cuisine'),
('粤式','cuisine');


-- ============================================================
-- 二、20 道新菜（基础字段，价格/热量为估算参考值，同 docs/04-数据与内容/25-扩菜清单草案.md §3.1）
-- ============================================================
INSERT IGNORE INTO dishes (name, price, calories, spicy, heaviness, serving) VALUES
('皮蛋瘦肉粥', 12.00, 350, 0, 'light',  'single'),
('小米粥',      6.00, 180, 0, 'light',  'single'),
('豆浆油条',    9.00, 450, 0, 'medium', 'single'),
('煎饼果子',   12.00, 480, 1, 'medium', 'single'),
('小笼包',     12.00, 420, 0, 'medium', 'single'),
('牛肉面',     20.00, 580, 2, 'medium', 'single'),
('酸辣粉',     15.00, 480, 4, 'heavy',  'single'),
('麻辣香锅',   35.00, 850, 4, 'heavy',  'share'),
('清蒸鱼',     38.00, 320, 0, 'light',  'share'),
('番茄炒蛋',   15.00, 280, 0, 'light',  'single'),
('宫保鸡丁',   26.00, 560, 3, 'medium', 'single'),
('扬州炒饭',   22.00, 650, 0, 'medium', 'single'),
('日式咖喱饭', 26.00, 700, 1, 'heavy',  'single'),
('韩式拌饭',   25.00, 600, 2, 'medium', 'single'),
('意式肉酱面', 30.00, 650, 0, 'medium', 'single'),
('披萨',       45.00, 900, 0, 'heavy',  'share'),
('三明治',     18.00, 400, 0, 'light',  'single'),
('鸡胸肉沙拉', 28.00, 320, 0, 'light',  'single'),
('烤红薯',      8.00, 200, 0, 'light',  'single'),
('炸串',       15.00, 600, 3, 'heavy',  'share');


-- ============================================================
-- 三、新菜的 dish_tags（共 153 行，按 docs/04-数据与内容/25-扩菜清单草案.md §3.2 逐道列）
--     写法同 seed.sql：临时小表 + JOIN 名称，不写死 id
-- ============================================================

-- 1 皮蛋瘦肉粥：粤式 / 粥 / 清淡 / 低脂 / 没胃口·低落 / 早餐·夜宵 = 8
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '皮蛋瘦肉粥' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '皮蛋瘦肉粥', '粥',   'type'
  UNION ALL SELECT '皮蛋瘦肉粥', '清淡', 'taste'
  UNION ALL SELECT '皮蛋瘦肉粥', '低脂', 'health'
  UNION ALL SELECT '皮蛋瘦肉粥', '没胃口', 'mood'
  UNION ALL SELECT '皮蛋瘦肉粥', '低落',   'mood'
  UNION ALL SELECT '皮蛋瘦肉粥', '早餐', 'meal'
  UNION ALL SELECT '皮蛋瘦肉粥', '夜宵', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 2 小米粥：北方 / 粥 / 清淡 / 低脂 / 没胃口·平静 / 早餐·夜宵 = 8
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '小米粥' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '小米粥', '粥',   'type'
  UNION ALL SELECT '小米粥', '清淡', 'taste'
  UNION ALL SELECT '小米粥', '低脂', 'health'
  UNION ALL SELECT '小米粥', '没胃口', 'mood'
  UNION ALL SELECT '小米粥', '平静',   'mood'
  UNION ALL SELECT '小米粥', '早餐', 'meal'
  UNION ALL SELECT '小米粥', '夜宵', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 3 豆浆油条：北方 / 小食 / 油炸 / 开心 / 早餐 = 5
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '豆浆油条' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '豆浆油条', '小食', 'type'
  UNION ALL SELECT '豆浆油条', '油炸', 'health'
  UNION ALL SELECT '豆浆油条', '开心', 'mood'
  UNION ALL SELECT '豆浆油条', '早餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 4 煎饼果子：北方 / 小食 / 开心 / 早餐·夜宵 = 5
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '煎饼果子' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '煎饼果子', '小食', 'type'
  UNION ALL SELECT '煎饼果子', '开心', 'mood'
  UNION ALL SELECT '煎饼果子', '早餐', 'meal'
  UNION ALL SELECT '煎饼果子', '夜宵', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 5 小笼包：江浙 / 小食 / 清淡 / 开心·想犒劳自己 / 早餐·午餐·下午茶 = 8
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '小笼包' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '小笼包', '小食', 'type'
  UNION ALL SELECT '小笼包', '清淡', 'taste'
  UNION ALL SELECT '小笼包', '开心',       'mood'
  UNION ALL SELECT '小笼包', '想犒劳自己', 'mood'
  UNION ALL SELECT '小笼包', '早餐',   'meal'
  UNION ALL SELECT '小笼包', '午餐',   'meal'
  UNION ALL SELECT '小笼包', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 6 牛肉面：西北 / 面 / 重口 / 高蛋白 / 想犒劳自己 / 午餐·晚餐 = 7
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '牛肉面' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '牛肉面', '面',     'type'
  UNION ALL SELECT '牛肉面', '重口',   'taste'
  UNION ALL SELECT '牛肉面', '高蛋白', 'health'
  UNION ALL SELECT '牛肉面', '想犒劳自己', 'mood'
  UNION ALL SELECT '牛肉面', '午餐', 'meal'
  UNION ALL SELECT '牛肉面', '晚餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 7 酸辣粉：川湘 / 粉 / 重口·川味 / 想解压 / 午餐·晚餐·夜宵 = 8
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '酸辣粉' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '酸辣粉', '粉',   'type'
  UNION ALL SELECT '酸辣粉', '重口', 'taste'
  UNION ALL SELECT '酸辣粉', '川味', 'taste'
  UNION ALL SELECT '酸辣粉', '想解压', 'mood'
  UNION ALL SELECT '酸辣粉', '午餐', 'meal'
  UNION ALL SELECT '酸辣粉', '晚餐', 'meal'
  UNION ALL SELECT '酸辣粉', '夜宵', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 8 麻辣香锅：川湘 / 家常菜 / 重口·川味 / 高蛋白 / 想解压·想犒劳自己 / 午餐·晚餐·夜宵 = 10
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '麻辣香锅' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '麻辣香锅', '家常菜', 'type'
  UNION ALL SELECT '麻辣香锅', '重口',   'taste'
  UNION ALL SELECT '麻辣香锅', '川味',   'taste'
  UNION ALL SELECT '麻辣香锅', '高蛋白', 'health'
  UNION ALL SELECT '麻辣香锅', '想解压',     'mood'
  UNION ALL SELECT '麻辣香锅', '想犒劳自己', 'mood'
  UNION ALL SELECT '麻辣香锅', '午餐', 'meal'
  UNION ALL SELECT '麻辣香锅', '晚餐', 'meal'
  UNION ALL SELECT '麻辣香锅', '夜宵', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 9 清蒸鱼：粤式 / 家常菜 / 清淡 / 高蛋白·低脂 / 开心·平静 / 午餐·晚餐 = 9
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '清蒸鱼' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '清蒸鱼', '家常菜', 'type'
  UNION ALL SELECT '清蒸鱼', '清淡',   'taste'
  UNION ALL SELECT '清蒸鱼', '高蛋白', 'health'
  UNION ALL SELECT '清蒸鱼', '低脂',   'health'
  UNION ALL SELECT '清蒸鱼', '开心', 'mood'
  UNION ALL SELECT '清蒸鱼', '平静', 'mood'
  UNION ALL SELECT '清蒸鱼', '午餐', 'meal'
  UNION ALL SELECT '清蒸鱼', '晚餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 10 番茄炒蛋：其他 / 家常菜 / 清淡 / 低脂·蔬菜 / 没胃口·低落·平静 / 早餐·午餐·晚餐 = 11
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '番茄炒蛋' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '番茄炒蛋', '家常菜', 'type'
  UNION ALL SELECT '番茄炒蛋', '清淡',   'taste'
  UNION ALL SELECT '番茄炒蛋', '低脂',   'health'
  UNION ALL SELECT '番茄炒蛋', '蔬菜',   'health'
  UNION ALL SELECT '番茄炒蛋', '没胃口', 'mood'
  UNION ALL SELECT '番茄炒蛋', '低落',   'mood'
  UNION ALL SELECT '番茄炒蛋', '平静',   'mood'
  UNION ALL SELECT '番茄炒蛋', '早餐', 'meal'
  UNION ALL SELECT '番茄炒蛋', '午餐', 'meal'
  UNION ALL SELECT '番茄炒蛋', '晚餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 11 宫保鸡丁：川湘 / 家常菜 / 川味·重口 / 高蛋白 / 开心 / 午餐·晚餐 = 8
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '宫保鸡丁' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '宫保鸡丁', '家常菜', 'type'
  UNION ALL SELECT '宫保鸡丁', '川味',   'taste'
  UNION ALL SELECT '宫保鸡丁', '重口',   'taste'
  UNION ALL SELECT '宫保鸡丁', '高蛋白', 'health'
  UNION ALL SELECT '宫保鸡丁', '开心', 'mood'
  UNION ALL SELECT '宫保鸡丁', '午餐', 'meal'
  UNION ALL SELECT '宫保鸡丁', '晚餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 12 扬州炒饭：江浙 / 饭 / 高蛋白 / 开心 / 午餐·晚餐 = 6
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '扬州炒饭' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '扬州炒饭', '饭',     'type'
  UNION ALL SELECT '扬州炒饭', '高蛋白', 'health'
  UNION ALL SELECT '扬州炒饭', '开心',   'mood'
  UNION ALL SELECT '扬州炒饭', '午餐', 'meal'
  UNION ALL SELECT '扬州炒饭', '晚餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 13 日式咖喱饭：日韩 / 饭 / 想犒劳自己 / 午餐·晚餐 = 5
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '日式咖喱饭' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '日式咖喱饭', '饭', 'type'
  UNION ALL SELECT '日式咖喱饭', '想犒劳自己', 'mood'
  UNION ALL SELECT '日式咖喱饭', '午餐', 'meal'
  UNION ALL SELECT '日式咖喱饭', '晚餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 14 韩式拌饭：日韩 / 饭 / 重口 / 蔬菜 / 开心 / 午餐·晚餐 = 7
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '韩式拌饭' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '韩式拌饭', '饭',   'type'
  UNION ALL SELECT '韩式拌饭', '重口', 'taste'
  UNION ALL SELECT '韩式拌饭', '蔬菜', 'health'
  UNION ALL SELECT '韩式拌饭', '开心', 'mood'
  UNION ALL SELECT '韩式拌饭', '午餐', 'meal'
  UNION ALL SELECT '韩式拌饭', '晚餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 15 意式肉酱面：西式 / 面 / 想犒劳自己 / 午餐·晚餐 = 5
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '意式肉酱面' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '意式肉酱面', '面', 'type'
  UNION ALL SELECT '意式肉酱面', '想犒劳自己', 'mood'
  UNION ALL SELECT '意式肉酱面', '午餐', 'meal'
  UNION ALL SELECT '意式肉酱面', '晚餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 16 披萨：西式 / 想解压·想犒劳自己·开心 / 午餐·晚餐·下午茶·夜宵 = 8（type 留空）
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '披萨' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '披萨', '想解压',     'mood'
  UNION ALL SELECT '披萨', '想犒劳自己', 'mood'
  UNION ALL SELECT '披萨', '开心',       'mood'
  UNION ALL SELECT '披萨', '午餐',   'meal'
  UNION ALL SELECT '披萨', '晚餐',   'meal'
  UNION ALL SELECT '披萨', '下午茶', 'meal'
  UNION ALL SELECT '披萨', '夜宵',   'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 17 三明治：西式 / 轻食 / 清淡 / 蔬菜 / 平静 / 早餐·午餐·下午茶 = 8
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '三明治' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '三明治', '轻食', 'type'
  UNION ALL SELECT '三明治', '清淡', 'taste'
  UNION ALL SELECT '三明治', '蔬菜', 'health'
  UNION ALL SELECT '三明治', '平静', 'mood'
  UNION ALL SELECT '三明治', '早餐',   'meal'
  UNION ALL SELECT '三明治', '午餐',   'meal'
  UNION ALL SELECT '三明治', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 18 鸡胸肉沙拉：西式 / 轻食 / 清淡 / 高蛋白·低脂·蔬菜 / 平静·开心 / 午餐·晚餐 = 10
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '鸡胸肉沙拉' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '鸡胸肉沙拉', '轻食',   'type'
  UNION ALL SELECT '鸡胸肉沙拉', '清淡',   'taste'
  UNION ALL SELECT '鸡胸肉沙拉', '高蛋白', 'health'
  UNION ALL SELECT '鸡胸肉沙拉', '低脂',   'health'
  UNION ALL SELECT '鸡胸肉沙拉', '蔬菜',   'health'
  UNION ALL SELECT '鸡胸肉沙拉', '平静', 'mood'
  UNION ALL SELECT '鸡胸肉沙拉', '开心', 'mood'
  UNION ALL SELECT '鸡胸肉沙拉', '午餐', 'meal'
  UNION ALL SELECT '鸡胸肉沙拉', '晚餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 19 烤红薯：其他 / 小食 / 清淡 / 低脂·蔬菜 / 开心·低落 / 早餐·下午茶·夜宵 = 10
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '烤红薯' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '烤红薯', '小食', 'type'
  UNION ALL SELECT '烤红薯', '清淡', 'taste'
  UNION ALL SELECT '烤红薯', '低脂', 'health'
  UNION ALL SELECT '烤红薯', '蔬菜', 'health'
  UNION ALL SELECT '烤红薯', '开心', 'mood'
  UNION ALL SELECT '烤红薯', '低落', 'mood'
  UNION ALL SELECT '烤红薯', '早餐',   'meal'
  UNION ALL SELECT '烤红薯', '下午茶', 'meal'
  UNION ALL SELECT '烤红薯', '夜宵',   'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 20 炸串：其他 / 炸物 / 重口 / 油炸 / 想解压 / 下午茶·夜宵 = 7
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '炸串' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '炸串', '炸物', 'type'
  UNION ALL SELECT '炸串', '重口', 'taste'
  UNION ALL SELECT '炸串', '油炸', 'health'
  UNION ALL SELECT '炸串', '想解压', 'mood'
  UNION ALL SELECT '炸串', '下午茶', 'meal'
  UNION ALL SELECT '炸串', '夜宵',   'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;


-- ============================================================
-- 四、新菜的可调项（共 30 行）
--     规矩同 seed：每组第一个值为默认（is_default=1），extra_price 全 0
--     有行 = 可调，没行 = 固定（如 皮蛋瘦肉粥 / 小米粥 没有可调项）
-- ============================================================

-- 煎饼果子：cilantro 2 = 2 行
INSERT IGNORE INTO dish_options (dish_id, option_name, option_value, is_default, extra_price)
SELECT d.id, m.option_name, m.option_value, m.is_default, 0 FROM (
            SELECT 'cilantro' AS option_name, '要香菜' AS option_value, 1 AS is_default
  UNION ALL SELECT 'cilantro', '免香菜', 0
) m JOIN dishes d ON d.name = '煎饼果子';

-- 牛肉面：spicy_level 3 + cilantro 2 = 5 行
INSERT IGNORE INTO dish_options (dish_id, option_name, option_value, is_default, extra_price)
SELECT d.id, m.option_name, m.option_value, m.is_default, 0 FROM (
            SELECT 'spicy_level' AS option_name, '不辣' AS option_value, 1 AS is_default
  UNION ALL SELECT 'spicy_level', '微辣', 0
  UNION ALL SELECT 'spicy_level', '中辣', 0
  UNION ALL SELECT 'cilantro',    '要香菜', 1
  UNION ALL SELECT 'cilantro',    '免香菜', 0
) m JOIN dishes d ON d.name = '牛肉面';

-- 酸辣粉：spicy_level 3 + cilantro 2 = 5 行
INSERT IGNORE INTO dish_options (dish_id, option_name, option_value, is_default, extra_price)
SELECT d.id, m.option_name, m.option_value, m.is_default, 0 FROM (
            SELECT 'spicy_level' AS option_name, '微辣' AS option_value, 1 AS is_default
  UNION ALL SELECT 'spicy_level', '中辣', 0
  UNION ALL SELECT 'spicy_level', '重辣', 0
  UNION ALL SELECT 'cilantro',    '要香菜', 1
  UNION ALL SELECT 'cilantro',    '免香菜', 0
) m JOIN dishes d ON d.name = '酸辣粉';

-- 麻辣香锅：spicy_level 3 = 3 行
INSERT IGNORE INTO dish_options (dish_id, option_name, option_value, is_default, extra_price)
SELECT d.id, m.option_name, m.option_value, m.is_default, 0 FROM (
            SELECT 'spicy_level' AS option_name, '微辣' AS option_value, 1 AS is_default
  UNION ALL SELECT 'spicy_level', '中辣', 0
  UNION ALL SELECT 'spicy_level', '重辣', 0
) m JOIN dishes d ON d.name = '麻辣香锅';

-- 宫保鸡丁：spicy_level 3 = 3 行
INSERT IGNORE INTO dish_options (dish_id, option_name, option_value, is_default, extra_price)
SELECT d.id, m.option_name, m.option_value, m.is_default, 0 FROM (
            SELECT 'spicy_level' AS option_name, '微辣' AS option_value, 1 AS is_default
  UNION ALL SELECT 'spicy_level', '中辣', 0
  UNION ALL SELECT 'spicy_level', '重辣', 0
) m JOIN dishes d ON d.name = '宫保鸡丁';

-- 日式咖喱饭：spicy_level 3 = 3 行
INSERT IGNORE INTO dish_options (dish_id, option_name, option_value, is_default, extra_price)
SELECT d.id, m.option_name, m.option_value, m.is_default, 0 FROM (
            SELECT 'spicy_level' AS option_name, '不辣' AS option_value, 1 AS is_default
  UNION ALL SELECT 'spicy_level', '微辣', 0
  UNION ALL SELECT 'spicy_level', '中辣', 0
) m JOIN dishes d ON d.name = '日式咖喱饭';

-- 韩式拌饭：spicy_level 3 = 3 行
INSERT IGNORE INTO dish_options (dish_id, option_name, option_value, is_default, extra_price)
SELECT d.id, m.option_name, m.option_value, m.is_default, 0 FROM (
            SELECT 'spicy_level' AS option_name, '不辣' AS option_value, 1 AS is_default
  UNION ALL SELECT 'spicy_level', '微辣', 0
  UNION ALL SELECT 'spicy_level', '中辣', 0
) m JOIN dishes d ON d.name = '韩式拌饭';

-- 鸡胸肉沙拉：sauce 3 = 3 行（没有 spicy_level = 这道菜不能调辣度）
INSERT IGNORE INTO dish_options (dish_id, option_name, option_value, is_default, extra_price)
SELECT d.id, m.option_name, m.option_value, m.is_default, 0 FROM (
            SELECT 'sauce' AS option_name, '油醋汁' AS option_value, 1 AS is_default
  UNION ALL SELECT 'sauce', '千岛酱', 0
  UNION ALL SELECT 'sauce', '不加酱', 0
) m JOIN dishes d ON d.name = '鸡胸肉沙拉';

-- 炸串：spicy_level 3 = 3 行
INSERT IGNORE INTO dish_options (dish_id, option_name, option_value, is_default, extra_price)
SELECT d.id, m.option_name, m.option_value, m.is_default, 0 FROM (
            SELECT 'spicy_level' AS option_name, '微辣' AS option_value, 1 AS is_default
  UNION ALL SELECT 'spicy_level', '中辣', 0
  UNION ALL SELECT 'spicy_level', '重辣', 0
) m JOIN dishes d ON d.name = '炸串';


-- ============================================================
-- 五、执行后核对（手动跑，别心算）
--   SELECT COUNT(*) FROM tags;         -- 期望 57
--   SELECT COUNT(*) FROM dishes;       -- 期望 32
--   SELECT COUNT(*) FROM dish_tags;    -- 期望 229
--   SELECT COUNT(*) FROM dish_options; -- 期望 63
--   SELECT category, COUNT(*) FROM tags GROUP BY category;
--   -- 期望 cuisine 8 / taste 4 / health 7 / mood 7 / ingredient 17 / meal 5 / type 9 = 57
--   SELECT serving, COUNT(*) FROM dishes GROUP BY serving;  -- share 期望 5 道
-- ============================================================
