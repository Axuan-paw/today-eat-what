-- ============================================================
-- 扩菜 32 → 200 道 + 标签体系补齐（由 db/gen_expand_200.py 生成，勿手改）
-- 日期：2026-12-30
--
-- 【性质】幂等补丁，可重复执行（UNIQUE + INSERT IGNORE，按名称 JOIN 不写死 id）：
--   tags      UNIQUE(name, category)
--   dishes    UNIQUE(name)
--   dish_tags 主键 (dish_id, tag_id)
--   dish_options UNIQUE(dish_id, option_name, option_value)
--
-- 【内容】1) 新词表 12 个：type 6（烧烤/火锅/甜品/饮品/饼/凉菜）
--              cuisine 3（东北/云贵/东南亚）、taste 3（酸甜/鲜/甜）
--         2) 新菜 168 道（每道 1 cuisine + 1 type + 1~3 taste + 0~2 health
--            + 1~2 mood + 1~3 meal + 0~4 ingredient 忌口词）
--         3) 老菜 32 道的 ingredient 忌口词 / 少量 type·mood 补齐（只增不减）
--         4) 可调项 dish_options：仅辣度/香菜/汤底/酱/糖度/面量等有意义的菜
-- ============================================================

USE today_eat_what;

-- ============================================================
-- 一、新标签词表（12 个）
-- ============================================================
INSERT IGNORE INTO tags (name, category) VALUES
('烧烤', 'type'),
('火锅', 'type'),
('甜品', 'type'),
('饮品', 'type'),
('饼', 'type'),
('凉菜', 'type'),
('东北', 'cuisine'),
('云贵', 'cuisine'),
('东南亚', 'cuisine'),
('酸甜', 'taste'),
('鲜', 'taste'),
('甜', 'taste');


-- ============================================================
-- 二、168 道新菜（基础字段；价格/热量为估算参考值）
-- ============================================================
INSERT IGNORE INTO dishes (name, price, calories, spicy, heaviness, serving) VALUES
('麻婆豆腐', 16.00, 480, 3, 'medium', 'single'),
('回锅肉', 28.00, 720, 3, 'heavy', 'single'),
('水煮鱼', 45.00, 800, 4, 'heavy', 'share'),
('水煮肉片', 38.00, 760, 4, 'heavy', 'share'),
('毛血旺', 42.00, 820, 4, 'heavy', 'share'),
('辣子鸡', 36.00, 700, 4, 'heavy', 'single'),
('夫妻肺片', 32.00, 520, 4, 'medium', 'share'),
('口水鸡', 28.00, 480, 3, 'medium', 'single'),
('酸菜鱼', 45.00, 650, 3, 'medium', 'share'),
('鱼香肉丝', 24.00, 520, 2, 'medium', 'single'),
('干煸四季豆', 18.00, 380, 2, 'medium', 'single'),
('剁椒鱼头', 58.00, 620, 4, 'medium', 'share'),
('农家小炒肉', 26.00, 620, 3, 'heavy', 'single'),
('小炒黄牛肉', 38.00, 580, 3, 'medium', 'single'),
('湘西外婆菜', 22.00, 420, 3, 'medium', 'single'),
('酸豆角肉末', 20.00, 450, 2, 'medium', 'single'),
('重庆小面', 14.00, 480, 3, 'medium', 'single'),
('担担面', 16.00, 520, 3, 'medium', 'single'),
('红油抄手', 15.00, 420, 3, 'medium', 'single'),
('冒菜', 22.00, 560, 3, 'heavy', 'single'),
('串串香', 45.00, 700, 4, 'heavy', 'share'),
('钵钵鸡', 28.00, 420, 3, 'medium', 'share'),
('麻辣小龙虾', 68.00, 520, 4, 'heavy', 'share'),
('香辣虾', 58.00, 560, 3, 'medium', 'share'),
('辣椒炒蛋', 14.00, 380, 3, 'medium', 'single'),
('蒜泥白肉', 26.00, 560, 2, 'medium', 'single'),
('泡椒凤爪', 15.00, 280, 3, 'light', 'single'),
('川渝麻辣火锅', 88.00, 1000, 5, 'heavy', 'share'),
('白切鸡', 42.00, 480, 0, 'light', 'share'),
('蜜汁叉烧', 38.00, 560, 0, 'medium', 'share'),
('烧鹅', 48.00, 700, 0, 'heavy', 'share'),
('豉汁蒸排骨', 32.00, 480, 0, 'medium', 'single'),
('白灼虾', 48.00, 220, 0, 'light', 'share'),
('蒜蓉粉丝蒸扇贝', 42.00, 320, 0, 'light', 'share'),
('干炒牛河', 28.00, 720, 0, 'heavy', 'single'),
('云吞面', 18.00, 420, 0, 'light', 'single'),
('肠粉', 12.00, 320, 0, 'light', 'single'),
('虾饺', 22.00, 300, 0, 'light', 'single'),
('叉烧包', 10.00, 380, 0, 'medium', 'single'),
('艇仔粥', 16.00, 300, 0, 'light', 'single'),
('及第粥', 18.00, 340, 0, 'light', 'single'),
('煲仔饭', 26.00, 720, 0, 'heavy', 'single'),
('烧鸭饭', 26.00, 680, 0, 'medium', 'single'),
('白灼菜心', 14.00, 120, 0, 'light', 'single'),
('蚝油生菜', 14.00, 130, 0, 'light', 'single'),
('咕噜肉', 28.00, 620, 0, 'medium', 'single'),
('蛋挞', 8.00, 280, 0, 'medium', 'single'),
('潮汕牛肉火锅', 88.00, 560, 0, 'light', 'share'),
('东坡肉', 48.00, 820, 0, 'heavy', 'share'),
('西湖醋鱼', 45.00, 380, 0, 'light', 'share'),
('龙井虾仁', 58.00, 260, 0, 'light', 'share'),
('糖醋排骨', 38.00, 620, 0, 'medium', 'single'),
('红烧肉', 36.00, 780, 0, 'heavy', 'single'),
('清炖狮子头', 32.00, 560, 0, 'medium', 'single'),
('生煎包', 12.00, 420, 0, 'medium', 'single'),
('片儿川', 20.00, 480, 0, 'medium', 'single'),
('雪菜黄鱼面', 32.00, 460, 0, 'medium', 'single'),
('葱油拌面', 12.00, 460, 0, 'medium', 'single'),
('蟹粉小笼', 28.00, 380, 0, 'medium', 'single'),
('阳春面', 10.00, 360, 0, 'light', 'single'),
('大煮干丝', 26.00, 320, 0, 'light', 'single'),
('盐水鸭', 32.00, 380, 0, 'light', 'share'),
('松鼠桂鱼', 68.00, 560, 0, 'medium', 'share'),
('酒酿圆子', 12.00, 280, 0, 'light', 'single'),
('炸酱面', 18.00, 560, 0, 'medium', 'single'),
('打卤面', 16.00, 520, 0, 'medium', 'single'),
('刀削面', 18.00, 540, 1, 'medium', 'single'),
('油泼面', 15.00, 560, 2, 'medium', 'single'),
('臊子面', 16.00, 480, 1, 'medium', 'single'),
('羊杂汤', 22.00, 420, 0, 'medium', 'single'),
('胡辣汤', 10.00, 320, 2, 'medium', 'single'),
('馄饨', 14.00, 380, 0, 'light', 'single'),
('烧麦', 16.00, 400, 0, 'medium', 'single'),
('锅贴', 15.00, 460, 0, 'medium', 'single'),
('韭菜盒子', 10.00, 420, 0, 'medium', 'single'),
('馅饼', 12.00, 440, 0, 'medium', 'single'),
('麻酱凉面', 14.00, 500, 0, 'medium', 'single'),
('疙瘩汤', 12.00, 320, 0, 'light', 'single'),
('馒头', 3.00, 220, 0, 'light', 'single'),
('鸡蛋灌饼', 9.00, 460, 0, 'medium', 'single'),
('东北乱炖', 28.00, 520, 0, 'medium', 'share'),
('锅包肉', 36.00, 640, 0, 'medium', 'single'),
('地三鲜', 20.00, 480, 0, 'medium', 'single'),
('猪肉炖粉条', 32.00, 680, 0, 'heavy', 'share'),
('小鸡炖蘑菇', 42.00, 580, 0, 'medium', 'share'),
('东北大拉皮', 16.00, 380, 0, 'light', 'single'),
('烤冷面', 10.00, 420, 0, 'medium', 'single'),
('酸菜白肉', 34.00, 620, 0, 'heavy', 'share'),
('羊肉泡馍', 28.00, 620, 0, 'heavy', 'single'),
('凉皮', 10.00, 380, 2, 'light', 'single'),
('肉夹馍', 12.00, 480, 0, 'medium', 'single'),
('羊肉串', 6.00, 260, 2, 'medium', 'single'),
('手抓羊肉', 58.00, 620, 0, 'heavy', 'share'),
('新疆大盘鸡', 58.00, 760, 3, 'heavy', 'share'),
('馕', 5.00, 320, 0, 'medium', 'single'),
('烤包子', 8.00, 420, 0, 'medium', 'single'),
('羊肉汤', 26.00, 460, 0, 'medium', 'single'),
('甜醅子', 8.00, 220, 0, 'light', 'single'),
('手抓饭', 32.00, 680, 0, 'heavy', 'single'),
('过油肉拌面', 26.00, 580, 1, 'medium', 'single'),
('羊蝎子火锅', 78.00, 720, 0, 'medium', 'share'),
('过桥米线', 32.00, 560, 0, 'medium', 'single'),
('酸汤鱼', 48.00, 520, 3, 'medium', 'share'),
('云南小锅米线', 18.00, 520, 3, 'medium', 'single'),
('汽锅鸡', 58.00, 360, 0, 'light', 'share'),
('折耳根凉拌', 12.00, 180, 2, 'light', 'single'),
('丝娃娃', 18.00, 280, 1, 'light', 'single'),
('洋芋粑', 8.00, 320, 2, 'medium', 'single'),
('日式豚骨拉面', 32.00, 620, 0, 'heavy', 'single'),
('天妇罗', 38.00, 480, 0, 'medium', 'share'),
('刺身拼盘', 68.00, 220, 0, 'light', 'share'),
('日式饭团', 10.00, 280, 0, 'light', 'single'),
('寿喜锅', 58.00, 620, 0, 'heavy', 'share'),
('关东煮', 16.00, 320, 0, 'light', 'single'),
('章鱼小丸子', 15.00, 360, 0, 'medium', 'single'),
('韩式炸鸡', 32.00, 760, 2, 'heavy', 'share'),
('部队锅', 48.00, 720, 3, 'heavy', 'share'),
('泡菜汤', 22.00, 380, 3, 'medium', 'single'),
('紫菜包饭', 12.00, 360, 0, 'light', 'single'),
('韩式冷面', 22.00, 460, 0, 'light', 'single'),
('炒年糕', 15.00, 380, 2, 'medium', 'single'),
('鳗鱼饭', 48.00, 620, 0, 'medium', 'single'),
('亲子丼', 26.00, 560, 0, 'medium', 'single'),
('味噌汤', 8.00, 90, 0, 'light', 'single'),
('菲力牛排', 78.00, 560, 0, 'medium', 'single'),
('薯条', 12.00, 320, 0, 'medium', 'single'),
('热狗', 12.00, 420, 0, 'medium', 'single'),
('烤鸡', 48.00, 620, 0, 'medium', 'share'),
('奶油蘑菇汤', 18.00, 240, 0, 'light', 'single'),
('凯撒沙拉', 26.00, 280, 0, 'light', 'single'),
('法式吐司', 18.00, 420, 0, 'medium', 'single'),
('可颂', 10.00, 340, 0, 'medium', 'single'),
('贝果', 12.00, 300, 0, 'medium', 'single'),
('千层面', 38.00, 720, 0, 'heavy', 'single'),
('焗饭', 32.00, 680, 0, 'heavy', 'single'),
('西班牙海鲜饭', 58.00, 620, 0, 'medium', 'share'),
('美式煎蛋卷', 16.00, 280, 0, 'light', 'single'),
('鸡肉卷', 18.00, 480, 1, 'medium', 'single'),
('金枪鱼三明治', 22.00, 380, 0, 'light', 'single'),
('牛油果吐司', 26.00, 320, 0, 'light', 'single'),
('炸鱼薯条', 38.00, 680, 0, 'heavy', 'single'),
('提拉米苏', 26.00, 380, 0, 'medium', 'single'),
('泰式冬阴功汤', 38.00, 320, 3, 'medium', 'share'),
('泰式菠萝炒饭', 32.00, 580, 1, 'medium', 'single'),
('泰式炒河粉', 28.00, 520, 1, 'medium', 'single'),
('越南牛肉河粉', 32.00, 480, 0, 'light', 'single'),
('越南春卷', 18.00, 220, 0, 'light', 'single'),
('海南鸡饭', 28.00, 560, 0, 'medium', 'single'),
('马来咖喱鸡', 34.00, 620, 2, 'medium', 'single'),
('肉骨茶', 32.00, 480, 0, 'medium', 'single'),
('卤肉饭', 22.00, 620, 0, 'medium', 'single'),
('盐酥鸡', 28.00, 520, 1, 'medium', 'share'),
('蚵仔煎', 22.00, 380, 0, 'medium', 'single'),
('珍珠奶茶', 14.00, 320, 0, 'medium', 'single'),
('水果茶', 16.00, 180, 0, 'light', 'single'),
('卤味拼盘', 25.00, 380, 2, 'medium', 'share'),
('臭豆腐', 12.00, 360, 2, 'medium', 'single'),
('铁板鱿鱼', 18.00, 300, 2, 'medium', 'single'),
('烤面筋', 8.00, 220, 2, 'medium', 'single'),
('糖葫芦', 8.00, 180, 0, 'light', 'single'),
('冰粉', 10.00, 160, 0, 'light', 'single'),
('八宝粥', 10.00, 280, 0, 'light', 'single'),
('汤圆', 12.00, 320, 0, 'medium', 'single'),
('蛋炒饭', 16.00, 520, 0, 'medium', 'single'),
('泡面', 5.00, 450, 1, 'medium', 'single'),
('凉拌黄瓜', 10.00, 80, 0, 'light', 'single'),
('紫菜蛋花汤', 8.00, 60, 0, 'light', 'single'),
('番茄蛋汤', 8.00, 90, 0, 'light', 'single');


-- ============================================================
-- 三、新菜的 dish_tags（逐道：cuisine/type/taste/health/mood/meal/ingredient）
--     写法同 seed.sql：临时小表 + JOIN 名称，不写死 id
-- ============================================================
-- 1 麻婆豆腐：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '麻婆豆腐' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '麻婆豆腐', '家常菜', 'type'
  UNION ALL SELECT '麻婆豆腐', '川味', 'taste'
  UNION ALL SELECT '麻婆豆腐', '重口', 'taste'
  UNION ALL SELECT '麻婆豆腐', '辣', 'taste'
  UNION ALL SELECT '麻婆豆腐', '开心', 'mood'
  UNION ALL SELECT '麻婆豆腐', '想解压', 'mood'
  UNION ALL SELECT '麻婆豆腐', '午餐', 'meal'
  UNION ALL SELECT '麻婆豆腐', '晚餐', 'meal'
  UNION ALL SELECT '麻婆豆腐', '猪肉', 'ingredient'
  UNION ALL SELECT '麻婆豆腐', '葱', 'ingredient'
  UNION ALL SELECT '麻婆豆腐', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 2 回锅肉：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '回锅肉' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '回锅肉', '家常菜', 'type'
  UNION ALL SELECT '回锅肉', '川味', 'taste'
  UNION ALL SELECT '回锅肉', '重口', 'taste'
  UNION ALL SELECT '回锅肉', '开心', 'mood'
  UNION ALL SELECT '回锅肉', '想犒劳自己', 'mood'
  UNION ALL SELECT '回锅肉', '午餐', 'meal'
  UNION ALL SELECT '回锅肉', '晚餐', 'meal'
  UNION ALL SELECT '回锅肉', '猪肉', 'ingredient'
  UNION ALL SELECT '回锅肉', '蒜', 'ingredient'
  UNION ALL SELECT '回锅肉', '青椒', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 3 水煮鱼：13 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '水煮鱼' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '水煮鱼', '家常菜', 'type'
  UNION ALL SELECT '水煮鱼', '川味', 'taste'
  UNION ALL SELECT '水煮鱼', '重口', 'taste'
  UNION ALL SELECT '水煮鱼', '辣', 'taste'
  UNION ALL SELECT '水煮鱼', '高蛋白', 'health'
  UNION ALL SELECT '水煮鱼', '想解压', 'mood'
  UNION ALL SELECT '水煮鱼', '想犒劳自己', 'mood'
  UNION ALL SELECT '水煮鱼', '午餐', 'meal'
  UNION ALL SELECT '水煮鱼', '晚餐', 'meal'
  UNION ALL SELECT '水煮鱼', '海鲜', 'ingredient'
  UNION ALL SELECT '水煮鱼', '蒜', 'ingredient'
  UNION ALL SELECT '水煮鱼', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 4 水煮肉片：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '水煮肉片' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '水煮肉片', '家常菜', 'type'
  UNION ALL SELECT '水煮肉片', '川味', 'taste'
  UNION ALL SELECT '水煮肉片', '重口', 'taste'
  UNION ALL SELECT '水煮肉片', '辣', 'taste'
  UNION ALL SELECT '水煮肉片', '高蛋白', 'health'
  UNION ALL SELECT '水煮肉片', '想解压', 'mood'
  UNION ALL SELECT '水煮肉片', '午餐', 'meal'
  UNION ALL SELECT '水煮肉片', '晚餐', 'meal'
  UNION ALL SELECT '水煮肉片', '猪肉', 'ingredient'
  UNION ALL SELECT '水煮肉片', '蒜', 'ingredient'
  UNION ALL SELECT '水煮肉片', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 5 毛血旺：13 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '毛血旺' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '毛血旺', '家常菜', 'type'
  UNION ALL SELECT '毛血旺', '川味', 'taste'
  UNION ALL SELECT '毛血旺', '重口', 'taste'
  UNION ALL SELECT '毛血旺', '辣', 'taste'
  UNION ALL SELECT '毛血旺', '高蛋白', 'health'
  UNION ALL SELECT '毛血旺', '想解压', 'mood'
  UNION ALL SELECT '毛血旺', '低落', 'mood'
  UNION ALL SELECT '毛血旺', '午餐', 'meal'
  UNION ALL SELECT '毛血旺', '晚餐', 'meal'
  UNION ALL SELECT '毛血旺', '内脏', 'ingredient'
  UNION ALL SELECT '毛血旺', '猪肉', 'ingredient'
  UNION ALL SELECT '毛血旺', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 6 辣子鸡：13 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '辣子鸡' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '辣子鸡', '家常菜', 'type'
  UNION ALL SELECT '辣子鸡', '川味', 'taste'
  UNION ALL SELECT '辣子鸡', '重口', 'taste'
  UNION ALL SELECT '辣子鸡', '辣', 'taste'
  UNION ALL SELECT '辣子鸡', '高蛋白', 'health'
  UNION ALL SELECT '辣子鸡', '油炸', 'health'
  UNION ALL SELECT '辣子鸡', '想解压', 'mood'
  UNION ALL SELECT '辣子鸡', '午餐', 'meal'
  UNION ALL SELECT '辣子鸡', '晚餐', 'meal'
  UNION ALL SELECT '辣子鸡', '夜宵', 'meal'
  UNION ALL SELECT '辣子鸡', '葱', 'ingredient'
  UNION ALL SELECT '辣子鸡', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 7 夫妻肺片：14 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '夫妻肺片' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '夫妻肺片', '凉菜', 'type'
  UNION ALL SELECT '夫妻肺片', '川味', 'taste'
  UNION ALL SELECT '夫妻肺片', '重口', 'taste'
  UNION ALL SELECT '夫妻肺片', '辣', 'taste'
  UNION ALL SELECT '夫妻肺片', '高蛋白', 'health'
  UNION ALL SELECT '夫妻肺片', '想解压', 'mood'
  UNION ALL SELECT '夫妻肺片', '午餐', 'meal'
  UNION ALL SELECT '夫妻肺片', '晚餐', 'meal'
  UNION ALL SELECT '夫妻肺片', '夜宵', 'meal'
  UNION ALL SELECT '夫妻肺片', '牛羊肉', 'ingredient'
  UNION ALL SELECT '夫妻肺片', '内脏', 'ingredient'
  UNION ALL SELECT '夫妻肺片', '花生', 'ingredient'
  UNION ALL SELECT '夫妻肺片', '香菜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 8 口水鸡：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '口水鸡' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '口水鸡', '凉菜', 'type'
  UNION ALL SELECT '口水鸡', '川味', 'taste'
  UNION ALL SELECT '口水鸡', '重口', 'taste'
  UNION ALL SELECT '口水鸡', '辣', 'taste'
  UNION ALL SELECT '口水鸡', '高蛋白', 'health'
  UNION ALL SELECT '口水鸡', '开心', 'mood'
  UNION ALL SELECT '口水鸡', '午餐', 'meal'
  UNION ALL SELECT '口水鸡', '晚餐', 'meal'
  UNION ALL SELECT '口水鸡', '花生', 'ingredient'
  UNION ALL SELECT '口水鸡', '葱', 'ingredient'
  UNION ALL SELECT '口水鸡', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 9 酸菜鱼：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '酸菜鱼' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '酸菜鱼', '家常菜', 'type'
  UNION ALL SELECT '酸菜鱼', '川味', 'taste'
  UNION ALL SELECT '酸菜鱼', '重口', 'taste'
  UNION ALL SELECT '酸菜鱼', '高蛋白', 'health'
  UNION ALL SELECT '酸菜鱼', '想犒劳自己', 'mood'
  UNION ALL SELECT '酸菜鱼', '午餐', 'meal'
  UNION ALL SELECT '酸菜鱼', '晚餐', 'meal'
  UNION ALL SELECT '酸菜鱼', '海鲜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 10 鱼香肉丝：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '鱼香肉丝' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '鱼香肉丝', '家常菜', 'type'
  UNION ALL SELECT '鱼香肉丝', '川味', 'taste'
  UNION ALL SELECT '鱼香肉丝', '重口', 'taste'
  UNION ALL SELECT '鱼香肉丝', '酸甜', 'taste'
  UNION ALL SELECT '鱼香肉丝', '开心', 'mood'
  UNION ALL SELECT '鱼香肉丝', '午餐', 'meal'
  UNION ALL SELECT '鱼香肉丝', '晚餐', 'meal'
  UNION ALL SELECT '鱼香肉丝', '猪肉', 'ingredient'
  UNION ALL SELECT '鱼香肉丝', '蒜', 'ingredient'
  UNION ALL SELECT '鱼香肉丝', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 11 干煸四季豆：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '干煸四季豆' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '干煸四季豆', '家常菜', 'type'
  UNION ALL SELECT '干煸四季豆', '川味', 'taste'
  UNION ALL SELECT '干煸四季豆', '辣', 'taste'
  UNION ALL SELECT '干煸四季豆', '蔬菜', 'health'
  UNION ALL SELECT '干煸四季豆', '平静', 'mood'
  UNION ALL SELECT '干煸四季豆', '午餐', 'meal'
  UNION ALL SELECT '干煸四季豆', '晚餐', 'meal'
  UNION ALL SELECT '干煸四季豆', '猪肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 12 剁椒鱼头：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '剁椒鱼头' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '剁椒鱼头', '家常菜', 'type'
  UNION ALL SELECT '剁椒鱼头', '川味', 'taste'
  UNION ALL SELECT '剁椒鱼头', '辣', 'taste'
  UNION ALL SELECT '剁椒鱼头', '重口', 'taste'
  UNION ALL SELECT '剁椒鱼头', '高蛋白', 'health'
  UNION ALL SELECT '剁椒鱼头', '想犒劳自己', 'mood'
  UNION ALL SELECT '剁椒鱼头', '午餐', 'meal'
  UNION ALL SELECT '剁椒鱼头', '晚餐', 'meal'
  UNION ALL SELECT '剁椒鱼头', '海鲜', 'ingredient'
  UNION ALL SELECT '剁椒鱼头', '葱', 'ingredient'
  UNION ALL SELECT '剁椒鱼头', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 13 农家小炒肉：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '农家小炒肉' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '农家小炒肉', '家常菜', 'type'
  UNION ALL SELECT '农家小炒肉', '川味', 'taste'
  UNION ALL SELECT '农家小炒肉', '重口', 'taste'
  UNION ALL SELECT '农家小炒肉', '辣', 'taste'
  UNION ALL SELECT '农家小炒肉', '高蛋白', 'health'
  UNION ALL SELECT '农家小炒肉', '开心', 'mood'
  UNION ALL SELECT '农家小炒肉', '午餐', 'meal'
  UNION ALL SELECT '农家小炒肉', '晚餐', 'meal'
  UNION ALL SELECT '农家小炒肉', '猪肉', 'ingredient'
  UNION ALL SELECT '农家小炒肉', '青椒', 'ingredient'
  UNION ALL SELECT '农家小炒肉', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 14 小炒黄牛肉：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '小炒黄牛肉' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '小炒黄牛肉', '家常菜', 'type'
  UNION ALL SELECT '小炒黄牛肉', '川味', 'taste'
  UNION ALL SELECT '小炒黄牛肉', '重口', 'taste'
  UNION ALL SELECT '小炒黄牛肉', '辣', 'taste'
  UNION ALL SELECT '小炒黄牛肉', '高蛋白', 'health'
  UNION ALL SELECT '小炒黄牛肉', '想犒劳自己', 'mood'
  UNION ALL SELECT '小炒黄牛肉', '午餐', 'meal'
  UNION ALL SELECT '小炒黄牛肉', '晚餐', 'meal'
  UNION ALL SELECT '小炒黄牛肉', '牛羊肉', 'ingredient'
  UNION ALL SELECT '小炒黄牛肉', '香菜', 'ingredient'
  UNION ALL SELECT '小炒黄牛肉', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 15 湘西外婆菜：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '湘西外婆菜' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '湘西外婆菜', '家常菜', 'type'
  UNION ALL SELECT '湘西外婆菜', '川味', 'taste'
  UNION ALL SELECT '湘西外婆菜', '重口', 'taste'
  UNION ALL SELECT '湘西外婆菜', '辣', 'taste'
  UNION ALL SELECT '湘西外婆菜', '蔬菜', 'health'
  UNION ALL SELECT '湘西外婆菜', '没胃口', 'mood'
  UNION ALL SELECT '湘西外婆菜', '午餐', 'meal'
  UNION ALL SELECT '湘西外婆菜', '晚餐', 'meal'
  UNION ALL SELECT '湘西外婆菜', '萝卜', 'ingredient'
  UNION ALL SELECT '湘西外婆菜', '青椒', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 16 酸豆角肉末：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '酸豆角肉末' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '酸豆角肉末', '家常菜', 'type'
  UNION ALL SELECT '酸豆角肉末', '川味', 'taste'
  UNION ALL SELECT '酸豆角肉末', '重口', 'taste'
  UNION ALL SELECT '酸豆角肉末', '辣', 'taste'
  UNION ALL SELECT '酸豆角肉末', '没胃口', 'mood'
  UNION ALL SELECT '酸豆角肉末', '午餐', 'meal'
  UNION ALL SELECT '酸豆角肉末', '晚餐', 'meal'
  UNION ALL SELECT '酸豆角肉末', '猪肉', 'ingredient'
  UNION ALL SELECT '酸豆角肉末', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 17 重庆小面：13 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '重庆小面' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '重庆小面', '面', 'type'
  UNION ALL SELECT '重庆小面', '川味', 'taste'
  UNION ALL SELECT '重庆小面', '重口', 'taste'
  UNION ALL SELECT '重庆小面', '辣', 'taste'
  UNION ALL SELECT '重庆小面', '想解压', 'mood'
  UNION ALL SELECT '重庆小面', '开心', 'mood'
  UNION ALL SELECT '重庆小面', '早餐', 'meal'
  UNION ALL SELECT '重庆小面', '午餐', 'meal'
  UNION ALL SELECT '重庆小面', '花生', 'ingredient'
  UNION ALL SELECT '重庆小面', '葱', 'ingredient'
  UNION ALL SELECT '重庆小面', '蒜', 'ingredient'
  UNION ALL SELECT '重庆小面', '香菜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 18 担担面：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '担担面' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '担担面', '面', 'type'
  UNION ALL SELECT '担担面', '川味', 'taste'
  UNION ALL SELECT '担担面', '重口', 'taste'
  UNION ALL SELECT '担担面', '辣', 'taste'
  UNION ALL SELECT '担担面', '想解压', 'mood'
  UNION ALL SELECT '担担面', '午餐', 'meal'
  UNION ALL SELECT '担担面', '晚餐', 'meal'
  UNION ALL SELECT '担担面', '花生', 'ingredient'
  UNION ALL SELECT '担担面', '猪肉', 'ingredient'
  UNION ALL SELECT '担担面', '葱', 'ingredient'
  UNION ALL SELECT '担担面', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 19 红油抄手：13 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '红油抄手' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '红油抄手', '小食', 'type'
  UNION ALL SELECT '红油抄手', '川味', 'taste'
  UNION ALL SELECT '红油抄手', '重口', 'taste'
  UNION ALL SELECT '红油抄手', '辣', 'taste'
  UNION ALL SELECT '红油抄手', '开心', 'mood'
  UNION ALL SELECT '红油抄手', '想解压', 'mood'
  UNION ALL SELECT '红油抄手', '早餐', 'meal'
  UNION ALL SELECT '红油抄手', '午餐', 'meal'
  UNION ALL SELECT '红油抄手', '夜宵', 'meal'
  UNION ALL SELECT '红油抄手', '猪肉', 'ingredient'
  UNION ALL SELECT '红油抄手', '葱', 'ingredient'
  UNION ALL SELECT '红油抄手', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 20 冒菜：13 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '冒菜' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '冒菜', '火锅', 'type'
  UNION ALL SELECT '冒菜', '川味', 'taste'
  UNION ALL SELECT '冒菜', '重口', 'taste'
  UNION ALL SELECT '冒菜', '辣', 'taste'
  UNION ALL SELECT '冒菜', '蔬菜', 'health'
  UNION ALL SELECT '冒菜', '想解压', 'mood'
  UNION ALL SELECT '冒菜', '午餐', 'meal'
  UNION ALL SELECT '冒菜', '晚餐', 'meal'
  UNION ALL SELECT '冒菜', '夜宵', 'meal'
  UNION ALL SELECT '冒菜', '花生', 'ingredient'
  UNION ALL SELECT '冒菜', '蒜', 'ingredient'
  UNION ALL SELECT '冒菜', '香菜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 21 串串香：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '串串香' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '串串香', '火锅', 'type'
  UNION ALL SELECT '串串香', '川味', 'taste'
  UNION ALL SELECT '串串香', '重口', 'taste'
  UNION ALL SELECT '串串香', '辣', 'taste'
  UNION ALL SELECT '串串香', '想解压', 'mood'
  UNION ALL SELECT '串串香', '开心', 'mood'
  UNION ALL SELECT '串串香', '晚餐', 'meal'
  UNION ALL SELECT '串串香', '夜宵', 'meal'
  UNION ALL SELECT '串串香', '牛羊肉', 'ingredient'
  UNION ALL SELECT '串串香', '猪肉', 'ingredient'
  UNION ALL SELECT '串串香', '香菜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 22 钵钵鸡：13 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '钵钵鸡' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '钵钵鸡', '凉菜', 'type'
  UNION ALL SELECT '钵钵鸡', '川味', 'taste'
  UNION ALL SELECT '钵钵鸡', '重口', 'taste'
  UNION ALL SELECT '钵钵鸡', '辣', 'taste'
  UNION ALL SELECT '钵钵鸡', '高蛋白', 'health'
  UNION ALL SELECT '钵钵鸡', '开心', 'mood'
  UNION ALL SELECT '钵钵鸡', '午餐', 'meal'
  UNION ALL SELECT '钵钵鸡', '晚餐', 'meal'
  UNION ALL SELECT '钵钵鸡', '夜宵', 'meal'
  UNION ALL SELECT '钵钵鸡', '花生', 'ingredient'
  UNION ALL SELECT '钵钵鸡', '葱', 'ingredient'
  UNION ALL SELECT '钵钵鸡', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 23 麻辣小龙虾：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '麻辣小龙虾' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '麻辣小龙虾', '家常菜', 'type'
  UNION ALL SELECT '麻辣小龙虾', '川味', 'taste'
  UNION ALL SELECT '麻辣小龙虾', '重口', 'taste'
  UNION ALL SELECT '麻辣小龙虾', '辣', 'taste'
  UNION ALL SELECT '麻辣小龙虾', '高蛋白', 'health'
  UNION ALL SELECT '麻辣小龙虾', '想解压', 'mood'
  UNION ALL SELECT '麻辣小龙虾', '开心', 'mood'
  UNION ALL SELECT '麻辣小龙虾', '晚餐', 'meal'
  UNION ALL SELECT '麻辣小龙虾', '夜宵', 'meal'
  UNION ALL SELECT '麻辣小龙虾', '海鲜', 'ingredient'
  UNION ALL SELECT '麻辣小龙虾', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 24 香辣虾：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '香辣虾' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '香辣虾', '家常菜', 'type'
  UNION ALL SELECT '香辣虾', '川味', 'taste'
  UNION ALL SELECT '香辣虾', '辣', 'taste'
  UNION ALL SELECT '香辣虾', '高蛋白', 'health'
  UNION ALL SELECT '香辣虾', '想解压', 'mood'
  UNION ALL SELECT '香辣虾', '午餐', 'meal'
  UNION ALL SELECT '香辣虾', '晚餐', 'meal'
  UNION ALL SELECT '香辣虾', '海鲜', 'ingredient'
  UNION ALL SELECT '香辣虾', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 25 辣椒炒蛋：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '辣椒炒蛋' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '辣椒炒蛋', '家常菜', 'type'
  UNION ALL SELECT '辣椒炒蛋', '川味', 'taste'
  UNION ALL SELECT '辣椒炒蛋', '辣', 'taste'
  UNION ALL SELECT '辣椒炒蛋', '没胃口', 'mood'
  UNION ALL SELECT '辣椒炒蛋', '早餐', 'meal'
  UNION ALL SELECT '辣椒炒蛋', '午餐', 'meal'
  UNION ALL SELECT '辣椒炒蛋', '晚餐', 'meal'
  UNION ALL SELECT '辣椒炒蛋', '鸡蛋', 'ingredient'
  UNION ALL SELECT '辣椒炒蛋', '青椒', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 26 蒜泥白肉：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '蒜泥白肉' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '蒜泥白肉', '凉菜', 'type'
  UNION ALL SELECT '蒜泥白肉', '川味', 'taste'
  UNION ALL SELECT '蒜泥白肉', '重口', 'taste'
  UNION ALL SELECT '蒜泥白肉', '辣', 'taste'
  UNION ALL SELECT '蒜泥白肉', '开心', 'mood'
  UNION ALL SELECT '蒜泥白肉', '午餐', 'meal'
  UNION ALL SELECT '蒜泥白肉', '晚餐', 'meal'
  UNION ALL SELECT '蒜泥白肉', '猪肉', 'ingredient'
  UNION ALL SELECT '蒜泥白肉', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 27 泡椒凤爪：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '泡椒凤爪' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '泡椒凤爪', '小食', 'type'
  UNION ALL SELECT '泡椒凤爪', '川味', 'taste'
  UNION ALL SELECT '泡椒凤爪', '辣', 'taste'
  UNION ALL SELECT '泡椒凤爪', '开心', 'mood'
  UNION ALL SELECT '泡椒凤爪', '想解压', 'mood'
  UNION ALL SELECT '泡椒凤爪', '下午茶', 'meal'
  UNION ALL SELECT '泡椒凤爪', '夜宵', 'meal'
  UNION ALL SELECT '泡椒凤爪', '葱', 'ingredient'
  UNION ALL SELECT '泡椒凤爪', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 28 川渝麻辣火锅：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '川渝麻辣火锅' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '川渝麻辣火锅', '火锅', 'type'
  UNION ALL SELECT '川渝麻辣火锅', '川味', 'taste'
  UNION ALL SELECT '川渝麻辣火锅', '重口', 'taste'
  UNION ALL SELECT '川渝麻辣火锅', '辣', 'taste'
  UNION ALL SELECT '川渝麻辣火锅', '想解压', 'mood'
  UNION ALL SELECT '川渝麻辣火锅', '开心', 'mood'
  UNION ALL SELECT '川渝麻辣火锅', '晚餐', 'meal'
  UNION ALL SELECT '川渝麻辣火锅', '夜宵', 'meal'
  UNION ALL SELECT '川渝麻辣火锅', '牛羊肉', 'ingredient'
  UNION ALL SELECT '川渝麻辣火锅', '内脏', 'ingredient'
  UNION ALL SELECT '川渝麻辣火锅', '香菜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 29 白切鸡：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '白切鸡' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '白切鸡', '家常菜', 'type'
  UNION ALL SELECT '白切鸡', '清淡', 'taste'
  UNION ALL SELECT '白切鸡', '鲜', 'taste'
  UNION ALL SELECT '白切鸡', '高蛋白', 'health'
  UNION ALL SELECT '白切鸡', '平静', 'mood'
  UNION ALL SELECT '白切鸡', '开心', 'mood'
  UNION ALL SELECT '白切鸡', '午餐', 'meal'
  UNION ALL SELECT '白切鸡', '晚餐', 'meal'
  UNION ALL SELECT '白切鸡', '姜', 'ingredient'
  UNION ALL SELECT '白切鸡', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 30 蜜汁叉烧：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '蜜汁叉烧' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '蜜汁叉烧', '家常菜', 'type'
  UNION ALL SELECT '蜜汁叉烧', '鲜', 'taste'
  UNION ALL SELECT '蜜汁叉烧', '高蛋白', 'health'
  UNION ALL SELECT '蜜汁叉烧', '开心', 'mood'
  UNION ALL SELECT '蜜汁叉烧', '午餐', 'meal'
  UNION ALL SELECT '蜜汁叉烧', '晚餐', 'meal'
  UNION ALL SELECT '蜜汁叉烧', '猪肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 31 烧鹅：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '烧鹅' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '烧鹅', '家常菜', 'type'
  UNION ALL SELECT '烧鹅', '鲜', 'taste'
  UNION ALL SELECT '烧鹅', '重口', 'taste'
  UNION ALL SELECT '烧鹅', '高蛋白', 'health'
  UNION ALL SELECT '烧鹅', '想犒劳自己', 'mood'
  UNION ALL SELECT '烧鹅', '午餐', 'meal'
  UNION ALL SELECT '烧鹅', '晚餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 32 豉汁蒸排骨：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '豉汁蒸排骨' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '豉汁蒸排骨', '家常菜', 'type'
  UNION ALL SELECT '豉汁蒸排骨', '清淡', 'taste'
  UNION ALL SELECT '豉汁蒸排骨', '鲜', 'taste'
  UNION ALL SELECT '豉汁蒸排骨', '高蛋白', 'health'
  UNION ALL SELECT '豉汁蒸排骨', '平静', 'mood'
  UNION ALL SELECT '豉汁蒸排骨', '午餐', 'meal'
  UNION ALL SELECT '豉汁蒸排骨', '晚餐', 'meal'
  UNION ALL SELECT '豉汁蒸排骨', '猪肉', 'ingredient'
  UNION ALL SELECT '豉汁蒸排骨', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 33 白灼虾：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '白灼虾' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '白灼虾', '家常菜', 'type'
  UNION ALL SELECT '白灼虾', '清淡', 'taste'
  UNION ALL SELECT '白灼虾', '高蛋白', 'health'
  UNION ALL SELECT '白灼虾', '低脂', 'health'
  UNION ALL SELECT '白灼虾', '开心', 'mood'
  UNION ALL SELECT '白灼虾', '平静', 'mood'
  UNION ALL SELECT '白灼虾', '午餐', 'meal'
  UNION ALL SELECT '白灼虾', '晚餐', 'meal'
  UNION ALL SELECT '白灼虾', '海鲜', 'ingredient'
  UNION ALL SELECT '白灼虾', '姜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 34 蒜蓉粉丝蒸扇贝：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '蒜蓉粉丝蒸扇贝' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '蒜蓉粉丝蒸扇贝', '家常菜', 'type'
  UNION ALL SELECT '蒜蓉粉丝蒸扇贝', '鲜', 'taste'
  UNION ALL SELECT '蒜蓉粉丝蒸扇贝', '高蛋白', 'health'
  UNION ALL SELECT '蒜蓉粉丝蒸扇贝', '开心', 'mood'
  UNION ALL SELECT '蒜蓉粉丝蒸扇贝', '午餐', 'meal'
  UNION ALL SELECT '蒜蓉粉丝蒸扇贝', '晚餐', 'meal'
  UNION ALL SELECT '蒜蓉粉丝蒸扇贝', '海鲜', 'ingredient'
  UNION ALL SELECT '蒜蓉粉丝蒸扇贝', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 35 干炒牛河：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '干炒牛河' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '干炒牛河', '粉', 'type'
  UNION ALL SELECT '干炒牛河', '鲜', 'taste'
  UNION ALL SELECT '干炒牛河', '重口', 'taste'
  UNION ALL SELECT '干炒牛河', '想犒劳自己', 'mood'
  UNION ALL SELECT '干炒牛河', '午餐', 'meal'
  UNION ALL SELECT '干炒牛河', '晚餐', 'meal'
  UNION ALL SELECT '干炒牛河', '夜宵', 'meal'
  UNION ALL SELECT '干炒牛河', '牛羊肉', 'ingredient'
  UNION ALL SELECT '干炒牛河', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 36 云吞面：13 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '云吞面' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '云吞面', '面', 'type'
  UNION ALL SELECT '云吞面', '清淡', 'taste'
  UNION ALL SELECT '云吞面', '鲜', 'taste'
  UNION ALL SELECT '云吞面', '高蛋白', 'health'
  UNION ALL SELECT '云吞面', '平静', 'mood'
  UNION ALL SELECT '云吞面', '疲惫', 'mood'
  UNION ALL SELECT '云吞面', '早餐', 'meal'
  UNION ALL SELECT '云吞面', '午餐', 'meal'
  UNION ALL SELECT '云吞面', '夜宵', 'meal'
  UNION ALL SELECT '云吞面', '海鲜', 'ingredient'
  UNION ALL SELECT '云吞面', '猪肉', 'ingredient'
  UNION ALL SELECT '云吞面', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 37 肠粉：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '肠粉' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '肠粉', '小食', 'type'
  UNION ALL SELECT '肠粉', '清淡', 'taste'
  UNION ALL SELECT '肠粉', '鲜', 'taste'
  UNION ALL SELECT '肠粉', '低脂', 'health'
  UNION ALL SELECT '肠粉', '开心', 'mood'
  UNION ALL SELECT '肠粉', '早餐', 'meal'
  UNION ALL SELECT '肠粉', '午餐', 'meal'
  UNION ALL SELECT '肠粉', '鸡蛋', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 38 虾饺：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '虾饺' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '虾饺', '小食', 'type'
  UNION ALL SELECT '虾饺', '清淡', 'taste'
  UNION ALL SELECT '虾饺', '鲜', 'taste'
  UNION ALL SELECT '虾饺', '高蛋白', 'health'
  UNION ALL SELECT '虾饺', '开心', 'mood'
  UNION ALL SELECT '虾饺', '平静', 'mood'
  UNION ALL SELECT '虾饺', '早餐', 'meal'
  UNION ALL SELECT '虾饺', '午餐', 'meal'
  UNION ALL SELECT '虾饺', '下午茶', 'meal'
  UNION ALL SELECT '虾饺', '海鲜', 'ingredient'
  UNION ALL SELECT '虾饺', '猪肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 39 叉烧包：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '叉烧包' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '叉烧包', '小食', 'type'
  UNION ALL SELECT '叉烧包', '鲜', 'taste'
  UNION ALL SELECT '叉烧包', '开心', 'mood'
  UNION ALL SELECT '叉烧包', '早餐', 'meal'
  UNION ALL SELECT '叉烧包', '午餐', 'meal'
  UNION ALL SELECT '叉烧包', '下午茶', 'meal'
  UNION ALL SELECT '叉烧包', '猪肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 40 艇仔粥：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '艇仔粥' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '艇仔粥', '粥', 'type'
  UNION ALL SELECT '艇仔粥', '清淡', 'taste'
  UNION ALL SELECT '艇仔粥', '鲜', 'taste'
  UNION ALL SELECT '艇仔粥', '低脂', 'health'
  UNION ALL SELECT '艇仔粥', '没胃口', 'mood'
  UNION ALL SELECT '艇仔粥', '平静', 'mood'
  UNION ALL SELECT '艇仔粥', '疲惫', 'mood'
  UNION ALL SELECT '艇仔粥', '早餐', 'meal'
  UNION ALL SELECT '艇仔粥', '夜宵', 'meal'
  UNION ALL SELECT '艇仔粥', '海鲜', 'ingredient'
  UNION ALL SELECT '艇仔粥', '花生', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 41 及第粥：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '及第粥' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '及第粥', '粥', 'type'
  UNION ALL SELECT '及第粥', '清淡', 'taste'
  UNION ALL SELECT '及第粥', '鲜', 'taste'
  UNION ALL SELECT '及第粥', '高蛋白', 'health'
  UNION ALL SELECT '及第粥', '没胃口', 'mood'
  UNION ALL SELECT '及第粥', '疲惫', 'mood'
  UNION ALL SELECT '及第粥', '早餐', 'meal'
  UNION ALL SELECT '及第粥', '夜宵', 'meal'
  UNION ALL SELECT '及第粥', '内脏', 'ingredient'
  UNION ALL SELECT '及第粥', '猪肉', 'ingredient'
  UNION ALL SELECT '及第粥', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 42 煲仔饭：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '煲仔饭' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '煲仔饭', '饭', 'type'
  UNION ALL SELECT '煲仔饭', '鲜', 'taste'
  UNION ALL SELECT '煲仔饭', '重口', 'taste'
  UNION ALL SELECT '煲仔饭', '开心', 'mood'
  UNION ALL SELECT '煲仔饭', '想犒劳自己', 'mood'
  UNION ALL SELECT '煲仔饭', '午餐', 'meal'
  UNION ALL SELECT '煲仔饭', '晚餐', 'meal'
  UNION ALL SELECT '煲仔饭', '猪肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 43 烧鸭饭：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '烧鸭饭' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '烧鸭饭', '饭', 'type'
  UNION ALL SELECT '烧鸭饭', '鲜', 'taste'
  UNION ALL SELECT '烧鸭饭', '高蛋白', 'health'
  UNION ALL SELECT '烧鸭饭', '开心', 'mood'
  UNION ALL SELECT '烧鸭饭', '想犒劳自己', 'mood'
  UNION ALL SELECT '烧鸭饭', '午餐', 'meal'
  UNION ALL SELECT '烧鸭饭', '晚餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 44 白灼菜心：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '白灼菜心' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '白灼菜心', '家常菜', 'type'
  UNION ALL SELECT '白灼菜心', '清淡', 'taste'
  UNION ALL SELECT '白灼菜心', '低脂', 'health'
  UNION ALL SELECT '白灼菜心', '蔬菜', 'health'
  UNION ALL SELECT '白灼菜心', '平静', 'mood'
  UNION ALL SELECT '白灼菜心', '午餐', 'meal'
  UNION ALL SELECT '白灼菜心', '晚餐', 'meal'
  UNION ALL SELECT '白灼菜心', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 45 蚝油生菜：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '蚝油生菜' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '蚝油生菜', '家常菜', 'type'
  UNION ALL SELECT '蚝油生菜', '清淡', 'taste'
  UNION ALL SELECT '蚝油生菜', '低脂', 'health'
  UNION ALL SELECT '蚝油生菜', '蔬菜', 'health'
  UNION ALL SELECT '蚝油生菜', '平静', 'mood'
  UNION ALL SELECT '蚝油生菜', '午餐', 'meal'
  UNION ALL SELECT '蚝油生菜', '晚餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 46 咕噜肉：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '咕噜肉' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '咕噜肉', '家常菜', 'type'
  UNION ALL SELECT '咕噜肉', '酸甜', 'taste'
  UNION ALL SELECT '咕噜肉', '油炸', 'health'
  UNION ALL SELECT '咕噜肉', '开心', 'mood'
  UNION ALL SELECT '咕噜肉', '午餐', 'meal'
  UNION ALL SELECT '咕噜肉', '晚餐', 'meal'
  UNION ALL SELECT '咕噜肉', '猪肉', 'ingredient'
  UNION ALL SELECT '咕噜肉', '青椒', 'ingredient'
  UNION ALL SELECT '咕噜肉', '洋葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 47 蛋挞：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '蛋挞' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '蛋挞', '甜品', 'type'
  UNION ALL SELECT '蛋挞', '甜', 'taste'
  UNION ALL SELECT '蛋挞', '开心', 'mood'
  UNION ALL SELECT '蛋挞', '下午茶', 'meal'
  UNION ALL SELECT '蛋挞', '鸡蛋', 'ingredient'
  UNION ALL SELECT '蛋挞', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 48 潮汕牛肉火锅：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '潮汕牛肉火锅' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '潮汕牛肉火锅', '火锅', 'type'
  UNION ALL SELECT '潮汕牛肉火锅', '清淡', 'taste'
  UNION ALL SELECT '潮汕牛肉火锅', '鲜', 'taste'
  UNION ALL SELECT '潮汕牛肉火锅', '高蛋白', 'health'
  UNION ALL SELECT '潮汕牛肉火锅', '低脂', 'health'
  UNION ALL SELECT '潮汕牛肉火锅', '想犒劳自己', 'mood'
  UNION ALL SELECT '潮汕牛肉火锅', '开心', 'mood'
  UNION ALL SELECT '潮汕牛肉火锅', '晚餐', 'meal'
  UNION ALL SELECT '潮汕牛肉火锅', '夜宵', 'meal'
  UNION ALL SELECT '潮汕牛肉火锅', '牛羊肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 49 东坡肉：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '东坡肉' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '东坡肉', '家常菜', 'type'
  UNION ALL SELECT '东坡肉', '重口', 'taste'
  UNION ALL SELECT '东坡肉', '鲜', 'taste'
  UNION ALL SELECT '东坡肉', '想犒劳自己', 'mood'
  UNION ALL SELECT '东坡肉', '午餐', 'meal'
  UNION ALL SELECT '东坡肉', '晚餐', 'meal'
  UNION ALL SELECT '东坡肉', '猪肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 50 西湖醋鱼：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '西湖醋鱼' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '西湖醋鱼', '家常菜', 'type'
  UNION ALL SELECT '西湖醋鱼', '酸甜', 'taste'
  UNION ALL SELECT '西湖醋鱼', '鲜', 'taste'
  UNION ALL SELECT '西湖醋鱼', '高蛋白', 'health'
  UNION ALL SELECT '西湖醋鱼', '低脂', 'health'
  UNION ALL SELECT '西湖醋鱼', '开心', 'mood'
  UNION ALL SELECT '西湖醋鱼', '午餐', 'meal'
  UNION ALL SELECT '西湖醋鱼', '晚餐', 'meal'
  UNION ALL SELECT '西湖醋鱼', '海鲜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 51 龙井虾仁：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '龙井虾仁' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '龙井虾仁', '家常菜', 'type'
  UNION ALL SELECT '龙井虾仁', '清淡', 'taste'
  UNION ALL SELECT '龙井虾仁', '鲜', 'taste'
  UNION ALL SELECT '龙井虾仁', '高蛋白', 'health'
  UNION ALL SELECT '龙井虾仁', '低脂', 'health'
  UNION ALL SELECT '龙井虾仁', '平静', 'mood'
  UNION ALL SELECT '龙井虾仁', '开心', 'mood'
  UNION ALL SELECT '龙井虾仁', '午餐', 'meal'
  UNION ALL SELECT '龙井虾仁', '晚餐', 'meal'
  UNION ALL SELECT '龙井虾仁', '海鲜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 52 糖醋排骨：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '糖醋排骨' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '糖醋排骨', '家常菜', 'type'
  UNION ALL SELECT '糖醋排骨', '酸甜', 'taste'
  UNION ALL SELECT '糖醋排骨', '油炸', 'health'
  UNION ALL SELECT '糖醋排骨', '开心', 'mood'
  UNION ALL SELECT '糖醋排骨', '想犒劳自己', 'mood'
  UNION ALL SELECT '糖醋排骨', '午餐', 'meal'
  UNION ALL SELECT '糖醋排骨', '晚餐', 'meal'
  UNION ALL SELECT '糖醋排骨', '猪肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 53 红烧肉：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '红烧肉' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '红烧肉', '家常菜', 'type'
  UNION ALL SELECT '红烧肉', '鲜', 'taste'
  UNION ALL SELECT '红烧肉', '想犒劳自己', 'mood'
  UNION ALL SELECT '红烧肉', '开心', 'mood'
  UNION ALL SELECT '红烧肉', '午餐', 'meal'
  UNION ALL SELECT '红烧肉', '晚餐', 'meal'
  UNION ALL SELECT '红烧肉', '猪肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 54 清炖狮子头：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '清炖狮子头' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '清炖狮子头', '家常菜', 'type'
  UNION ALL SELECT '清炖狮子头', '清淡', 'taste'
  UNION ALL SELECT '清炖狮子头', '鲜', 'taste'
  UNION ALL SELECT '清炖狮子头', '平静', 'mood'
  UNION ALL SELECT '清炖狮子头', '午餐', 'meal'
  UNION ALL SELECT '清炖狮子头', '晚餐', 'meal'
  UNION ALL SELECT '清炖狮子头', '猪肉', 'ingredient'
  UNION ALL SELECT '清炖狮子头', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 55 生煎包：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '生煎包' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '生煎包', '小食', 'type'
  UNION ALL SELECT '生煎包', '鲜', 'taste'
  UNION ALL SELECT '生煎包', '开心', 'mood'
  UNION ALL SELECT '生煎包', '早餐', 'meal'
  UNION ALL SELECT '生煎包', '午餐', 'meal'
  UNION ALL SELECT '生煎包', '下午茶', 'meal'
  UNION ALL SELECT '生煎包', '猪肉', 'ingredient'
  UNION ALL SELECT '生煎包', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 56 片儿川：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '片儿川' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '片儿川', '面', 'type'
  UNION ALL SELECT '片儿川', '鲜', 'taste'
  UNION ALL SELECT '片儿川', '清淡', 'taste'
  UNION ALL SELECT '片儿川', '平静', 'mood'
  UNION ALL SELECT '片儿川', '午餐', 'meal'
  UNION ALL SELECT '片儿川', '晚餐', 'meal'
  UNION ALL SELECT '片儿川', '猪肉', 'ingredient'
  UNION ALL SELECT '片儿川', '香菇', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 57 雪菜黄鱼面：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '雪菜黄鱼面' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '雪菜黄鱼面', '面', 'type'
  UNION ALL SELECT '雪菜黄鱼面', '鲜', 'taste'
  UNION ALL SELECT '雪菜黄鱼面', '高蛋白', 'health'
  UNION ALL SELECT '雪菜黄鱼面', '平静', 'mood'
  UNION ALL SELECT '雪菜黄鱼面', '午餐', 'meal'
  UNION ALL SELECT '雪菜黄鱼面', '晚餐', 'meal'
  UNION ALL SELECT '雪菜黄鱼面', '海鲜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 58 葱油拌面：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '葱油拌面' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '葱油拌面', '面', 'type'
  UNION ALL SELECT '葱油拌面', '清淡', 'taste'
  UNION ALL SELECT '葱油拌面', '鲜', 'taste'
  UNION ALL SELECT '葱油拌面', '开心', 'mood'
  UNION ALL SELECT '葱油拌面', '早餐', 'meal'
  UNION ALL SELECT '葱油拌面', '午餐', 'meal'
  UNION ALL SELECT '葱油拌面', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 59 蟹粉小笼：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '蟹粉小笼' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '蟹粉小笼', '小食', 'type'
  UNION ALL SELECT '蟹粉小笼', '鲜', 'taste'
  UNION ALL SELECT '蟹粉小笼', '高蛋白', 'health'
  UNION ALL SELECT '蟹粉小笼', '想犒劳自己', 'mood'
  UNION ALL SELECT '蟹粉小笼', '开心', 'mood'
  UNION ALL SELECT '蟹粉小笼', '早餐', 'meal'
  UNION ALL SELECT '蟹粉小笼', '午餐', 'meal'
  UNION ALL SELECT '蟹粉小笼', '下午茶', 'meal'
  UNION ALL SELECT '蟹粉小笼', '海鲜', 'ingredient'
  UNION ALL SELECT '蟹粉小笼', '猪肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 60 阳春面：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '阳春面' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '阳春面', '面', 'type'
  UNION ALL SELECT '阳春面', '清淡', 'taste'
  UNION ALL SELECT '阳春面', '鲜', 'taste'
  UNION ALL SELECT '阳春面', '低脂', 'health'
  UNION ALL SELECT '阳春面', '平静', 'mood'
  UNION ALL SELECT '阳春面', '没胃口', 'mood'
  UNION ALL SELECT '阳春面', '疲惫', 'mood'
  UNION ALL SELECT '阳春面', '早餐', 'meal'
  UNION ALL SELECT '阳春面', '午餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 61 大煮干丝：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '大煮干丝' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '大煮干丝', '家常菜', 'type'
  UNION ALL SELECT '大煮干丝', '清淡', 'taste'
  UNION ALL SELECT '大煮干丝', '鲜', 'taste'
  UNION ALL SELECT '大煮干丝', '高蛋白', 'health'
  UNION ALL SELECT '大煮干丝', '平静', 'mood'
  UNION ALL SELECT '大煮干丝', '午餐', 'meal'
  UNION ALL SELECT '大煮干丝', '晚餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 62 盐水鸭：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '盐水鸭' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '盐水鸭', '凉菜', 'type'
  UNION ALL SELECT '盐水鸭', '清淡', 'taste'
  UNION ALL SELECT '盐水鸭', '鲜', 'taste'
  UNION ALL SELECT '盐水鸭', '高蛋白', 'health'
  UNION ALL SELECT '盐水鸭', '开心', 'mood'
  UNION ALL SELECT '盐水鸭', '午餐', 'meal'
  UNION ALL SELECT '盐水鸭', '晚餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 63 松鼠桂鱼：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '松鼠桂鱼' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '松鼠桂鱼', '家常菜', 'type'
  UNION ALL SELECT '松鼠桂鱼', '酸甜', 'taste'
  UNION ALL SELECT '松鼠桂鱼', '高蛋白', 'health'
  UNION ALL SELECT '松鼠桂鱼', '油炸', 'health'
  UNION ALL SELECT '松鼠桂鱼', '开心', 'mood'
  UNION ALL SELECT '松鼠桂鱼', '想犒劳自己', 'mood'
  UNION ALL SELECT '松鼠桂鱼', '午餐', 'meal'
  UNION ALL SELECT '松鼠桂鱼', '晚餐', 'meal'
  UNION ALL SELECT '松鼠桂鱼', '海鲜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 64 酒酿圆子：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '酒酿圆子' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '酒酿圆子', '甜品', 'type'
  UNION ALL SELECT '酒酿圆子', '酸甜', 'taste'
  UNION ALL SELECT '酒酿圆子', '开心', 'mood'
  UNION ALL SELECT '酒酿圆子', '疲惫', 'mood'
  UNION ALL SELECT '酒酿圆子', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 65 炸酱面：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '炸酱面' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '炸酱面', '面', 'type'
  UNION ALL SELECT '炸酱面', '重口', 'taste'
  UNION ALL SELECT '炸酱面', '鲜', 'taste'
  UNION ALL SELECT '炸酱面', '开心', 'mood'
  UNION ALL SELECT '炸酱面', '午餐', 'meal'
  UNION ALL SELECT '炸酱面', '晚餐', 'meal'
  UNION ALL SELECT '炸酱面', '猪肉', 'ingredient'
  UNION ALL SELECT '炸酱面', '葱', 'ingredient'
  UNION ALL SELECT '炸酱面', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 66 打卤面：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '打卤面' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '打卤面', '面', 'type'
  UNION ALL SELECT '打卤面', '鲜', 'taste'
  UNION ALL SELECT '打卤面', '平静', 'mood'
  UNION ALL SELECT '打卤面', '午餐', 'meal'
  UNION ALL SELECT '打卤面', '晚餐', 'meal'
  UNION ALL SELECT '打卤面', '鸡蛋', 'ingredient'
  UNION ALL SELECT '打卤面', '香菇', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 67 刀削面：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '刀削面' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '刀削面', '面', 'type'
  UNION ALL SELECT '刀削面', '鲜', 'taste'
  UNION ALL SELECT '刀削面', '重口', 'taste'
  UNION ALL SELECT '刀削面', '开心', 'mood'
  UNION ALL SELECT '刀削面', '午餐', 'meal'
  UNION ALL SELECT '刀削面', '晚餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 68 油泼面：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '油泼面' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '油泼面', '面', 'type'
  UNION ALL SELECT '油泼面', '重口', 'taste'
  UNION ALL SELECT '油泼面', '辣', 'taste'
  UNION ALL SELECT '油泼面', '鲜', 'taste'
  UNION ALL SELECT '油泼面', '想解压', 'mood'
  UNION ALL SELECT '油泼面', '午餐', 'meal'
  UNION ALL SELECT '油泼面', '晚餐', 'meal'
  UNION ALL SELECT '油泼面', '葱', 'ingredient'
  UNION ALL SELECT '油泼面', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 69 臊子面：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '臊子面' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '臊子面', '面', 'type'
  UNION ALL SELECT '臊子面', '重口', 'taste'
  UNION ALL SELECT '臊子面', '鲜', 'taste'
  UNION ALL SELECT '臊子面', '开心', 'mood'
  UNION ALL SELECT '臊子面', '午餐', 'meal'
  UNION ALL SELECT '臊子面', '晚餐', 'meal'
  UNION ALL SELECT '臊子面', '猪肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 70 羊杂汤：13 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '羊杂汤' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '羊杂汤', '汤', 'type'
  UNION ALL SELECT '羊杂汤', '重口', 'taste'
  UNION ALL SELECT '羊杂汤', '鲜', 'taste'
  UNION ALL SELECT '羊杂汤', '高蛋白', 'health'
  UNION ALL SELECT '羊杂汤', '想犒劳自己', 'mood'
  UNION ALL SELECT '羊杂汤', '早餐', 'meal'
  UNION ALL SELECT '羊杂汤', '午餐', 'meal'
  UNION ALL SELECT '羊杂汤', '晚餐', 'meal'
  UNION ALL SELECT '羊杂汤', '内脏', 'ingredient'
  UNION ALL SELECT '羊杂汤', '牛羊肉', 'ingredient'
  UNION ALL SELECT '羊杂汤', '葱', 'ingredient'
  UNION ALL SELECT '羊杂汤', '香菜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 71 胡辣汤：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '胡辣汤' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '胡辣汤', '汤', 'type'
  UNION ALL SELECT '胡辣汤', '重口', 'taste'
  UNION ALL SELECT '胡辣汤', '辣', 'taste'
  UNION ALL SELECT '胡辣汤', '开心', 'mood'
  UNION ALL SELECT '胡辣汤', '早餐', 'meal'
  UNION ALL SELECT '胡辣汤', '牛羊肉', 'ingredient'
  UNION ALL SELECT '胡辣汤', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 72 馄饨：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '馄饨' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '馄饨', '小食', 'type'
  UNION ALL SELECT '馄饨', '清淡', 'taste'
  UNION ALL SELECT '馄饨', '鲜', 'taste'
  UNION ALL SELECT '馄饨', '没胃口', 'mood'
  UNION ALL SELECT '馄饨', '平静', 'mood'
  UNION ALL SELECT '馄饨', '疲惫', 'mood'
  UNION ALL SELECT '馄饨', '早餐', 'meal'
  UNION ALL SELECT '馄饨', '夜宵', 'meal'
  UNION ALL SELECT '馄饨', '猪肉', 'ingredient'
  UNION ALL SELECT '馄饨', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 73 烧麦：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '烧麦' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '烧麦', '小食', 'type'
  UNION ALL SELECT '烧麦', '鲜', 'taste'
  UNION ALL SELECT '烧麦', '高蛋白', 'health'
  UNION ALL SELECT '烧麦', '开心', 'mood'
  UNION ALL SELECT '烧麦', '早餐', 'meal'
  UNION ALL SELECT '烧麦', '午餐', 'meal'
  UNION ALL SELECT '烧麦', '牛羊肉', 'ingredient'
  UNION ALL SELECT '烧麦', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 74 锅贴：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '锅贴' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '锅贴', '小食', 'type'
  UNION ALL SELECT '锅贴', '鲜', 'taste'
  UNION ALL SELECT '锅贴', '重口', 'taste'
  UNION ALL SELECT '锅贴', '开心', 'mood'
  UNION ALL SELECT '锅贴', '早餐', 'meal'
  UNION ALL SELECT '锅贴', '午餐', 'meal'
  UNION ALL SELECT '锅贴', '猪肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 75 韭菜盒子：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '韭菜盒子' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '韭菜盒子', '小食', 'type'
  UNION ALL SELECT '韭菜盒子', '鲜', 'taste'
  UNION ALL SELECT '韭菜盒子', '重口', 'taste'
  UNION ALL SELECT '韭菜盒子', '蔬菜', 'health'
  UNION ALL SELECT '韭菜盒子', '开心', 'mood'
  UNION ALL SELECT '韭菜盒子', '早餐', 'meal'
  UNION ALL SELECT '韭菜盒子', '午餐', 'meal'
  UNION ALL SELECT '韭菜盒子', '韭菜', 'ingredient'
  UNION ALL SELECT '韭菜盒子', '鸡蛋', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 76 馅饼：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '馅饼' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '馅饼', '饼', 'type'
  UNION ALL SELECT '馅饼', '鲜', 'taste'
  UNION ALL SELECT '馅饼', '开心', 'mood'
  UNION ALL SELECT '馅饼', '早餐', 'meal'
  UNION ALL SELECT '馅饼', '午餐', 'meal'
  UNION ALL SELECT '馅饼', '猪肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 77 麻酱凉面：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '麻酱凉面' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '麻酱凉面', '面', 'type'
  UNION ALL SELECT '麻酱凉面', '重口', 'taste'
  UNION ALL SELECT '麻酱凉面', '平静', 'mood'
  UNION ALL SELECT '麻酱凉面', '午餐', 'meal'
  UNION ALL SELECT '麻酱凉面', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 78 疙瘩汤：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '疙瘩汤' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '疙瘩汤', '汤', 'type'
  UNION ALL SELECT '疙瘩汤', '清淡', 'taste'
  UNION ALL SELECT '疙瘩汤', '鲜', 'taste'
  UNION ALL SELECT '疙瘩汤', '没胃口', 'mood'
  UNION ALL SELECT '疙瘩汤', '平静', 'mood'
  UNION ALL SELECT '疙瘩汤', '疲惫', 'mood'
  UNION ALL SELECT '疙瘩汤', '早餐', 'meal'
  UNION ALL SELECT '疙瘩汤', '晚餐', 'meal'
  UNION ALL SELECT '疙瘩汤', '鸡蛋', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 79 馒头：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '馒头' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '馒头', '小食', 'type'
  UNION ALL SELECT '馒头', '清淡', 'taste'
  UNION ALL SELECT '馒头', '低脂', 'health'
  UNION ALL SELECT '馒头', '平静', 'mood'
  UNION ALL SELECT '馒头', '早餐', 'meal'
  UNION ALL SELECT '馒头', '午餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 80 鸡蛋灌饼：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '鸡蛋灌饼' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '鸡蛋灌饼', '饼', 'type'
  UNION ALL SELECT '鸡蛋灌饼', '鲜', 'taste'
  UNION ALL SELECT '鸡蛋灌饼', '开心', 'mood'
  UNION ALL SELECT '鸡蛋灌饼', '早餐', 'meal'
  UNION ALL SELECT '鸡蛋灌饼', '鸡蛋', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 81 东北乱炖：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '东北乱炖' AS dish_name, '东北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '东北乱炖', '家常菜', 'type'
  UNION ALL SELECT '东北乱炖', '重口', 'taste'
  UNION ALL SELECT '东北乱炖', '鲜', 'taste'
  UNION ALL SELECT '东北乱炖', '蔬菜', 'health'
  UNION ALL SELECT '东北乱炖', '开心', 'mood'
  UNION ALL SELECT '东北乱炖', '午餐', 'meal'
  UNION ALL SELECT '东北乱炖', '晚餐', 'meal'
  UNION ALL SELECT '东北乱炖', '猪肉', 'ingredient'
  UNION ALL SELECT '东北乱炖', '青椒', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 82 锅包肉：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '锅包肉' AS dish_name, '东北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '锅包肉', '家常菜', 'type'
  UNION ALL SELECT '锅包肉', '酸甜', 'taste'
  UNION ALL SELECT '锅包肉', '油炸', 'health'
  UNION ALL SELECT '锅包肉', '开心', 'mood'
  UNION ALL SELECT '锅包肉', '想犒劳自己', 'mood'
  UNION ALL SELECT '锅包肉', '午餐', 'meal'
  UNION ALL SELECT '锅包肉', '晚餐', 'meal'
  UNION ALL SELECT '锅包肉', '猪肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 83 地三鲜：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '地三鲜' AS dish_name, '东北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '地三鲜', '家常菜', 'type'
  UNION ALL SELECT '地三鲜', '重口', 'taste'
  UNION ALL SELECT '地三鲜', '鲜', 'taste'
  UNION ALL SELECT '地三鲜', '蔬菜', 'health'
  UNION ALL SELECT '地三鲜', '开心', 'mood'
  UNION ALL SELECT '地三鲜', '午餐', 'meal'
  UNION ALL SELECT '地三鲜', '晚餐', 'meal'
  UNION ALL SELECT '地三鲜', '青椒', 'ingredient'
  UNION ALL SELECT '地三鲜', '葱', 'ingredient'
  UNION ALL SELECT '地三鲜', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 84 猪肉炖粉条：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '猪肉炖粉条' AS dish_name, '东北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '猪肉炖粉条', '家常菜', 'type'
  UNION ALL SELECT '猪肉炖粉条', '重口', 'taste'
  UNION ALL SELECT '猪肉炖粉条', '鲜', 'taste'
  UNION ALL SELECT '猪肉炖粉条', '想犒劳自己', 'mood'
  UNION ALL SELECT '猪肉炖粉条', '午餐', 'meal'
  UNION ALL SELECT '猪肉炖粉条', '晚餐', 'meal'
  UNION ALL SELECT '猪肉炖粉条', '猪肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 85 小鸡炖蘑菇：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '小鸡炖蘑菇' AS dish_name, '东北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '小鸡炖蘑菇', '家常菜', 'type'
  UNION ALL SELECT '小鸡炖蘑菇', '鲜', 'taste'
  UNION ALL SELECT '小鸡炖蘑菇', '重口', 'taste'
  UNION ALL SELECT '小鸡炖蘑菇', '高蛋白', 'health'
  UNION ALL SELECT '小鸡炖蘑菇', '想犒劳自己', 'mood'
  UNION ALL SELECT '小鸡炖蘑菇', '午餐', 'meal'
  UNION ALL SELECT '小鸡炖蘑菇', '晚餐', 'meal'
  UNION ALL SELECT '小鸡炖蘑菇', '香菇', 'ingredient'
  UNION ALL SELECT '小鸡炖蘑菇', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 86 东北大拉皮：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '东北大拉皮' AS dish_name, '东北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '东北大拉皮', '凉菜', 'type'
  UNION ALL SELECT '东北大拉皮', '酸甜', 'taste'
  UNION ALL SELECT '东北大拉皮', '重口', 'taste'
  UNION ALL SELECT '东北大拉皮', '蔬菜', 'health'
  UNION ALL SELECT '东北大拉皮', '开心', 'mood'
  UNION ALL SELECT '东北大拉皮', '午餐', 'meal'
  UNION ALL SELECT '东北大拉皮', '晚餐', 'meal'
  UNION ALL SELECT '东北大拉皮', '花生', 'ingredient'
  UNION ALL SELECT '东北大拉皮', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 87 烤冷面：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '烤冷面' AS dish_name, '东北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '烤冷面', '小食', 'type'
  UNION ALL SELECT '烤冷面', '酸甜', 'taste'
  UNION ALL SELECT '烤冷面', '重口', 'taste'
  UNION ALL SELECT '烤冷面', '开心', 'mood'
  UNION ALL SELECT '烤冷面', '早餐', 'meal'
  UNION ALL SELECT '烤冷面', '夜宵', 'meal'
  UNION ALL SELECT '烤冷面', '鸡蛋', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 88 酸菜白肉：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '酸菜白肉' AS dish_name, '东北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '酸菜白肉', '家常菜', 'type'
  UNION ALL SELECT '酸菜白肉', '重口', 'taste'
  UNION ALL SELECT '酸菜白肉', '鲜', 'taste'
  UNION ALL SELECT '酸菜白肉', '想犒劳自己', 'mood'
  UNION ALL SELECT '酸菜白肉', '午餐', 'meal'
  UNION ALL SELECT '酸菜白肉', '晚餐', 'meal'
  UNION ALL SELECT '酸菜白肉', '猪肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 89 羊肉泡馍：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '羊肉泡馍' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '羊肉泡馍', '汤', 'type'
  UNION ALL SELECT '羊肉泡馍', '重口', 'taste'
  UNION ALL SELECT '羊肉泡馍', '鲜', 'taste'
  UNION ALL SELECT '羊肉泡馍', '想犒劳自己', 'mood'
  UNION ALL SELECT '羊肉泡馍', '午餐', 'meal'
  UNION ALL SELECT '羊肉泡馍', '晚餐', 'meal'
  UNION ALL SELECT '羊肉泡馍', '牛羊肉', 'ingredient'
  UNION ALL SELECT '羊肉泡馍', '葱', 'ingredient'
  UNION ALL SELECT '羊肉泡馍', '香菜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 90 凉皮：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '凉皮' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '凉皮', '凉菜', 'type'
  UNION ALL SELECT '凉皮', '重口', 'taste'
  UNION ALL SELECT '凉皮', '辣', 'taste'
  UNION ALL SELECT '凉皮', '酸甜', 'taste'
  UNION ALL SELECT '凉皮', '开心', 'mood'
  UNION ALL SELECT '凉皮', '没胃口', 'mood'
  UNION ALL SELECT '凉皮', '午餐', 'meal'
  UNION ALL SELECT '凉皮', '下午茶', 'meal'
  UNION ALL SELECT '凉皮', '香菜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 91 肉夹馍：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '肉夹馍' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '肉夹馍', '小食', 'type'
  UNION ALL SELECT '肉夹馍', '重口', 'taste'
  UNION ALL SELECT '肉夹馍', '鲜', 'taste'
  UNION ALL SELECT '肉夹馍', '开心', 'mood'
  UNION ALL SELECT '肉夹馍', '想犒劳自己', 'mood'
  UNION ALL SELECT '肉夹馍', '早餐', 'meal'
  UNION ALL SELECT '肉夹馍', '午餐', 'meal'
  UNION ALL SELECT '肉夹馍', '下午茶', 'meal'
  UNION ALL SELECT '肉夹馍', '猪肉', 'ingredient'
  UNION ALL SELECT '肉夹馍', '青椒', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 92 羊肉串：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '羊肉串' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '羊肉串', '烧烤', 'type'
  UNION ALL SELECT '羊肉串', '重口', 'taste'
  UNION ALL SELECT '羊肉串', '辣', 'taste'
  UNION ALL SELECT '羊肉串', '高蛋白', 'health'
  UNION ALL SELECT '羊肉串', '开心', 'mood'
  UNION ALL SELECT '羊肉串', '想解压', 'mood'
  UNION ALL SELECT '羊肉串', '下午茶', 'meal'
  UNION ALL SELECT '羊肉串', '夜宵', 'meal'
  UNION ALL SELECT '羊肉串', '牛羊肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 93 手抓羊肉：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '手抓羊肉' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '手抓羊肉', '家常菜', 'type'
  UNION ALL SELECT '手抓羊肉', '重口', 'taste'
  UNION ALL SELECT '手抓羊肉', '鲜', 'taste'
  UNION ALL SELECT '手抓羊肉', '高蛋白', 'health'
  UNION ALL SELECT '手抓羊肉', '想犒劳自己', 'mood'
  UNION ALL SELECT '手抓羊肉', '午餐', 'meal'
  UNION ALL SELECT '手抓羊肉', '晚餐', 'meal'
  UNION ALL SELECT '手抓羊肉', '牛羊肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 94 新疆大盘鸡：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '新疆大盘鸡' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '新疆大盘鸡', '家常菜', 'type'
  UNION ALL SELECT '新疆大盘鸡', '重口', 'taste'
  UNION ALL SELECT '新疆大盘鸡', '辣', 'taste'
  UNION ALL SELECT '新疆大盘鸡', '高蛋白', 'health'
  UNION ALL SELECT '新疆大盘鸡', '想犒劳自己', 'mood'
  UNION ALL SELECT '新疆大盘鸡', '午餐', 'meal'
  UNION ALL SELECT '新疆大盘鸡', '晚餐', 'meal'
  UNION ALL SELECT '新疆大盘鸡', '葱', 'ingredient'
  UNION ALL SELECT '新疆大盘鸡', '青椒', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 95 馕：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '馕' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '馕', '饼', 'type'
  UNION ALL SELECT '馕', '清淡', 'taste'
  UNION ALL SELECT '馕', '鲜', 'taste'
  UNION ALL SELECT '馕', '平静', 'mood'
  UNION ALL SELECT '馕', '早餐', 'meal'
  UNION ALL SELECT '馕', '午餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 96 烤包子：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '烤包子' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '烤包子', '小食', 'type'
  UNION ALL SELECT '烤包子', '重口', 'taste'
  UNION ALL SELECT '烤包子', '鲜', 'taste'
  UNION ALL SELECT '烤包子', '开心', 'mood'
  UNION ALL SELECT '烤包子', '早餐', 'meal'
  UNION ALL SELECT '烤包子', '午餐', 'meal'
  UNION ALL SELECT '烤包子', '牛羊肉', 'ingredient'
  UNION ALL SELECT '烤包子', '洋葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 97 羊肉汤：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '羊肉汤' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '羊肉汤', '汤', 'type'
  UNION ALL SELECT '羊肉汤', '重口', 'taste'
  UNION ALL SELECT '羊肉汤', '鲜', 'taste'
  UNION ALL SELECT '羊肉汤', '高蛋白', 'health'
  UNION ALL SELECT '羊肉汤', '想犒劳自己', 'mood'
  UNION ALL SELECT '羊肉汤', '早餐', 'meal'
  UNION ALL SELECT '羊肉汤', '午餐', 'meal'
  UNION ALL SELECT '羊肉汤', '晚餐', 'meal'
  UNION ALL SELECT '羊肉汤', '牛羊肉', 'ingredient'
  UNION ALL SELECT '羊肉汤', '葱', 'ingredient'
  UNION ALL SELECT '羊肉汤', '香菜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 98 甜醅子：5 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '甜醅子' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '甜醅子', '甜品', 'type'
  UNION ALL SELECT '甜醅子', '酸甜', 'taste'
  UNION ALL SELECT '甜醅子', '开心', 'mood'
  UNION ALL SELECT '甜醅子', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 99 手抓饭：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '手抓饭' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '手抓饭', '饭', 'type'
  UNION ALL SELECT '手抓饭', '鲜', 'taste'
  UNION ALL SELECT '手抓饭', '重口', 'taste'
  UNION ALL SELECT '手抓饭', '高蛋白', 'health'
  UNION ALL SELECT '手抓饭', '想犒劳自己', 'mood'
  UNION ALL SELECT '手抓饭', '午餐', 'meal'
  UNION ALL SELECT '手抓饭', '晚餐', 'meal'
  UNION ALL SELECT '手抓饭', '牛羊肉', 'ingredient'
  UNION ALL SELECT '手抓饭', '萝卜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 100 过油肉拌面：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '过油肉拌面' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '过油肉拌面', '面', 'type'
  UNION ALL SELECT '过油肉拌面', '重口', 'taste'
  UNION ALL SELECT '过油肉拌面', '鲜', 'taste'
  UNION ALL SELECT '过油肉拌面', '开心', 'mood'
  UNION ALL SELECT '过油肉拌面', '午餐', 'meal'
  UNION ALL SELECT '过油肉拌面', '晚餐', 'meal'
  UNION ALL SELECT '过油肉拌面', '牛羊肉', 'ingredient'
  UNION ALL SELECT '过油肉拌面', '青椒', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 101 羊蝎子火锅：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '羊蝎子火锅' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '羊蝎子火锅', '火锅', 'type'
  UNION ALL SELECT '羊蝎子火锅', '重口', 'taste'
  UNION ALL SELECT '羊蝎子火锅', '鲜', 'taste'
  UNION ALL SELECT '羊蝎子火锅', '高蛋白', 'health'
  UNION ALL SELECT '羊蝎子火锅', '想犒劳自己', 'mood'
  UNION ALL SELECT '羊蝎子火锅', '晚餐', 'meal'
  UNION ALL SELECT '羊蝎子火锅', '夜宵', 'meal'
  UNION ALL SELECT '羊蝎子火锅', '牛羊肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 102 过桥米线：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '过桥米线' AS dish_name, '云贵' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '过桥米线', '粉', 'type'
  UNION ALL SELECT '过桥米线', '清淡', 'taste'
  UNION ALL SELECT '过桥米线', '鲜', 'taste'
  UNION ALL SELECT '过桥米线', '高蛋白', 'health'
  UNION ALL SELECT '过桥米线', '平静', 'mood'
  UNION ALL SELECT '过桥米线', '开心', 'mood'
  UNION ALL SELECT '过桥米线', '午餐', 'meal'
  UNION ALL SELECT '过桥米线', '晚餐', 'meal'
  UNION ALL SELECT '过桥米线', '鸡蛋', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 103 酸汤鱼：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '酸汤鱼' AS dish_name, '云贵' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '酸汤鱼', '家常菜', 'type'
  UNION ALL SELECT '酸汤鱼', '酸甜', 'taste'
  UNION ALL SELECT '酸汤鱼', '辣', 'taste'
  UNION ALL SELECT '酸汤鱼', '重口', 'taste'
  UNION ALL SELECT '酸汤鱼', '高蛋白', 'health'
  UNION ALL SELECT '酸汤鱼', '没胃口', 'mood'
  UNION ALL SELECT '酸汤鱼', '午餐', 'meal'
  UNION ALL SELECT '酸汤鱼', '晚餐', 'meal'
  UNION ALL SELECT '酸汤鱼', '海鲜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 104 云南小锅米线：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '云南小锅米线' AS dish_name, '云贵' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '云南小锅米线', '粉', 'type'
  UNION ALL SELECT '云南小锅米线', '重口', 'taste'
  UNION ALL SELECT '云南小锅米线', '辣', 'taste'
  UNION ALL SELECT '云南小锅米线', '想解压', 'mood'
  UNION ALL SELECT '云南小锅米线', '早餐', 'meal'
  UNION ALL SELECT '云南小锅米线', '午餐', 'meal'
  UNION ALL SELECT '云南小锅米线', '猪肉', 'ingredient'
  UNION ALL SELECT '云南小锅米线', '香菜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 105 汽锅鸡：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '汽锅鸡' AS dish_name, '云贵' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '汽锅鸡', '汤', 'type'
  UNION ALL SELECT '汽锅鸡', '清淡', 'taste'
  UNION ALL SELECT '汽锅鸡', '鲜', 'taste'
  UNION ALL SELECT '汽锅鸡', '高蛋白', 'health'
  UNION ALL SELECT '汽锅鸡', '平静', 'mood'
  UNION ALL SELECT '汽锅鸡', '疲惫', 'mood'
  UNION ALL SELECT '汽锅鸡', '午餐', 'meal'
  UNION ALL SELECT '汽锅鸡', '晚餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 106 折耳根凉拌：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '折耳根凉拌' AS dish_name, '云贵' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '折耳根凉拌', '凉菜', 'type'
  UNION ALL SELECT '折耳根凉拌', '重口', 'taste'
  UNION ALL SELECT '折耳根凉拌', '辣', 'taste'
  UNION ALL SELECT '折耳根凉拌', '蔬菜', 'health'
  UNION ALL SELECT '折耳根凉拌', '没胃口', 'mood'
  UNION ALL SELECT '折耳根凉拌', '午餐', 'meal'
  UNION ALL SELECT '折耳根凉拌', '晚餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 107 丝娃娃：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '丝娃娃' AS dish_name, '云贵' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '丝娃娃', '小食', 'type'
  UNION ALL SELECT '丝娃娃', '酸甜', 'taste'
  UNION ALL SELECT '丝娃娃', '辣', 'taste'
  UNION ALL SELECT '丝娃娃', '蔬菜', 'health'
  UNION ALL SELECT '丝娃娃', '开心', 'mood'
  UNION ALL SELECT '丝娃娃', '午餐', 'meal'
  UNION ALL SELECT '丝娃娃', '下午茶', 'meal'
  UNION ALL SELECT '丝娃娃', '花生', 'ingredient'
  UNION ALL SELECT '丝娃娃', '萝卜', 'ingredient'
  UNION ALL SELECT '丝娃娃', '芹菜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 108 洋芋粑：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '洋芋粑' AS dish_name, '云贵' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '洋芋粑', '小食', 'type'
  UNION ALL SELECT '洋芋粑', '重口', 'taste'
  UNION ALL SELECT '洋芋粑', '辣', 'taste'
  UNION ALL SELECT '洋芋粑', '开心', 'mood'
  UNION ALL SELECT '洋芋粑', '下午茶', 'meal'
  UNION ALL SELECT '洋芋粑', '夜宵', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 109 日式豚骨拉面：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '日式豚骨拉面' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '日式豚骨拉面', '面', 'type'
  UNION ALL SELECT '日式豚骨拉面', '重口', 'taste'
  UNION ALL SELECT '日式豚骨拉面', '鲜', 'taste'
  UNION ALL SELECT '日式豚骨拉面', '开心', 'mood'
  UNION ALL SELECT '日式豚骨拉面', '想犒劳自己', 'mood'
  UNION ALL SELECT '日式豚骨拉面', '午餐', 'meal'
  UNION ALL SELECT '日式豚骨拉面', '晚餐', 'meal'
  UNION ALL SELECT '日式豚骨拉面', '夜宵', 'meal'
  UNION ALL SELECT '日式豚骨拉面', '猪肉', 'ingredient'
  UNION ALL SELECT '日式豚骨拉面', '鸡蛋', 'ingredient'
  UNION ALL SELECT '日式豚骨拉面', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 110 天妇罗：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '天妇罗' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '天妇罗', '炸物', 'type'
  UNION ALL SELECT '天妇罗', '鲜', 'taste'
  UNION ALL SELECT '天妇罗', '油炸', 'health'
  UNION ALL SELECT '天妇罗', '高蛋白', 'health'
  UNION ALL SELECT '天妇罗', '开心', 'mood'
  UNION ALL SELECT '天妇罗', '午餐', 'meal'
  UNION ALL SELECT '天妇罗', '晚餐', 'meal'
  UNION ALL SELECT '天妇罗', '海鲜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 111 刺身拼盘：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '刺身拼盘' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '刺身拼盘', '凉菜', 'type'
  UNION ALL SELECT '刺身拼盘', '清淡', 'taste'
  UNION ALL SELECT '刺身拼盘', '鲜', 'taste'
  UNION ALL SELECT '刺身拼盘', '高蛋白', 'health'
  UNION ALL SELECT '刺身拼盘', '低脂', 'health'
  UNION ALL SELECT '刺身拼盘', '开心', 'mood'
  UNION ALL SELECT '刺身拼盘', '想犒劳自己', 'mood'
  UNION ALL SELECT '刺身拼盘', '午餐', 'meal'
  UNION ALL SELECT '刺身拼盘', '晚餐', 'meal'
  UNION ALL SELECT '刺身拼盘', '海鲜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 112 日式饭团：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '日式饭团' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '日式饭团', '小食', 'type'
  UNION ALL SELECT '日式饭团', '清淡', 'taste'
  UNION ALL SELECT '日式饭团', '平静', 'mood'
  UNION ALL SELECT '日式饭团', '开心', 'mood'
  UNION ALL SELECT '日式饭团', '早餐', 'meal'
  UNION ALL SELECT '日式饭团', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 113 寿喜锅：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '寿喜锅' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '寿喜锅', '火锅', 'type'
  UNION ALL SELECT '寿喜锅', '清淡', 'taste'
  UNION ALL SELECT '寿喜锅', '鲜', 'taste'
  UNION ALL SELECT '寿喜锅', '高蛋白', 'health'
  UNION ALL SELECT '寿喜锅', '想犒劳自己', 'mood'
  UNION ALL SELECT '寿喜锅', '午餐', 'meal'
  UNION ALL SELECT '寿喜锅', '晚餐', 'meal'
  UNION ALL SELECT '寿喜锅', '牛羊肉', 'ingredient'
  UNION ALL SELECT '寿喜锅', '鸡蛋', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 114 关东煮：13 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '关东煮' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '关东煮', '小食', 'type'
  UNION ALL SELECT '关东煮', '清淡', 'taste'
  UNION ALL SELECT '关东煮', '鲜', 'taste'
  UNION ALL SELECT '关东煮', '没胃口', 'mood'
  UNION ALL SELECT '关东煮', '平静', 'mood'
  UNION ALL SELECT '关东煮', '疲惫', 'mood'
  UNION ALL SELECT '关东煮', '午餐', 'meal'
  UNION ALL SELECT '关东煮', '下午茶', 'meal'
  UNION ALL SELECT '关东煮', '夜宵', 'meal'
  UNION ALL SELECT '关东煮', '萝卜', 'ingredient'
  UNION ALL SELECT '关东煮', '鸡蛋', 'ingredient'
  UNION ALL SELECT '关东煮', '海鲜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 115 章鱼小丸子：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '章鱼小丸子' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '章鱼小丸子', '小食', 'type'
  UNION ALL SELECT '章鱼小丸子', '鲜', 'taste'
  UNION ALL SELECT '章鱼小丸子', '开心', 'mood'
  UNION ALL SELECT '章鱼小丸子', '下午茶', 'meal'
  UNION ALL SELECT '章鱼小丸子', '夜宵', 'meal'
  UNION ALL SELECT '章鱼小丸子', '海鲜', 'ingredient'
  UNION ALL SELECT '章鱼小丸子', '鸡蛋', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 116 韩式炸鸡：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '韩式炸鸡' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '韩式炸鸡', '炸物', 'type'
  UNION ALL SELECT '韩式炸鸡', '重口', 'taste'
  UNION ALL SELECT '韩式炸鸡', '辣', 'taste'
  UNION ALL SELECT '韩式炸鸡', '油炸', 'health'
  UNION ALL SELECT '韩式炸鸡', '高蛋白', 'health'
  UNION ALL SELECT '韩式炸鸡', '想解压', 'mood'
  UNION ALL SELECT '韩式炸鸡', '开心', 'mood'
  UNION ALL SELECT '韩式炸鸡', '下午茶', 'meal'
  UNION ALL SELECT '韩式炸鸡', '晚餐', 'meal'
  UNION ALL SELECT '韩式炸鸡', '夜宵', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 117 部队锅：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '部队锅' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '部队锅', '火锅', 'type'
  UNION ALL SELECT '部队锅', '重口', 'taste'
  UNION ALL SELECT '部队锅', '辣', 'taste'
  UNION ALL SELECT '部队锅', '想解压', 'mood'
  UNION ALL SELECT '部队锅', '午餐', 'meal'
  UNION ALL SELECT '部队锅', '晚餐', 'meal'
  UNION ALL SELECT '部队锅', '夜宵', 'meal'
  UNION ALL SELECT '部队锅', '猪肉', 'ingredient'
  UNION ALL SELECT '部队锅', '鸡蛋', 'ingredient'
  UNION ALL SELECT '部队锅', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 118 泡菜汤：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '泡菜汤' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '泡菜汤', '汤', 'type'
  UNION ALL SELECT '泡菜汤', '重口', 'taste'
  UNION ALL SELECT '泡菜汤', '辣', 'taste'
  UNION ALL SELECT '泡菜汤', '蔬菜', 'health'
  UNION ALL SELECT '泡菜汤', '没胃口', 'mood'
  UNION ALL SELECT '泡菜汤', '午餐', 'meal'
  UNION ALL SELECT '泡菜汤', '晚餐', 'meal'
  UNION ALL SELECT '泡菜汤', '猪肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 119 紫菜包饭：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '紫菜包饭' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '紫菜包饭', '小食', 'type'
  UNION ALL SELECT '紫菜包饭', '清淡', 'taste'
  UNION ALL SELECT '紫菜包饭', '蔬菜', 'health'
  UNION ALL SELECT '紫菜包饭', '没胃口', 'mood'
  UNION ALL SELECT '紫菜包饭', '平静', 'mood'
  UNION ALL SELECT '紫菜包饭', '早餐', 'meal'
  UNION ALL SELECT '紫菜包饭', '午餐', 'meal'
  UNION ALL SELECT '紫菜包饭', '鸡蛋', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 120 韩式冷面：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '韩式冷面' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '韩式冷面', '面', 'type'
  UNION ALL SELECT '韩式冷面', '酸甜', 'taste'
  UNION ALL SELECT '韩式冷面', '清淡', 'taste'
  UNION ALL SELECT '韩式冷面', '开心', 'mood'
  UNION ALL SELECT '韩式冷面', '没胃口', 'mood'
  UNION ALL SELECT '韩式冷面', '午餐', 'meal'
  UNION ALL SELECT '韩式冷面', '晚餐', 'meal'
  UNION ALL SELECT '韩式冷面', '牛羊肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 121 炒年糕：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '炒年糕' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '炒年糕', '小食', 'type'
  UNION ALL SELECT '炒年糕', '重口', 'taste'
  UNION ALL SELECT '炒年糕', '辣', 'taste'
  UNION ALL SELECT '炒年糕', '酸甜', 'taste'
  UNION ALL SELECT '炒年糕', '开心', 'mood'
  UNION ALL SELECT '炒年糕', '想解压', 'mood'
  UNION ALL SELECT '炒年糕', '下午茶', 'meal'
  UNION ALL SELECT '炒年糕', '夜宵', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 122 鳗鱼饭：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '鳗鱼饭' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '鳗鱼饭', '饭', 'type'
  UNION ALL SELECT '鳗鱼饭', '鲜', 'taste'
  UNION ALL SELECT '鳗鱼饭', '高蛋白', 'health'
  UNION ALL SELECT '鳗鱼饭', '想犒劳自己', 'mood'
  UNION ALL SELECT '鳗鱼饭', '午餐', 'meal'
  UNION ALL SELECT '鳗鱼饭', '晚餐', 'meal'
  UNION ALL SELECT '鳗鱼饭', '海鲜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 123 亲子丼：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '亲子丼' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '亲子丼', '饭', 'type'
  UNION ALL SELECT '亲子丼', '鲜', 'taste'
  UNION ALL SELECT '亲子丼', '高蛋白', 'health'
  UNION ALL SELECT '亲子丼', '开心', 'mood'
  UNION ALL SELECT '亲子丼', '午餐', 'meal'
  UNION ALL SELECT '亲子丼', '晚餐', 'meal'
  UNION ALL SELECT '亲子丼', '鸡蛋', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 124 味噌汤：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '味噌汤' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '味噌汤', '汤', 'type'
  UNION ALL SELECT '味噌汤', '清淡', 'taste'
  UNION ALL SELECT '味噌汤', '鲜', 'taste'
  UNION ALL SELECT '味噌汤', '低脂', 'health'
  UNION ALL SELECT '味噌汤', '平静', 'mood'
  UNION ALL SELECT '味噌汤', '疲惫', 'mood'
  UNION ALL SELECT '味噌汤', '早餐', 'meal'
  UNION ALL SELECT '味噌汤', '午餐', 'meal'
  UNION ALL SELECT '味噌汤', '晚餐', 'meal'
  UNION ALL SELECT '味噌汤', '海鲜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 125 菲力牛排：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '菲力牛排' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '菲力牛排', '家常菜', 'type'
  UNION ALL SELECT '菲力牛排', '鲜', 'taste'
  UNION ALL SELECT '菲力牛排', '高蛋白', 'health'
  UNION ALL SELECT '菲力牛排', '想犒劳自己', 'mood'
  UNION ALL SELECT '菲力牛排', '午餐', 'meal'
  UNION ALL SELECT '菲力牛排', '晚餐', 'meal'
  UNION ALL SELECT '菲力牛排', '牛羊肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 126 薯条：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '薯条' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '薯条', '小食', 'type'
  UNION ALL SELECT '薯条', '重口', 'taste'
  UNION ALL SELECT '薯条', '油炸', 'health'
  UNION ALL SELECT '薯条', '开心', 'mood'
  UNION ALL SELECT '薯条', '下午茶', 'meal'
  UNION ALL SELECT '薯条', '夜宵', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 127 热狗：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '热狗' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '热狗', '小食', 'type'
  UNION ALL SELECT '热狗', '鲜', 'taste'
  UNION ALL SELECT '热狗', '开心', 'mood'
  UNION ALL SELECT '热狗', '午餐', 'meal'
  UNION ALL SELECT '热狗', '下午茶', 'meal'
  UNION ALL SELECT '热狗', '猪肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 128 烤鸡：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '烤鸡' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '烤鸡', '家常菜', 'type'
  UNION ALL SELECT '烤鸡', '鲜', 'taste'
  UNION ALL SELECT '烤鸡', '高蛋白', 'health'
  UNION ALL SELECT '烤鸡', '想犒劳自己', 'mood'
  UNION ALL SELECT '烤鸡', '午餐', 'meal'
  UNION ALL SELECT '烤鸡', '晚餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 129 奶油蘑菇汤：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '奶油蘑菇汤' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '奶油蘑菇汤', '汤', 'type'
  UNION ALL SELECT '奶油蘑菇汤', '清淡', 'taste'
  UNION ALL SELECT '奶油蘑菇汤', '鲜', 'taste'
  UNION ALL SELECT '奶油蘑菇汤', '平静', 'mood'
  UNION ALL SELECT '奶油蘑菇汤', '疲惫', 'mood'
  UNION ALL SELECT '奶油蘑菇汤', '午餐', 'meal'
  UNION ALL SELECT '奶油蘑菇汤', '晚餐', 'meal'
  UNION ALL SELECT '奶油蘑菇汤', '牛奶', 'ingredient'
  UNION ALL SELECT '奶油蘑菇汤', '香菇', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 130 凯撒沙拉：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '凯撒沙拉' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '凯撒沙拉', '轻食', 'type'
  UNION ALL SELECT '凯撒沙拉', '清淡', 'taste'
  UNION ALL SELECT '凯撒沙拉', '蔬菜', 'health'
  UNION ALL SELECT '凯撒沙拉', '平静', 'mood'
  UNION ALL SELECT '凯撒沙拉', '没胃口', 'mood'
  UNION ALL SELECT '凯撒沙拉', '午餐', 'meal'
  UNION ALL SELECT '凯撒沙拉', '晚餐', 'meal'
  UNION ALL SELECT '凯撒沙拉', '鸡蛋', 'ingredient'
  UNION ALL SELECT '凯撒沙拉', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 131 法式吐司：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '法式吐司' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '法式吐司', '小食', 'type'
  UNION ALL SELECT '法式吐司', '甜', 'taste'
  UNION ALL SELECT '法式吐司', '开心', 'mood'
  UNION ALL SELECT '法式吐司', '早餐', 'meal'
  UNION ALL SELECT '法式吐司', '下午茶', 'meal'
  UNION ALL SELECT '法式吐司', '鸡蛋', 'ingredient'
  UNION ALL SELECT '法式吐司', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 132 可颂：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '可颂' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '可颂', '小食', 'type'
  UNION ALL SELECT '可颂', '甜', 'taste'
  UNION ALL SELECT '可颂', '开心', 'mood'
  UNION ALL SELECT '可颂', '早餐', 'meal'
  UNION ALL SELECT '可颂', '下午茶', 'meal'
  UNION ALL SELECT '可颂', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 133 贝果：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '贝果' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '贝果', '小食', 'type'
  UNION ALL SELECT '贝果', '清淡', 'taste'
  UNION ALL SELECT '贝果', '平静', 'mood'
  UNION ALL SELECT '贝果', '早餐', 'meal'
  UNION ALL SELECT '贝果', '下午茶', 'meal'
  UNION ALL SELECT '贝果', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 134 千层面：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '千层面' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '千层面', '面', 'type'
  UNION ALL SELECT '千层面', '鲜', 'taste'
  UNION ALL SELECT '千层面', '重口', 'taste'
  UNION ALL SELECT '千层面', '想犒劳自己', 'mood'
  UNION ALL SELECT '千层面', '午餐', 'meal'
  UNION ALL SELECT '千层面', '晚餐', 'meal'
  UNION ALL SELECT '千层面', '牛羊肉', 'ingredient'
  UNION ALL SELECT '千层面', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 135 焗饭：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '焗饭' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '焗饭', '饭', 'type'
  UNION ALL SELECT '焗饭', '鲜', 'taste'
  UNION ALL SELECT '焗饭', '开心', 'mood'
  UNION ALL SELECT '焗饭', '午餐', 'meal'
  UNION ALL SELECT '焗饭', '晚餐', 'meal'
  UNION ALL SELECT '焗饭', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 136 西班牙海鲜饭：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '西班牙海鲜饭' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '西班牙海鲜饭', '饭', 'type'
  UNION ALL SELECT '西班牙海鲜饭', '鲜', 'taste'
  UNION ALL SELECT '西班牙海鲜饭', '高蛋白', 'health'
  UNION ALL SELECT '西班牙海鲜饭', '想犒劳自己', 'mood'
  UNION ALL SELECT '西班牙海鲜饭', '午餐', 'meal'
  UNION ALL SELECT '西班牙海鲜饭', '晚餐', 'meal'
  UNION ALL SELECT '西班牙海鲜饭', '海鲜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 137 美式煎蛋卷：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '美式煎蛋卷' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '美式煎蛋卷', '小食', 'type'
  UNION ALL SELECT '美式煎蛋卷', '清淡', 'taste'
  UNION ALL SELECT '美式煎蛋卷', '平静', 'mood'
  UNION ALL SELECT '美式煎蛋卷', '早餐', 'meal'
  UNION ALL SELECT '美式煎蛋卷', '鸡蛋', 'ingredient'
  UNION ALL SELECT '美式煎蛋卷', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 138 鸡肉卷：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '鸡肉卷' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '鸡肉卷', '小食', 'type'
  UNION ALL SELECT '鸡肉卷', '鲜', 'taste'
  UNION ALL SELECT '鸡肉卷', '高蛋白', 'health'
  UNION ALL SELECT '鸡肉卷', '开心', 'mood'
  UNION ALL SELECT '鸡肉卷', '午餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 139 金枪鱼三明治：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '金枪鱼三明治' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '金枪鱼三明治', '轻食', 'type'
  UNION ALL SELECT '金枪鱼三明治', '清淡', 'taste'
  UNION ALL SELECT '金枪鱼三明治', '高蛋白', 'health'
  UNION ALL SELECT '金枪鱼三明治', '平静', 'mood'
  UNION ALL SELECT '金枪鱼三明治', '早餐', 'meal'
  UNION ALL SELECT '金枪鱼三明治', '午餐', 'meal'
  UNION ALL SELECT '金枪鱼三明治', '海鲜', 'ingredient'
  UNION ALL SELECT '金枪鱼三明治', '鸡蛋', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 140 牛油果吐司：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '牛油果吐司' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '牛油果吐司', '轻食', 'type'
  UNION ALL SELECT '牛油果吐司', '清淡', 'taste'
  UNION ALL SELECT '牛油果吐司', '蔬菜', 'health'
  UNION ALL SELECT '牛油果吐司', '平静', 'mood'
  UNION ALL SELECT '牛油果吐司', '早餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 141 炸鱼薯条：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '炸鱼薯条' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '炸鱼薯条', '炸物', 'type'
  UNION ALL SELECT '炸鱼薯条', '鲜', 'taste'
  UNION ALL SELECT '炸鱼薯条', '油炸', 'health'
  UNION ALL SELECT '炸鱼薯条', '开心', 'mood'
  UNION ALL SELECT '炸鱼薯条', '午餐', 'meal'
  UNION ALL SELECT '炸鱼薯条', '晚餐', 'meal'
  UNION ALL SELECT '炸鱼薯条', '海鲜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 142 提拉米苏：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '提拉米苏' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '提拉米苏', '甜品', 'type'
  UNION ALL SELECT '提拉米苏', '甜', 'taste'
  UNION ALL SELECT '提拉米苏', '开心', 'mood'
  UNION ALL SELECT '提拉米苏', '想犒劳自己', 'mood'
  UNION ALL SELECT '提拉米苏', '下午茶', 'meal'
  UNION ALL SELECT '提拉米苏', '牛奶', 'ingredient'
  UNION ALL SELECT '提拉米苏', '鸡蛋', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 143 泰式冬阴功汤：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '泰式冬阴功汤' AS dish_name, '东南亚' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '泰式冬阴功汤', '汤', 'type'
  UNION ALL SELECT '泰式冬阴功汤', '酸甜', 'taste'
  UNION ALL SELECT '泰式冬阴功汤', '辣', 'taste'
  UNION ALL SELECT '泰式冬阴功汤', '重口', 'taste'
  UNION ALL SELECT '泰式冬阴功汤', '想解压', 'mood'
  UNION ALL SELECT '泰式冬阴功汤', '没胃口', 'mood'
  UNION ALL SELECT '泰式冬阴功汤', '午餐', 'meal'
  UNION ALL SELECT '泰式冬阴功汤', '晚餐', 'meal'
  UNION ALL SELECT '泰式冬阴功汤', '海鲜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 144 泰式菠萝炒饭：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '泰式菠萝炒饭' AS dish_name, '东南亚' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '泰式菠萝炒饭', '饭', 'type'
  UNION ALL SELECT '泰式菠萝炒饭', '酸甜', 'taste'
  UNION ALL SELECT '泰式菠萝炒饭', '开心', 'mood'
  UNION ALL SELECT '泰式菠萝炒饭', '午餐', 'meal'
  UNION ALL SELECT '泰式菠萝炒饭', '晚餐', 'meal'
  UNION ALL SELECT '泰式菠萝炒饭', '海鲜', 'ingredient'
  UNION ALL SELECT '泰式菠萝炒饭', '鸡蛋', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 145 泰式炒河粉：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '泰式炒河粉' AS dish_name, '东南亚' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '泰式炒河粉', '粉', 'type'
  UNION ALL SELECT '泰式炒河粉', '酸甜', 'taste'
  UNION ALL SELECT '泰式炒河粉', '开心', 'mood'
  UNION ALL SELECT '泰式炒河粉', '午餐', 'meal'
  UNION ALL SELECT '泰式炒河粉', '晚餐', 'meal'
  UNION ALL SELECT '泰式炒河粉', '花生', 'ingredient'
  UNION ALL SELECT '泰式炒河粉', '海鲜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 146 越南牛肉河粉：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '越南牛肉河粉' AS dish_name, '东南亚' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '越南牛肉河粉', '粉', 'type'
  UNION ALL SELECT '越南牛肉河粉', '清淡', 'taste'
  UNION ALL SELECT '越南牛肉河粉', '鲜', 'taste'
  UNION ALL SELECT '越南牛肉河粉', '高蛋白', 'health'
  UNION ALL SELECT '越南牛肉河粉', '平静', 'mood'
  UNION ALL SELECT '越南牛肉河粉', '早餐', 'meal'
  UNION ALL SELECT '越南牛肉河粉', '午餐', 'meal'
  UNION ALL SELECT '越南牛肉河粉', '牛羊肉', 'ingredient'
  UNION ALL SELECT '越南牛肉河粉', '香菜', 'ingredient'
  UNION ALL SELECT '越南牛肉河粉', '洋葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 147 越南春卷：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '越南春卷' AS dish_name, '东南亚' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '越南春卷', '小食', 'type'
  UNION ALL SELECT '越南春卷', '清淡', 'taste'
  UNION ALL SELECT '越南春卷', '蔬菜', 'health'
  UNION ALL SELECT '越南春卷', '平静', 'mood'
  UNION ALL SELECT '越南春卷', '开心', 'mood'
  UNION ALL SELECT '越南春卷', '午餐', 'meal'
  UNION ALL SELECT '越南春卷', '下午茶', 'meal'
  UNION ALL SELECT '越南春卷', '海鲜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 148 海南鸡饭：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '海南鸡饭' AS dish_name, '东南亚' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '海南鸡饭', '饭', 'type'
  UNION ALL SELECT '海南鸡饭', '清淡', 'taste'
  UNION ALL SELECT '海南鸡饭', '鲜', 'taste'
  UNION ALL SELECT '海南鸡饭', '高蛋白', 'health'
  UNION ALL SELECT '海南鸡饭', '平静', 'mood'
  UNION ALL SELECT '海南鸡饭', '午餐', 'meal'
  UNION ALL SELECT '海南鸡饭', '晚餐', 'meal'
  UNION ALL SELECT '海南鸡饭', '葱', 'ingredient'
  UNION ALL SELECT '海南鸡饭', '姜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 149 马来咖喱鸡：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '马来咖喱鸡' AS dish_name, '东南亚' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '马来咖喱鸡', '家常菜', 'type'
  UNION ALL SELECT '马来咖喱鸡', '重口', 'taste'
  UNION ALL SELECT '马来咖喱鸡', '辣', 'taste'
  UNION ALL SELECT '马来咖喱鸡', '高蛋白', 'health'
  UNION ALL SELECT '马来咖喱鸡', '想犒劳自己', 'mood'
  UNION ALL SELECT '马来咖喱鸡', '午餐', 'meal'
  UNION ALL SELECT '马来咖喱鸡', '晚餐', 'meal'
  UNION ALL SELECT '马来咖喱鸡', '洋葱', 'ingredient'
  UNION ALL SELECT '马来咖喱鸡', '蒜', 'ingredient'
  UNION ALL SELECT '马来咖喱鸡', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 150 肉骨茶：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '肉骨茶' AS dish_name, '东南亚' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '肉骨茶', '汤', 'type'
  UNION ALL SELECT '肉骨茶', '重口', 'taste'
  UNION ALL SELECT '肉骨茶', '鲜', 'taste'
  UNION ALL SELECT '肉骨茶', '想犒劳自己', 'mood'
  UNION ALL SELECT '肉骨茶', '早餐', 'meal'
  UNION ALL SELECT '肉骨茶', '午餐', 'meal'
  UNION ALL SELECT '肉骨茶', '猪肉', 'ingredient'
  UNION ALL SELECT '肉骨茶', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 151 卤肉饭：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '卤肉饭' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '卤肉饭', '饭', 'type'
  UNION ALL SELECT '卤肉饭', '重口', 'taste'
  UNION ALL SELECT '卤肉饭', '鲜', 'taste'
  UNION ALL SELECT '卤肉饭', '开心', 'mood'
  UNION ALL SELECT '卤肉饭', '想犒劳自己', 'mood'
  UNION ALL SELECT '卤肉饭', '午餐', 'meal'
  UNION ALL SELECT '卤肉饭', '晚餐', 'meal'
  UNION ALL SELECT '卤肉饭', '猪肉', 'ingredient'
  UNION ALL SELECT '卤肉饭', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 152 盐酥鸡：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '盐酥鸡' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '盐酥鸡', '炸物', 'type'
  UNION ALL SELECT '盐酥鸡', '重口', 'taste'
  UNION ALL SELECT '盐酥鸡', '油炸', 'health'
  UNION ALL SELECT '盐酥鸡', '高蛋白', 'health'
  UNION ALL SELECT '盐酥鸡', '开心', 'mood'
  UNION ALL SELECT '盐酥鸡', '下午茶', 'meal'
  UNION ALL SELECT '盐酥鸡', '夜宵', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 153 蚵仔煎：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '蚵仔煎' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '蚵仔煎', '小食', 'type'
  UNION ALL SELECT '蚵仔煎', '鲜', 'taste'
  UNION ALL SELECT '蚵仔煎', '开心', 'mood'
  UNION ALL SELECT '蚵仔煎', '午餐', 'meal'
  UNION ALL SELECT '蚵仔煎', '夜宵', 'meal'
  UNION ALL SELECT '蚵仔煎', '海鲜', 'ingredient'
  UNION ALL SELECT '蚵仔煎', '鸡蛋', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 154 珍珠奶茶：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '珍珠奶茶' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '珍珠奶茶', '饮品', 'type'
  UNION ALL SELECT '珍珠奶茶', '甜', 'taste'
  UNION ALL SELECT '珍珠奶茶', '开心', 'mood'
  UNION ALL SELECT '珍珠奶茶', '想解压', 'mood'
  UNION ALL SELECT '珍珠奶茶', '下午茶', 'meal'
  UNION ALL SELECT '珍珠奶茶', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 155 水果茶：5 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '水果茶' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '水果茶', '饮品', 'type'
  UNION ALL SELECT '水果茶', '酸甜', 'taste'
  UNION ALL SELECT '水果茶', '开心', 'mood'
  UNION ALL SELECT '水果茶', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 156 卤味拼盘：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '卤味拼盘' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '卤味拼盘', '小食', 'type'
  UNION ALL SELECT '卤味拼盘', '重口', 'taste'
  UNION ALL SELECT '卤味拼盘', '辣', 'taste'
  UNION ALL SELECT '卤味拼盘', '想解压', 'mood'
  UNION ALL SELECT '卤味拼盘', '开心', 'mood'
  UNION ALL SELECT '卤味拼盘', '下午茶', 'meal'
  UNION ALL SELECT '卤味拼盘', '夜宵', 'meal'
  UNION ALL SELECT '卤味拼盘', '内脏', 'ingredient'
  UNION ALL SELECT '卤味拼盘', '猪肉', 'ingredient'
  UNION ALL SELECT '卤味拼盘', '花生', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 157 臭豆腐：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '臭豆腐' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '臭豆腐', '小食', 'type'
  UNION ALL SELECT '臭豆腐', '重口', 'taste'
  UNION ALL SELECT '臭豆腐', '辣', 'taste'
  UNION ALL SELECT '臭豆腐', '油炸', 'health'
  UNION ALL SELECT '臭豆腐', '开心', 'mood'
  UNION ALL SELECT '臭豆腐', '想解压', 'mood'
  UNION ALL SELECT '臭豆腐', '下午茶', 'meal'
  UNION ALL SELECT '臭豆腐', '夜宵', 'meal'
  UNION ALL SELECT '臭豆腐', '葱', 'ingredient'
  UNION ALL SELECT '臭豆腐', '蒜', 'ingredient'
  UNION ALL SELECT '臭豆腐', '香菜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 158 铁板鱿鱼：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '铁板鱿鱼' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '铁板鱿鱼', '烧烤', 'type'
  UNION ALL SELECT '铁板鱿鱼', '重口', 'taste'
  UNION ALL SELECT '铁板鱿鱼', '辣', 'taste'
  UNION ALL SELECT '铁板鱿鱼', '高蛋白', 'health'
  UNION ALL SELECT '铁板鱿鱼', '开心', 'mood'
  UNION ALL SELECT '铁板鱿鱼', '下午茶', 'meal'
  UNION ALL SELECT '铁板鱿鱼', '夜宵', 'meal'
  UNION ALL SELECT '铁板鱿鱼', '海鲜', 'ingredient'
  UNION ALL SELECT '铁板鱿鱼', '香菜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 159 烤面筋：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '烤面筋' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '烤面筋', '烧烤', 'type'
  UNION ALL SELECT '烤面筋', '重口', 'taste'
  UNION ALL SELECT '烤面筋', '辣', 'taste'
  UNION ALL SELECT '烤面筋', '想解压', 'mood'
  UNION ALL SELECT '烤面筋', '下午茶', 'meal'
  UNION ALL SELECT '烤面筋', '夜宵', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 160 糖葫芦：5 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '糖葫芦' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '糖葫芦', '甜品', 'type'
  UNION ALL SELECT '糖葫芦', '酸甜', 'taste'
  UNION ALL SELECT '糖葫芦', '开心', 'mood'
  UNION ALL SELECT '糖葫芦', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 161 冰粉：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '冰粉' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '冰粉', '甜品', 'type'
  UNION ALL SELECT '冰粉', '甜', 'taste'
  UNION ALL SELECT '冰粉', '开心', 'mood'
  UNION ALL SELECT '冰粉', '想解压', 'mood'
  UNION ALL SELECT '冰粉', '下午茶', 'meal'
  UNION ALL SELECT '冰粉', '夜宵', 'meal'
  UNION ALL SELECT '冰粉', '花生', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 162 八宝粥：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '八宝粥' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '八宝粥', '粥', 'type'
  UNION ALL SELECT '八宝粥', '甜', 'taste'
  UNION ALL SELECT '八宝粥', '平静', 'mood'
  UNION ALL SELECT '八宝粥', '没胃口', 'mood'
  UNION ALL SELECT '八宝粥', '疲惫', 'mood'
  UNION ALL SELECT '八宝粥', '早餐', 'meal'
  UNION ALL SELECT '八宝粥', '下午茶', 'meal'
  UNION ALL SELECT '八宝粥', '花生', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 163 汤圆：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '汤圆' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '汤圆', '甜品', 'type'
  UNION ALL SELECT '汤圆', '甜', 'taste'
  UNION ALL SELECT '汤圆', '开心', 'mood'
  UNION ALL SELECT '汤圆', '想犒劳自己', 'mood'
  UNION ALL SELECT '汤圆', '疲惫', 'mood'
  UNION ALL SELECT '汤圆', '早餐', 'meal'
  UNION ALL SELECT '汤圆', '下午茶', 'meal'
  UNION ALL SELECT '汤圆', '花生', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 164 蛋炒饭：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '蛋炒饭' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '蛋炒饭', '饭', 'type'
  UNION ALL SELECT '蛋炒饭', '鲜', 'taste'
  UNION ALL SELECT '蛋炒饭', '开心', 'mood'
  UNION ALL SELECT '蛋炒饭', '没胃口', 'mood'
  UNION ALL SELECT '蛋炒饭', '午餐', 'meal'
  UNION ALL SELECT '蛋炒饭', '晚餐', 'meal'
  UNION ALL SELECT '蛋炒饭', '鸡蛋', 'ingredient'
  UNION ALL SELECT '蛋炒饭', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 165 泡面：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '泡面' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '泡面', '面', 'type'
  UNION ALL SELECT '泡面', '重口', 'taste'
  UNION ALL SELECT '泡面', '油炸', 'health'
  UNION ALL SELECT '泡面', '想解压', 'mood'
  UNION ALL SELECT '泡面', '低落', 'mood'
  UNION ALL SELECT '泡面', '早餐', 'meal'
  UNION ALL SELECT '泡面', '夜宵', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 166 凉拌黄瓜：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '凉拌黄瓜' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '凉拌黄瓜', '凉菜', 'type'
  UNION ALL SELECT '凉拌黄瓜', '清淡', 'taste'
  UNION ALL SELECT '凉拌黄瓜', '酸甜', 'taste'
  UNION ALL SELECT '凉拌黄瓜', '蔬菜', 'health'
  UNION ALL SELECT '凉拌黄瓜', '低脂', 'health'
  UNION ALL SELECT '凉拌黄瓜', '没胃口', 'mood'
  UNION ALL SELECT '凉拌黄瓜', '平静', 'mood'
  UNION ALL SELECT '凉拌黄瓜', '午餐', 'meal'
  UNION ALL SELECT '凉拌黄瓜', '晚餐', 'meal'
  UNION ALL SELECT '凉拌黄瓜', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 167 紫菜蛋花汤：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '紫菜蛋花汤' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '紫菜蛋花汤', '汤', 'type'
  UNION ALL SELECT '紫菜蛋花汤', '清淡', 'taste'
  UNION ALL SELECT '紫菜蛋花汤', '低脂', 'health'
  UNION ALL SELECT '紫菜蛋花汤', '没胃口', 'mood'
  UNION ALL SELECT '紫菜蛋花汤', '平静', 'mood'
  UNION ALL SELECT '紫菜蛋花汤', '疲惫', 'mood'
  UNION ALL SELECT '紫菜蛋花汤', '午餐', 'meal'
  UNION ALL SELECT '紫菜蛋花汤', '晚餐', 'meal'
  UNION ALL SELECT '紫菜蛋花汤', '鸡蛋', 'ingredient'
  UNION ALL SELECT '紫菜蛋花汤', '海鲜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 168 番茄蛋汤：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '番茄蛋汤' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '番茄蛋汤', '汤', 'type'
  UNION ALL SELECT '番茄蛋汤', '清淡', 'taste'
  UNION ALL SELECT '番茄蛋汤', '酸甜', 'taste'
  UNION ALL SELECT '番茄蛋汤', '低脂', 'health'
  UNION ALL SELECT '番茄蛋汤', '没胃口', 'mood'
  UNION ALL SELECT '番茄蛋汤', '疲惫', 'mood'
  UNION ALL SELECT '番茄蛋汤', '午餐', 'meal'
  UNION ALL SELECT '番茄蛋汤', '晚餐', 'meal'
  UNION ALL SELECT '番茄蛋汤', '鸡蛋', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;


-- ============================================================
-- 四、新菜的可调项 dish_options（每组第一个值为默认，extra_price 全 0）
-- ============================================================
-- 麻婆豆腐：spicy_level 3 = 3 行
INSERT IGNORE INTO dish_options (dish_id, option_name, option_value, is_default, extra_price)
SELECT d.id, m.option_name, m.option_value, m.is_default, 0 FROM (
            SELECT 'spicy_level' AS option_name, '微辣' AS option_value, 1 AS is_default
  UNION ALL SELECT 'spicy_level', '中辣', 0
  UNION ALL SELECT 'spicy_level', '重辣', 0
) m JOIN dishes d ON d.name = '麻婆豆腐';

-- 回锅肉：spicy_level 3 = 3 行
INSERT IGNORE INTO dish_options (dish_id, option_name, option_value, is_default, extra_price)
SELECT d.id, m.option_name, m.option_value, m.is_default, 0 FROM (
            SELECT 'spicy_level' AS option_name, '微辣' AS option_value, 1 AS is_default
  UNION ALL SELECT 'spicy_level', '中辣', 0
  UNION ALL SELECT 'spicy_level', '重辣', 0
) m JOIN dishes d ON d.name = '回锅肉';

-- 水煮鱼：spicy_level 3 = 3 行
INSERT IGNORE INTO dish_options (dish_id, option_name, option_value, is_default, extra_price)
SELECT d.id, m.option_name, m.option_value, m.is_default, 0 FROM (
            SELECT 'spicy_level' AS option_name, '微辣' AS option_value, 1 AS is_default
  UNION ALL SELECT 'spicy_level', '中辣', 0
  UNION ALL SELECT 'spicy_level', '重辣', 0
) m JOIN dishes d ON d.name = '水煮鱼';

-- 水煮肉片：spicy_level 3 = 3 行
INSERT IGNORE INTO dish_options (dish_id, option_name, option_value, is_default, extra_price)
SELECT d.id, m.option_name, m.option_value, m.is_default, 0 FROM (
            SELECT 'spicy_level' AS option_name, '微辣' AS option_value, 1 AS is_default
  UNION ALL SELECT 'spicy_level', '中辣', 0
  UNION ALL SELECT 'spicy_level', '重辣', 0
) m JOIN dishes d ON d.name = '水煮肉片';

-- 毛血旺：spicy_level 3 = 3 行
INSERT IGNORE INTO dish_options (dish_id, option_name, option_value, is_default, extra_price)
SELECT d.id, m.option_name, m.option_value, m.is_default, 0 FROM (
            SELECT 'spicy_level' AS option_name, '微辣' AS option_value, 1 AS is_default
  UNION ALL SELECT 'spicy_level', '中辣', 0
  UNION ALL SELECT 'spicy_level', '重辣', 0
) m JOIN dishes d ON d.name = '毛血旺';

-- 辣子鸡：spicy_level 3 = 3 行
INSERT IGNORE INTO dish_options (dish_id, option_name, option_value, is_default, extra_price)
SELECT d.id, m.option_name, m.option_value, m.is_default, 0 FROM (
            SELECT 'spicy_level' AS option_name, '微辣' AS option_value, 1 AS is_default
  UNION ALL SELECT 'spicy_level', '中辣', 0
  UNION ALL SELECT 'spicy_level', '重辣', 0
) m JOIN dishes d ON d.name = '辣子鸡';

-- 夫妻肺片：spicy_level 3 = 3 行
INSERT IGNORE INTO dish_options (dish_id, option_name, option_value, is_default, extra_price)
SELECT d.id, m.option_name, m.option_value, m.is_default, 0 FROM (
            SELECT 'spicy_level' AS option_name, '微辣' AS option_value, 1 AS is_default
  UNION ALL SELECT 'spicy_level', '中辣', 0
  UNION ALL SELECT 'spicy_level', '重辣', 0
) m JOIN dishes d ON d.name = '夫妻肺片';

-- 口水鸡：spicy_level 3 = 3 行
INSERT IGNORE INTO dish_options (dish_id, option_name, option_value, is_default, extra_price)
SELECT d.id, m.option_name, m.option_value, m.is_default, 0 FROM (
            SELECT 'spicy_level' AS option_name, '微辣' AS option_value, 1 AS is_default
  UNION ALL SELECT 'spicy_level', '中辣', 0
  UNION ALL SELECT 'spicy_level', '重辣', 0
) m JOIN dishes d ON d.name = '口水鸡';

-- 酸菜鱼：spicy_level 3 = 3 行
INSERT IGNORE INTO dish_options (dish_id, option_name, option_value, is_default, extra_price)
SELECT d.id, m.option_name, m.option_value, m.is_default, 0 FROM (
            SELECT 'spicy_level' AS option_name, '微辣' AS option_value, 1 AS is_default
  UNION ALL SELECT 'spicy_level', '中辣', 0
  UNION ALL SELECT 'spicy_level', '重辣', 0
) m JOIN dishes d ON d.name = '酸菜鱼';

-- 农家小炒肉：spicy_level 3 = 3 行
INSERT IGNORE INTO dish_options (dish_id, option_name, option_value, is_default, extra_price)
SELECT d.id, m.option_name, m.option_value, m.is_default, 0 FROM (
            SELECT 'spicy_level' AS option_name, '微辣' AS option_value, 1 AS is_default
  UNION ALL SELECT 'spicy_level', '中辣', 0
  UNION ALL SELECT 'spicy_level', '重辣', 0
) m JOIN dishes d ON d.name = '农家小炒肉';

-- 小炒黄牛肉：spicy_level 3 = 3 行
INSERT IGNORE INTO dish_options (dish_id, option_name, option_value, is_default, extra_price)
SELECT d.id, m.option_name, m.option_value, m.is_default, 0 FROM (
            SELECT 'spicy_level' AS option_name, '微辣' AS option_value, 1 AS is_default
  UNION ALL SELECT 'spicy_level', '中辣', 0
  UNION ALL SELECT 'spicy_level', '重辣', 0
) m JOIN dishes d ON d.name = '小炒黄牛肉';

-- 重庆小面：spicy_level 3 + cilantro 2 = 5 行
INSERT IGNORE INTO dish_options (dish_id, option_name, option_value, is_default, extra_price)
SELECT d.id, m.option_name, m.option_value, m.is_default, 0 FROM (
            SELECT 'spicy_level' AS option_name, '微辣' AS option_value, 1 AS is_default
  UNION ALL SELECT 'spicy_level', '中辣', 0
  UNION ALL SELECT 'spicy_level', '重辣', 0
  UNION ALL SELECT 'cilantro', '要香菜', 1
  UNION ALL SELECT 'cilantro', '免香菜', 0
) m JOIN dishes d ON d.name = '重庆小面';

-- 担担面：spicy_level 3 + cilantro 2 = 5 行
INSERT IGNORE INTO dish_options (dish_id, option_name, option_value, is_default, extra_price)
SELECT d.id, m.option_name, m.option_value, m.is_default, 0 FROM (
            SELECT 'spicy_level' AS option_name, '微辣' AS option_value, 1 AS is_default
  UNION ALL SELECT 'spicy_level', '中辣', 0
  UNION ALL SELECT 'spicy_level', '重辣', 0
  UNION ALL SELECT 'cilantro', '要香菜', 1
  UNION ALL SELECT 'cilantro', '免香菜', 0
) m JOIN dishes d ON d.name = '担担面';

-- 红油抄手：spicy_level 3 = 3 行
INSERT IGNORE INTO dish_options (dish_id, option_name, option_value, is_default, extra_price)
SELECT d.id, m.option_name, m.option_value, m.is_default, 0 FROM (
            SELECT 'spicy_level' AS option_name, '微辣' AS option_value, 1 AS is_default
  UNION ALL SELECT 'spicy_level', '中辣', 0
  UNION ALL SELECT 'spicy_level', '重辣', 0
) m JOIN dishes d ON d.name = '红油抄手';

-- 冒菜：spicy_level 3 = 3 行
INSERT IGNORE INTO dish_options (dish_id, option_name, option_value, is_default, extra_price)
SELECT d.id, m.option_name, m.option_value, m.is_default, 0 FROM (
            SELECT 'spicy_level' AS option_name, '微辣' AS option_value, 1 AS is_default
  UNION ALL SELECT 'spicy_level', '中辣', 0
  UNION ALL SELECT 'spicy_level', '重辣', 0
) m JOIN dishes d ON d.name = '冒菜';

-- 串串香：spicy_level 3 = 3 行
INSERT IGNORE INTO dish_options (dish_id, option_name, option_value, is_default, extra_price)
SELECT d.id, m.option_name, m.option_value, m.is_default, 0 FROM (
            SELECT 'spicy_level' AS option_name, '微辣' AS option_value, 1 AS is_default
  UNION ALL SELECT 'spicy_level', '中辣', 0
  UNION ALL SELECT 'spicy_level', '重辣', 0
) m JOIN dishes d ON d.name = '串串香';

-- 钵钵鸡：spicy_level 3 = 3 行
INSERT IGNORE INTO dish_options (dish_id, option_name, option_value, is_default, extra_price)
SELECT d.id, m.option_name, m.option_value, m.is_default, 0 FROM (
            SELECT 'spicy_level' AS option_name, '微辣' AS option_value, 1 AS is_default
  UNION ALL SELECT 'spicy_level', '中辣', 0
  UNION ALL SELECT 'spicy_level', '重辣', 0
) m JOIN dishes d ON d.name = '钵钵鸡';

-- 麻辣小龙虾：spicy_level 3 = 3 行
INSERT IGNORE INTO dish_options (dish_id, option_name, option_value, is_default, extra_price)
SELECT d.id, m.option_name, m.option_value, m.is_default, 0 FROM (
            SELECT 'spicy_level' AS option_name, '微辣' AS option_value, 1 AS is_default
  UNION ALL SELECT 'spicy_level', '中辣', 0
  UNION ALL SELECT 'spicy_level', '重辣', 0
) m JOIN dishes d ON d.name = '麻辣小龙虾';

-- 香辣虾：spicy_level 3 = 3 行
INSERT IGNORE INTO dish_options (dish_id, option_name, option_value, is_default, extra_price)
SELECT d.id, m.option_name, m.option_value, m.is_default, 0 FROM (
            SELECT 'spicy_level' AS option_name, '微辣' AS option_value, 1 AS is_default
  UNION ALL SELECT 'spicy_level', '中辣', 0
  UNION ALL SELECT 'spicy_level', '重辣', 0
) m JOIN dishes d ON d.name = '香辣虾';

-- 川渝麻辣火锅：soup_base 2 + spicy_level 3 = 5 行
INSERT IGNORE INTO dish_options (dish_id, option_name, option_value, is_default, extra_price)
SELECT d.id, m.option_name, m.option_value, m.is_default, 0 FROM (
            SELECT 'soup_base' AS option_name, '鸳鸯锅' AS option_value, 1 AS is_default
  UNION ALL SELECT 'soup_base', '全红锅', 0
  UNION ALL SELECT 'spicy_level', '微辣', 1
  UNION ALL SELECT 'spicy_level', '中辣', 0
  UNION ALL SELECT 'spicy_level', '重辣', 0
) m JOIN dishes d ON d.name = '川渝麻辣火锅';

-- 白切鸡：sauce 2 = 2 行
INSERT IGNORE INTO dish_options (dish_id, option_name, option_value, is_default, extra_price)
SELECT d.id, m.option_name, m.option_value, m.is_default, 0 FROM (
            SELECT 'sauce' AS option_name, '姜葱' AS option_value, 1 AS is_default
  UNION ALL SELECT 'sauce', '酱油', 0
) m JOIN dishes d ON d.name = '白切鸡';

-- 白灼虾：sauce 2 = 2 行
INSERT IGNORE INTO dish_options (dish_id, option_name, option_value, is_default, extra_price)
SELECT d.id, m.option_name, m.option_value, m.is_default, 0 FROM (
            SELECT 'sauce' AS option_name, '酱油' AS option_value, 1 AS is_default
  UNION ALL SELECT 'sauce', '芥末', 0
) m JOIN dishes d ON d.name = '白灼虾';

-- 肠粉：sauce 2 = 2 行
INSERT IGNORE INTO dish_options (dish_id, option_name, option_value, is_default, extra_price)
SELECT d.id, m.option_name, m.option_value, m.is_default, 0 FROM (
            SELECT 'sauce' AS option_name, '酱油' AS option_value, 1 AS is_default
  UNION ALL SELECT 'sauce', '辣酱', 0
) m JOIN dishes d ON d.name = '肠粉';

-- 潮汕牛肉火锅：soup_base 2 + sauce 2 = 4 行
INSERT IGNORE INTO dish_options (dish_id, option_name, option_value, is_default, extra_price)
SELECT d.id, m.option_name, m.option_value, m.is_default, 0 FROM (
            SELECT 'soup_base' AS option_name, '清汤' AS option_value, 1 AS is_default
  UNION ALL SELECT 'soup_base', '牛骨汤', 0
  UNION ALL SELECT 'sauce', '沙茶酱', 1
  UNION ALL SELECT 'sauce', '酱油', 0
) m JOIN dishes d ON d.name = '潮汕牛肉火锅';

-- 炸酱面：portion 2 = 2 行
INSERT IGNORE INTO dish_options (dish_id, option_name, option_value, is_default, extra_price)
SELECT d.id, m.option_name, m.option_value, m.is_default, 0 FROM (
            SELECT 'portion' AS option_name, '面多' AS option_value, 1 AS is_default
  UNION ALL SELECT 'portion', '面少', 0
) m JOIN dishes d ON d.name = '炸酱面';

-- 打卤面：portion 2 = 2 行
INSERT IGNORE INTO dish_options (dish_id, option_name, option_value, is_default, extra_price)
SELECT d.id, m.option_name, m.option_value, m.is_default, 0 FROM (
            SELECT 'portion' AS option_name, '面多' AS option_value, 1 AS is_default
  UNION ALL SELECT 'portion', '面少', 0
) m JOIN dishes d ON d.name = '打卤面';

-- 刀削面：spicy_level 3 = 3 行
INSERT IGNORE INTO dish_options (dish_id, option_name, option_value, is_default, extra_price)
SELECT d.id, m.option_name, m.option_value, m.is_default, 0 FROM (
            SELECT 'spicy_level' AS option_name, '不辣' AS option_value, 1 AS is_default
  UNION ALL SELECT 'spicy_level', '微辣', 0
  UNION ALL SELECT 'spicy_level', '中辣', 0
) m JOIN dishes d ON d.name = '刀削面';

-- 油泼面：spicy_level 3 = 3 行
INSERT IGNORE INTO dish_options (dish_id, option_name, option_value, is_default, extra_price)
SELECT d.id, m.option_name, m.option_value, m.is_default, 0 FROM (
            SELECT 'spicy_level' AS option_name, '微辣' AS option_value, 1 AS is_default
  UNION ALL SELECT 'spicy_level', '中辣', 0
  UNION ALL SELECT 'spicy_level', '重辣', 0
) m JOIN dishes d ON d.name = '油泼面';

-- 凉皮：spicy_level 3 = 3 行
INSERT IGNORE INTO dish_options (dish_id, option_name, option_value, is_default, extra_price)
SELECT d.id, m.option_name, m.option_value, m.is_default, 0 FROM (
            SELECT 'spicy_level' AS option_name, '微辣' AS option_value, 1 AS is_default
  UNION ALL SELECT 'spicy_level', '中辣', 0
  UNION ALL SELECT 'spicy_level', '重辣', 0
) m JOIN dishes d ON d.name = '凉皮';

-- 羊肉串：spicy_level 3 = 3 行
INSERT IGNORE INTO dish_options (dish_id, option_name, option_value, is_default, extra_price)
SELECT d.id, m.option_name, m.option_value, m.is_default, 0 FROM (
            SELECT 'spicy_level' AS option_name, '微辣' AS option_value, 1 AS is_default
  UNION ALL SELECT 'spicy_level', '中辣', 0
  UNION ALL SELECT 'spicy_level', '重辣', 0
) m JOIN dishes d ON d.name = '羊肉串';

-- 新疆大盘鸡：spicy_level 3 = 3 行
INSERT IGNORE INTO dish_options (dish_id, option_name, option_value, is_default, extra_price)
SELECT d.id, m.option_name, m.option_value, m.is_default, 0 FROM (
            SELECT 'spicy_level' AS option_name, '微辣' AS option_value, 1 AS is_default
  UNION ALL SELECT 'spicy_level', '中辣', 0
  UNION ALL SELECT 'spicy_level', '重辣', 0
) m JOIN dishes d ON d.name = '新疆大盘鸡';

-- 过油肉拌面：portion 2 = 2 行
INSERT IGNORE INTO dish_options (dish_id, option_name, option_value, is_default, extra_price)
SELECT d.id, m.option_name, m.option_value, m.is_default, 0 FROM (
            SELECT 'portion' AS option_name, '面多' AS option_value, 1 AS is_default
  UNION ALL SELECT 'portion', '面少', 0
) m JOIN dishes d ON d.name = '过油肉拌面';

-- 羊蝎子火锅：soup_base 2 = 2 行
INSERT IGNORE INTO dish_options (dish_id, option_name, option_value, is_default, extra_price)
SELECT d.id, m.option_name, m.option_value, m.is_default, 0 FROM (
            SELECT 'soup_base' AS option_name, '清汤' AS option_value, 1 AS is_default
  UNION ALL SELECT 'soup_base', '麻辣', 0
) m JOIN dishes d ON d.name = '羊蝎子火锅';

-- 云南小锅米线：spicy_level 3 = 3 行
INSERT IGNORE INTO dish_options (dish_id, option_name, option_value, is_default, extra_price)
SELECT d.id, m.option_name, m.option_value, m.is_default, 0 FROM (
            SELECT 'spicy_level' AS option_name, '微辣' AS option_value, 1 AS is_default
  UNION ALL SELECT 'spicy_level', '中辣', 0
  UNION ALL SELECT 'spicy_level', '重辣', 0
) m JOIN dishes d ON d.name = '云南小锅米线';

-- 日式豚骨拉面：soup_base 2 + portion 2 = 4 行
INSERT IGNORE INTO dish_options (dish_id, option_name, option_value, is_default, extra_price)
SELECT d.id, m.option_name, m.option_value, m.is_default, 0 FROM (
            SELECT 'soup_base' AS option_name, '豚骨' AS option_value, 1 AS is_default
  UNION ALL SELECT 'soup_base', '酱油', 0
  UNION ALL SELECT 'portion', '面多', 1
  UNION ALL SELECT 'portion', '面少', 0
) m JOIN dishes d ON d.name = '日式豚骨拉面';

-- 寿喜锅：soup_base 2 = 2 行
INSERT IGNORE INTO dish_options (dish_id, option_name, option_value, is_default, extra_price)
SELECT d.id, m.option_name, m.option_value, m.is_default, 0 FROM (
            SELECT 'soup_base' AS option_name, '寿喜' AS option_value, 1 AS is_default
  UNION ALL SELECT 'soup_base', '昆布', 0
) m JOIN dishes d ON d.name = '寿喜锅';

-- 韩式炸鸡：sauce 3 = 3 行
INSERT IGNORE INTO dish_options (dish_id, option_name, option_value, is_default, extra_price)
SELECT d.id, m.option_name, m.option_value, m.is_default, 0 FROM (
            SELECT 'sauce' AS option_name, '原味' AS option_value, 1 AS is_default
  UNION ALL SELECT 'sauce', '甜辣', 0
  UNION ALL SELECT 'sauce', '芝士', 0
) m JOIN dishes d ON d.name = '韩式炸鸡';

-- 部队锅：spicy_level 3 = 3 行
INSERT IGNORE INTO dish_options (dish_id, option_name, option_value, is_default, extra_price)
SELECT d.id, m.option_name, m.option_value, m.is_default, 0 FROM (
            SELECT 'spicy_level' AS option_name, '微辣' AS option_value, 1 AS is_default
  UNION ALL SELECT 'spicy_level', '中辣', 0
  UNION ALL SELECT 'spicy_level', '重辣', 0
) m JOIN dishes d ON d.name = '部队锅';

-- 炒年糕：spicy_level 3 = 3 行
INSERT IGNORE INTO dish_options (dish_id, option_name, option_value, is_default, extra_price)
SELECT d.id, m.option_name, m.option_value, m.is_default, 0 FROM (
            SELECT 'spicy_level' AS option_name, '微辣' AS option_value, 1 AS is_default
  UNION ALL SELECT 'spicy_level', '中辣', 0
  UNION ALL SELECT 'spicy_level', '重辣', 0
) m JOIN dishes d ON d.name = '炒年糕';

-- 菲力牛排：sauce 2 = 2 行
INSERT IGNORE INTO dish_options (dish_id, option_name, option_value, is_default, extra_price)
SELECT d.id, m.option_name, m.option_value, m.is_default, 0 FROM (
            SELECT 'sauce' AS option_name, '黑椒汁' AS option_value, 1 AS is_default
  UNION ALL SELECT 'sauce', '蘑菇汁', 0
) m JOIN dishes d ON d.name = '菲力牛排';

-- 越南牛肉河粉：cilantro 2 = 2 行
INSERT IGNORE INTO dish_options (dish_id, option_name, option_value, is_default, extra_price)
SELECT d.id, m.option_name, m.option_value, m.is_default, 0 FROM (
            SELECT 'cilantro' AS option_name, '要香菜' AS option_value, 1 AS is_default
  UNION ALL SELECT 'cilantro', '免香菜', 0
) m JOIN dishes d ON d.name = '越南牛肉河粉';

-- 珍珠奶茶：sugar 3 = 3 行
INSERT IGNORE INTO dish_options (dish_id, option_name, option_value, is_default, extra_price)
SELECT d.id, m.option_name, m.option_value, m.is_default, 0 FROM (
            SELECT 'sugar' AS option_name, '全糖' AS option_value, 1 AS is_default
  UNION ALL SELECT 'sugar', '半糖', 0
  UNION ALL SELECT 'sugar', '无糖', 0
) m JOIN dishes d ON d.name = '珍珠奶茶';

-- 水果茶：sugar 3 = 3 行
INSERT IGNORE INTO dish_options (dish_id, option_name, option_value, is_default, extra_price)
SELECT d.id, m.option_name, m.option_value, m.is_default, 0 FROM (
            SELECT 'sugar' AS option_name, '全糖' AS option_value, 1 AS is_default
  UNION ALL SELECT 'sugar', '半糖', 0
  UNION ALL SELECT 'sugar', '无糖', 0
) m JOIN dishes d ON d.name = '水果茶';


-- ============================================================
-- 五、老菜 32 道的标签补齐（只增不减；均为词表内已有词）
-- ============================================================
-- 三明治：3 个
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '三明治' AS dish_name, '鸡蛋' AS tag_name, 'ingredient' AS tag_cat
  UNION ALL SELECT '三明治', '牛奶', 'ingredient'
  UNION ALL SELECT '三明治', '猪肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 兰州拉面：7 个
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '兰州拉面' AS dish_name, '平静' AS tag_name, 'mood' AS tag_cat
  UNION ALL SELECT '兰州拉面', '开心', 'mood'
  UNION ALL SELECT '兰州拉面', '牛羊肉', 'ingredient'
  UNION ALL SELECT '兰州拉面', '香菜', 'ingredient'
  UNION ALL SELECT '兰州拉面', '萝卜', 'ingredient'
  UNION ALL SELECT '兰州拉面', '清淡', 'taste'
  UNION ALL SELECT '兰州拉面', '鲜', 'taste'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 宫保鸡丁：3 个
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '宫保鸡丁' AS dish_name, '花生' AS tag_name, 'ingredient' AS tag_cat
  UNION ALL SELECT '宫保鸡丁', '葱', 'ingredient'
  UNION ALL SELECT '宫保鸡丁', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 寿司：4 个
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '寿司' AS dish_name, '饭' AS tag_name, 'type' AS tag_cat
  UNION ALL SELECT '寿司', '海鲜', 'ingredient'
  UNION ALL SELECT '寿司', '清淡', 'taste'
  UNION ALL SELECT '寿司', '鲜', 'taste'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 小笼包：1 个
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '小笼包' AS dish_name, '猪肉' AS tag_name, 'ingredient' AS tag_cat
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 小米粥：1 个
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '小米粥' AS dish_name, '疲惫' AS tag_name, 'mood' AS tag_cat
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 意式肉酱面：5 个
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '意式肉酱面' AS dish_name, '重口' AS tag_name, 'taste' AS tag_cat
  UNION ALL SELECT '意式肉酱面', '鲜', 'taste'
  UNION ALL SELECT '意式肉酱面', '牛羊肉', 'ingredient'
  UNION ALL SELECT '意式肉酱面', '牛奶', 'ingredient'
  UNION ALL SELECT '意式肉酱面', '洋葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 扬州炒饭：4 个
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '扬州炒饭' AS dish_name, '鲜' AS tag_name, 'taste' AS tag_cat
  UNION ALL SELECT '扬州炒饭', '鸡蛋', 'ingredient'
  UNION ALL SELECT '扬州炒饭', '猪肉', 'ingredient'
  UNION ALL SELECT '扬州炒饭', '海鲜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 披萨：5 个
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '披萨' AS dish_name, '饼' AS tag_name, 'type' AS tag_cat
  UNION ALL SELECT '披萨', '牛奶', 'ingredient'
  UNION ALL SELECT '披萨', '猪肉', 'ingredient'
  UNION ALL SELECT '披萨', '重口', 'taste'
  UNION ALL SELECT '披萨', '鲜', 'taste'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 日式咖喱饭：3 个
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '日式咖喱饭' AS dish_name, '重口' AS tag_name, 'taste' AS tag_cat
  UNION ALL SELECT '日式咖喱饭', '洋葱', 'ingredient'
  UNION ALL SELECT '日式咖喱饭', '萝卜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 汉堡套餐：3 个
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '汉堡套餐' AS dish_name, '小食' AS tag_name, 'type' AS tag_cat
  UNION ALL SELECT '汉堡套餐', '牛奶', 'ingredient'
  UNION ALL SELECT '汉堡套餐', '重口', 'taste'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 沙拉：1 个
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '沙拉' AS dish_name, '清淡' AS tag_name, 'taste' AS tag_cat
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 清蒸鱼：4 个
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '清蒸鱼' AS dish_name, '海鲜' AS tag_name, 'ingredient' AS tag_cat
  UNION ALL SELECT '清蒸鱼', '葱', 'ingredient'
  UNION ALL SELECT '清蒸鱼', '姜', 'ingredient'
  UNION ALL SELECT '清蒸鱼', '疲惫', 'mood'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 炸串：1 个
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '炸串' AS dish_name, '香菜' AS tag_name, 'ingredient' AS tag_cat
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 炸鸡：1 个
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '炸鸡' AS dish_name, '重口' AS tag_name, 'taste' AS tag_cat
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 烤肉饭：2 个
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '烤肉饭' AS dish_name, '重口' AS tag_name, 'taste' AS tag_cat
  UNION ALL SELECT '烤肉饭', '猪肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 煎饼果子：4 个
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '煎饼果子' AS dish_name, '鲜' AS tag_name, 'taste' AS tag_cat
  UNION ALL SELECT '煎饼果子', '鸡蛋', 'ingredient'
  UNION ALL SELECT '煎饼果子', '香菜', 'ingredient'
  UNION ALL SELECT '煎饼果子', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 牛肉面：3 个
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '牛肉面' AS dish_name, '牛羊肉' AS tag_name, 'ingredient' AS tag_cat
  UNION ALL SELECT '牛肉面', '香菜', 'ingredient'
  UNION ALL SELECT '牛肉面', '萝卜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 番茄炒蛋：3 个
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '番茄炒蛋' AS dish_name, '鸡蛋' AS tag_name, 'ingredient' AS tag_cat
  UNION ALL SELECT '番茄炒蛋', '葱', 'ingredient'
  UNION ALL SELECT '番茄炒蛋', '疲惫', 'mood'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 番茄鸡蛋面：4 个
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '番茄鸡蛋面' AS dish_name, '酸甜' AS tag_name, 'taste' AS tag_cat
  UNION ALL SELECT '番茄鸡蛋面', '清淡', 'taste'
  UNION ALL SELECT '番茄鸡蛋面', '鸡蛋', 'ingredient'
  UNION ALL SELECT '番茄鸡蛋面', '疲惫', 'mood'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 皮蛋瘦肉粥：1 个
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '皮蛋瘦肉粥' AS dish_name, '疲惫' AS tag_name, 'mood' AS tag_cat
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 盖浇饭：3 个
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '盖浇饭' AS dish_name, '开心' AS tag_name, 'mood' AS tag_cat
  UNION ALL SELECT '盖浇饭', '没胃口', 'mood'
  UNION ALL SELECT '盖浇饭', '重口', 'taste'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 螺蛳粉：2 个
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '螺蛳粉' AS dish_name, '香菜' AS tag_name, 'ingredient' AS tag_cat
  UNION ALL SELECT '螺蛳粉', '花生', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 豆浆油条：1 个
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '豆浆油条' AS dish_name, '清淡' AS tag_name, 'taste' AS tag_cat
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 酸辣粉：3 个
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '酸辣粉' AS dish_name, '猪肉' AS tag_name, 'ingredient' AS tag_cat
  UNION ALL SELECT '酸辣粉', '香菜', 'ingredient'
  UNION ALL SELECT '酸辣粉', '花生', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 韩式拌饭：2 个
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '韩式拌饭' AS dish_name, '鸡蛋' AS tag_name, 'ingredient' AS tag_cat
  UNION ALL SELECT '韩式拌饭', '萝卜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 饺子：6 个
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '饺子' AS dish_name, '面' AS tag_name, 'type' AS tag_cat
  UNION ALL SELECT '饺子', '开心', 'mood'
  UNION ALL SELECT '饺子', '想犒劳自己', 'mood'
  UNION ALL SELECT '饺子', '猪肉', 'ingredient'
  UNION ALL SELECT '饺子', '葱', 'ingredient'
  UNION ALL SELECT '饺子', '鲜', 'taste'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 麻辣烫：1 个
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '麻辣烫' AS dish_name, '香菜' AS tag_name, 'ingredient' AS tag_cat
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 麻辣香锅：2 个
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '麻辣香锅' AS dish_name, '蒜' AS tag_name, 'ingredient' AS tag_cat
  UNION ALL SELECT '麻辣香锅', '香菜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 黄焖鸡米饭：6 个
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '黄焖鸡米饭' AS dish_name, '香菇' AS tag_name, 'ingredient' AS tag_cat
  UNION ALL SELECT '黄焖鸡米饭', '青椒', 'ingredient'
  UNION ALL SELECT '黄焖鸡米饭', '开心', 'mood'
  UNION ALL SELECT '黄焖鸡米饭', '想犒劳自己', 'mood'
  UNION ALL SELECT '黄焖鸡米饭', '重口', 'taste'
  UNION ALL SELECT '黄焖鸡米饭', '鲜', 'taste'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;


-- 统计（由生成脚本打印，见 gen_expand_200.py 输出）
-- 新菜 168 道 / 新菜 dish_tags 1588 行 / 可调项 127 行（涉及 43 道菜）/ 老菜补 89 行

