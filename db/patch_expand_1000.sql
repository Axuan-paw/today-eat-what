-- ============================================================
-- 扩菜 200 → 1000 道（新增 800 道；由 db/gen_expand_1000.py 生成，勿手改）
-- 日期：2026-12-30
--
-- 【性质】幂等补丁，可重复执行（INSERT IGNORE + 名称 JOIN，不写死 id；
--   不新增/修改/删除已有 200 道，不新增标签词，不新增可调项）：
--   dishes UNIQUE(name) / dish_tags 主键 (dish_id, tag_id)
-- 【内容】800 道新菜：每道 1 cuisine + 1 type + 1~3 taste + 0~2 health
--   + 1~2 mood + 1~3 meal + 0~4 ingredient
-- ============================================================

USE today_eat_what;

-- ============================================================
-- 一、800 道新菜（基础字段；价格/热量为估算参考值）
-- ============================================================
INSERT IGNORE INTO dishes (name, price, calories, spicy, heaviness, serving) VALUES
('泰式咖喱蟹', 88.00, 620, 2, 'heavy', 'share'),
('泰式绿咖喱鸡', 42.00, 560, 2, 'medium', 'share'),
('泰式红咖喱鸡', 42.00, 560, 2, 'medium', 'share'),
('泰式咖喱虾', 46.00, 520, 2, 'medium', 'share'),
('泰式柠檬鱼', 58.00, 420, 2, 'medium', 'share'),
('泰式香茅烤鸡', 48.00, 520, 1, 'medium', 'share'),
('泰式烤猪颈肉', 46.00, 560, 1, 'medium', 'share'),
('泰式烤肉串', 18.00, 320, 0, 'medium', 'single'),
('泰式虾饼', 28.00, 360, 0, 'medium', 'single'),
('泰式鱼饼', 24.00, 320, 1, 'medium', 'single'),
('泰式春卷', 18.00, 300, 0, 'light', 'single'),
('泰式芒果糯米饭', 22.00, 420, 0, 'light', 'single'),
('泰式椰奶冻', 20.00, 280, 0, 'light', 'single'),
('泰式芒果布丁', 18.00, 260, 0, 'light', 'single'),
('泰式奶茶', 14.00, 280, 0, 'light', 'single'),
('泰式绿奶茶', 14.00, 280, 0, 'light', 'single'),
('泰式柠檬茶', 12.00, 140, 0, 'light', 'single'),
('泰式椰子水', 12.00, 90, 0, 'light', 'single'),
('泰式青木瓜沙拉', 18.00, 160, 1, 'light', 'single'),
('泰式凉拌粉丝', 24.00, 260, 2, 'light', 'single'),
('泰式打抛饭', 26.00, 560, 2, 'medium', 'single'),
('泰式咖喱饭', 32.00, 560, 1, 'medium', 'single'),
('泰式烤鱼', 58.00, 520, 2, 'medium', 'share'),
('泰式船面', 22.00, 480, 1, 'medium', 'single'),
('泰式冬粉', 24.00, 420, 2, 'medium', 'single'),
('泰式炒粉丝', 22.00, 460, 1, 'medium', 'single'),
('越南鸡肉河粉', 24.00, 460, 0, 'light', 'single'),
('越南虾饼', 20.00, 260, 0, 'medium', 'single'),
('越南法棍', 18.00, 440, 0, 'medium', 'single'),
('越南烤肉米粉', 24.00, 460, 1, 'medium', 'single'),
('越南滴漏咖啡', 18.00, 180, 0, 'light', 'single'),
('越南甘蔗虾', 24.00, 280, 0, 'medium', 'single'),
('越南牛肉沙拉', 26.00, 280, 1, 'light', 'single'),
('越式炸春卷', 18.00, 300, 0, 'light', 'single'),
('越南莲藕沙拉', 16.00, 180, 0, 'light', 'single'),
('星洲辣椒蟹', 98.00, 620, 2, 'heavy', 'share'),
('新加坡叻沙', 32.00, 560, 2, 'heavy', 'single'),
('新加坡福建炒虾面', 30.00, 580, 1, 'medium', 'single'),
('新加坡咖喱鱼头', 68.00, 560, 2, 'heavy', 'share'),
('新加坡肉脞面', 22.00, 500, 1, 'medium', 'single'),
('新加坡炒萝卜糕', 18.00, 360, 0, 'medium', 'single'),
('马来炒粿条', 26.00, 600, 2, 'medium', 'single'),
('马来椰浆饭', 30.00, 640, 1, 'medium', 'single'),
('马来沙爹肉串', 28.00, 380, 1, 'medium', 'single'),
('马来煎蕊', 18.00, 320, 0, 'light', 'single'),
('马来拉茶', 14.00, 260, 0, 'light', 'single'),
('印尼炒饭', 28.00, 600, 1, 'medium', 'single'),
('印尼炒面', 24.00, 560, 1, 'medium', 'single'),
('印尼加多加多', 22.00, 320, 1, 'medium', 'single'),
('印尼牛肉丸汤', 26.00, 380, 0, 'medium', 'single'),
('美式松饼', 18.00, 420, 0, 'light', 'single'),
('华夫饼', 18.00, 440, 0, 'light', 'single'),
('肉桂卷', 14.00, 380, 0, 'light', 'single'),
('蓝莓麦芬', 12.00, 360, 0, 'light', 'single'),
('巧克力麦芬', 12.00, 420, 0, 'light', 'single'),
('司康', 10.00, 340, 0, 'medium', 'single'),
('布朗尼', 16.00, 420, 0, 'medium', 'single'),
('曲奇饼干', 10.00, 380, 0, 'light', 'single'),
('全麦面包', 8.00, 220, 0, 'medium', 'single'),
('法棍', 10.00, 260, 0, 'medium', 'single'),
('吐司煎蛋', 12.00, 300, 0, 'light', 'single'),
('班尼迪克蛋', 28.00, 420, 0, 'medium', 'single'),
('火腿芝士三明治', 22.00, 460, 0, 'medium', 'single'),
('俱乐部三明治', 28.00, 520, 0, 'medium', 'single'),
('培根鸡蛋堡', 18.00, 480, 0, 'medium', 'single'),
('贝果三明治', 20.00, 400, 0, 'medium', 'single'),
('早餐土豆饼', 12.00, 320, 0, 'medium', 'single'),
('燕麦粥', 10.00, 260, 0, 'light', 'single'),
('牛奶麦片', 8.00, 240, 0, 'light', 'single'),
('水果燕麦碗', 18.00, 280, 0, 'light', 'single'),
('希腊沙拉', 22.00, 220, 0, 'light', 'single'),
('田园沙拉', 18.00, 140, 0, 'light', 'single'),
('考伯沙拉', 32.00, 420, 0, 'medium', 'single'),
('华尔道夫沙拉', 26.00, 320, 0, 'light', 'single'),
('南瓜浓汤', 18.00, 220, 0, 'light', 'single'),
('番茄浓汤', 16.00, 180, 0, 'light', 'single'),
('罗宋汤', 24.00, 280, 0, 'medium', 'single'),
('洋葱汤', 20.00, 260, 0, 'medium', 'single'),
('海鲜浓汤', 36.00, 300, 0, 'medium', 'single'),
('蛤蜊浓汤', 32.00, 340, 0, 'medium', 'single'),
('玉米浓汤', 16.00, 220, 0, 'light', 'single'),
('西班牙冷汤', 14.00, 120, 0, 'light', 'single'),
('蒜香面包', 8.00, 260, 0, 'medium', 'single'),
('芝士焗蘑菇', 26.00, 320, 0, 'medium', 'single'),
('炸鸡翅', 16.00, 380, 0, 'medium', 'single'),
('西冷牛排', 98.00, 720, 0, 'medium', 'single'),
('肋眼牛排', 128.00, 820, 0, 'heavy', 'single'),
('黑椒牛排', 88.00, 680, 0, 'medium', 'single'),
('惠灵顿牛排', 168.00, 820, 0, 'heavy', 'single'),
('红酒炖牛肉', 68.00, 560, 0, 'heavy', 'single'),
('香煎羊排', 88.00, 660, 0, 'medium', 'single'),
('烤猪肋排', 78.00, 820, 0, 'heavy', 'share'),
('烤半鸡', 48.00, 620, 0, 'medium', 'single'),
('烤三文鱼', 68.00, 480, 0, 'medium', 'single'),
('香煎鳕鱼', 68.00, 380, 0, 'light', 'single'),
('香煎龙利鱼', 46.00, 360, 0, 'light', 'single'),
('烤鸡腿', 24.00, 480, 0, 'medium', 'single'),
('芝士汉堡', 32.00, 680, 0, 'medium', 'single'),
('牛肉汉堡', 30.00, 660, 0, 'medium', 'single'),
('炸鸡汉堡', 16.00, 640, 0, 'medium', 'single'),
('培根汉堡', 34.00, 720, 0, 'medium', 'single'),
('牛肉卷', 26.00, 480, 0, 'medium', 'single'),
('土豆泥', 12.00, 260, 0, 'light', 'single'),
('芝士焗土豆', 20.00, 360, 0, 'medium', 'single'),
('奶油培根意面', 38.00, 680, 0, 'heavy', 'single'),
('番茄海鲜意面', 42.00, 560, 0, 'medium', 'single'),
('青酱意面', 36.00, 600, 0, 'medium', 'single'),
('黑椒牛柳意面', 42.00, 640, 0, 'medium', 'single'),
('通心粉', 28.00, 520, 0, 'medium', 'single'),
('奶油蘑菇意面', 34.00, 640, 0, 'heavy', 'single'),
('玛格丽特披萨', 48.00, 620, 0, 'medium', 'share'),
('培根蘑菇披萨', 58.00, 720, 0, 'medium', 'share'),
('海鲜披萨', 68.00, 680, 0, 'medium', 'share'),
('榴莲披萨', 68.00, 760, 0, 'medium', 'share'),
('腊肠披萨', 56.00, 740, 0, 'medium', 'share'),
('法式咸派', 26.00, 460, 0, 'medium', 'single'),
('法式红酒鸡', 58.00, 560, 0, 'medium', 'single'),
('法式油封鸭腿', 68.00, 680, 0, 'medium', 'single'),
('德式烤猪肘', 88.00, 880, 0, 'heavy', 'share'),
('德式香肠', 28.00, 520, 0, 'medium', 'single'),
('意式海鲜烩饭', 48.00, 560, 0, 'medium', 'single'),
('意式蔬菜汤', 14.00, 140, 0, 'light', 'single'),
('意式生火腿蜜瓜', 36.00, 280, 0, 'light', 'single'),
('意式奶冻', 22.00, 300, 0, 'light', 'single'),
('焦糖布丁', 18.00, 320, 0, 'light', 'single'),
('巧克力熔岩蛋糕', 28.00, 440, 0, 'medium', 'single'),
('苹果派', 18.00, 380, 0, 'medium', 'single'),
('蓝莓芝士蛋糕', 26.00, 400, 0, 'medium', 'single'),
('纽约芝士蛋糕', 28.00, 440, 0, 'medium', 'single'),
('甜甜圈', 10.00, 360, 0, 'light', 'single'),
('冰淇淋', 12.00, 280, 0, 'light', 'single'),
('美式咖啡', 16.00, 40, 0, 'light', 'single'),
('拿铁咖啡', 20.00, 180, 0, 'light', 'single'),
('卡布奇诺', 20.00, 140, 0, 'light', 'single'),
('摩卡咖啡', 24.00, 280, 0, 'light', 'single'),
('鱼香茄子', 18.00, 420, 2, 'medium', 'single'),
('鱼香豆腐', 16.00, 360, 2, 'medium', 'single'),
('家常豆腐', 16.00, 380, 2, 'medium', 'single'),
('熊掌豆腐', 18.00, 420, 1, 'medium', 'single'),
('宫保虾仁', 48.00, 480, 1, 'medium', 'single'),
('干锅花菜', 26.00, 450, 2, 'heavy', 'single'),
('干锅肥肠', 38.00, 680, 3, 'heavy', 'share'),
('干锅鸡', 42.00, 640, 3, 'heavy', 'share'),
('干锅土豆片', 22.00, 480, 2, 'medium', 'single'),
('干锅茶树菇', 28.00, 460, 2, 'medium', 'single'),
('干锅千页豆腐', 24.00, 440, 2, 'medium', 'single'),
('回锅腊肉', 36.00, 720, 2, 'heavy', 'single'),
('豆花鱼', 42.00, 620, 3, 'heavy', 'share'),
('豆花牛肉', 46.00, 680, 3, 'heavy', 'share'),
('自贡冷吃兔', 42.00, 460, 4, 'medium', 'single'),
('鲜锅兔', 48.00, 560, 4, 'heavy', 'share'),
('跳水蛙', 52.00, 520, 4, 'heavy', 'share'),
('冷锅鱼', 68.00, 820, 4, 'heavy', 'share'),
('双椒鸡', 38.00, 580, 3, 'heavy', 'share'),
('青椒鸡', 36.00, 560, 2, 'medium', 'share'),
('盐煎肉', 26.00, 620, 2, 'heavy', 'single'),
('蒜苔肉丝', 22.00, 460, 1, 'medium', 'single'),
('青椒肉丝', 20.00, 440, 1, 'medium', 'single'),
('木耳肉片', 20.00, 440, 1, 'medium', 'single'),
('泡椒牛蛙', 48.00, 520, 4, 'heavy', 'share'),
('泡椒猪肝', 26.00, 420, 3, 'medium', 'single'),
('火爆腰花', 32.00, 440, 3, 'heavy', 'single'),
('火爆黄喉', 34.00, 400, 3, 'medium', 'single'),
('水煮牛蛙', 52.00, 600, 4, 'heavy', 'share'),
('万州烤鱼', 68.00, 780, 3, 'heavy', 'share'),
('豆豉烤鱼', 68.00, 740, 1, 'heavy', 'share'),
('香辣烤鱼', 68.00, 800, 3, 'heavy', 'share'),
('芋儿鸡', 42.00, 640, 2, 'heavy', 'share'),
('重庆鸡公煲', 46.00, 720, 2, 'heavy', 'share'),
('烧鸡公', 48.00, 760, 3, 'heavy', 'share'),
('啤酒鸭', 42.00, 720, 1, 'heavy', 'share'),
('辣子肥肠', 38.00, 640, 4, 'heavy', 'share'),
('川味香辣蟹', 88.00, 620, 4, 'heavy', 'share'),
('泡椒鸡杂', 28.00, 420, 3, 'medium', 'single'),
('蒜香排骨', 32.00, 580, 1, 'medium', 'single'),
('蒜泥茄子', 12.00, 180, 2, 'light', 'single'),
('红油耳丝', 22.00, 260, 2, 'light', 'single'),
('麻辣牛肉干', 26.00, 300, 3, 'light', 'single'),
('麻辣豆干', 8.00, 160, 2, 'light', 'single'),
('四川泡菜', 6.00, 90, 2, 'light', 'single'),
('酸辣蕨根粉', 12.00, 220, 2, 'light', 'single'),
('川北凉粉', 10.00, 200, 2, 'light', 'single'),
('伤心凉粉', 10.00, 210, 3, 'light', 'single'),
('红油凉面', 12.00, 460, 2, 'light', 'single'),
('鸡丝凉面', 14.00, 440, 2, 'light', 'single'),
('宜宾燃面', 14.00, 520, 2, 'medium', 'single'),
('甜水面', 12.00, 480, 1, 'medium', 'single'),
('钟水饺', 14.00, 380, 1, 'medium', 'single'),
('肥肠粉', 18.00, 460, 2, 'medium', 'single'),
('绵阳米粉', 13.00, 420, 2, 'medium', 'single'),
('南充米粉', 12.00, 420, 1, 'medium', 'single'),
('三大炮', 10.00, 360, 0, 'light', 'single'),
('糖油果子', 8.00, 340, 0, 'light', 'single'),
('蛋烘糕', 8.00, 260, 0, 'light', 'single'),
('叶儿粑', 8.00, 280, 0, 'medium', 'single'),
('凉糕', 8.00, 220, 0, 'light', 'single'),
('凉虾', 8.00, 200, 0, 'light', 'single'),
('红糖糍粑', 8.00, 380, 0, 'light', 'single'),
('乐山甜皮鸭', 38.00, 520, 0, 'medium', 'single'),
('樟茶鸭', 58.00, 620, 0, 'medium', 'share'),
('麻辣兔头', 18.00, 260, 4, 'medium', 'single'),
('麻辣鸭头', 18.00, 270, 4, 'medium', 'single'),
('麻辣鸭脖', 16.00, 240, 4, 'light', 'single'),
('川味腊肠', 28.00, 420, 1, 'medium', 'single'),
('四川腊肉', 32.00, 560, 1, 'medium', 'single'),
('九宫格火锅', 98.00, 1100, 5, 'heavy', 'share'),
('美蛙鱼头火锅', 88.00, 900, 4, 'heavy', 'share'),
('鱼头火锅', 78.00, 860, 3, 'heavy', 'share'),
('冷锅串串', 42.00, 680, 4, 'heavy', 'share'),
('连锅汤', 32.00, 460, 1, 'light', 'share'),
('开水白菜', 48.00, 260, 0, 'light', 'single'),
('酸萝卜老鸭汤', 48.00, 520, 0, 'medium', 'share'),
('老妈蹄花', 36.00, 620, 0, 'medium', 'single'),
('豆花饭', 14.00, 450, 2, 'medium', 'single'),
('腊肉炒饭', 18.00, 580, 1, 'medium', 'single'),
('香肠炒饭', 18.00, 560, 1, 'medium', 'single'),
('豌杂面', 15.00, 500, 2, 'medium', 'single'),
('火锅粉', 12.00, 460, 2, 'medium', 'single'),
('椒麻鸡', 26.00, 380, 2, 'medium', 'single'),
('藤椒鱼', 46.00, 620, 3, 'heavy', 'share'),
('藤椒鸡', 30.00, 400, 2, 'medium', 'single'),
('冒烤鸭', 42.00, 640, 3, 'heavy', 'share'),
('麻辣拌', 16.00, 420, 3, 'medium', 'single'),
('冷吃牛肉', 38.00, 340, 3, 'medium', 'single'),
('卤鸡爪', 14.00, 220, 2, 'light', 'single'),
('剁椒金针菇', 16.00, 180, 2, 'light', 'single'),
('剁椒蒸排骨', 34.00, 520, 2, 'medium', 'single'),
('小炒腊肉', 34.00, 660, 2, 'heavy', 'single'),
('腊味合蒸', 46.00, 720, 1, 'heavy', 'share'),
('湘西腊肉', 38.00, 680, 1, 'heavy', 'single'),
('小炒香干', 18.00, 320, 2, 'medium', 'single'),
('攸县香干', 20.00, 340, 2, 'medium', 'single'),
('永州血鸭', 48.00, 680, 3, 'heavy', 'share'),
('东安子鸡', 46.00, 560, 2, 'medium', 'share'),
('浏阳蒸菜', 18.00, 260, 2, 'light', 'single'),
('剁椒芋头', 16.00, 240, 2, 'light', 'single'),
('口味虾', 62.00, 520, 4, 'heavy', 'share'),
('糖油粑粑', 8.00, 330, 0, 'light', 'single'),
('姊妹团子', 9.00, 260, 0, 'light', 'single'),
('擂辣椒皮蛋', 14.00, 220, 2, 'medium', 'single'),
('擂辣椒茄子', 12.00, 180, 2, 'light', 'single'),
('虎皮青椒', 14.00, 220, 2, 'medium', 'single'),
('烟笋炒腊肉', 36.00, 640, 2, 'heavy', 'single'),
('腊八豆炒蛋', 16.00, 360, 1, 'medium', 'single'),
('粉蒸排骨', 32.00, 560, 1, 'medium', 'single'),
('脆皮烧肉', 48.00, 760, 0, 'heavy', 'share'),
('叉烧炒蛋', 26.00, 460, 0, 'medium', 'single'),
('豉油鸡', 42.00, 560, 0, 'medium', 'share'),
('葱油鸡', 40.00, 520, 0, 'medium', 'share'),
('盐焗鸡', 48.00, 560, 0, 'medium', 'share'),
('手撕鸡', 32.00, 420, 1, 'medium', 'single'),
('豉油皇鸡脚', 22.00, 260, 0, 'light', 'single'),
('白云猪手', 32.00, 380, 0, 'light', 'single'),
('柱侯牛腩', 46.00, 620, 1, 'heavy', 'share'),
('萝卜牛腩', 42.00, 600, 1, 'heavy', 'share'),
('牛腩煲', 52.00, 680, 1, 'heavy', 'share'),
('清汤牛腩', 46.00, 460, 0, 'light', 'share'),
('咖喱鱼蛋', 14.00, 260, 1, 'medium', 'single'),
('咖喱牛腩', 48.00, 640, 1, 'heavy', 'share'),
('梅菜扣肉', 42.00, 800, 0, 'heavy', 'share'),
('芋头扣肉', 42.00, 820, 0, 'heavy', 'share'),
('客家酿豆腐', 28.00, 400, 0, 'medium', 'single'),
('客家酿三宝', 30.00, 420, 0, 'medium', 'single'),
('梅菜蒸肉饼', 28.00, 480, 0, 'medium', 'single'),
('咸鱼肉饼', 28.00, 460, 0, 'medium', 'single'),
('蒸水蛋', 12.00, 180, 0, 'light', 'single'),
('三色蒸蛋', 18.00, 260, 0, 'light', 'single'),
('清蒸鲈鱼', 48.00, 360, 0, 'light', 'single'),
('豉汁蒸鱼', 46.00, 360, 0, 'light', 'single'),
('香煎黄花鱼', 48.00, 420, 0, 'medium', 'single'),
('蒜蓉蒸生蚝', 48.00, 260, 0, 'light', 'single'),
('姜葱炒蟹', 78.00, 460, 0, 'medium', 'share'),
('避风塘炒虾', 58.00, 520, 0, 'heavy', 'share'),
('椒盐濑尿虾', 68.00, 480, 1, 'heavy', 'share'),
('豉汁炒蚬', 38.00, 320, 1, 'medium', 'share'),
('豉油皇炒面', 22.00, 560, 0, 'medium', 'single'),
('星洲炒米粉', 24.00, 540, 1, 'medium', 'single'),
('湿炒牛河', 28.00, 640, 0, 'heavy', 'single'),
('炒贵刁', 26.00, 560, 0, 'medium', 'single'),
('广式炒饭', 22.00, 600, 0, 'medium', 'single'),
('福建炒饭', 28.00, 660, 0, 'medium', 'single'),
('腊味煲仔饭', 32.00, 680, 0, 'medium', 'single'),
('窝蛋牛肉饭', 30.00, 640, 0, 'medium', 'single'),
('滑蛋虾仁饭', 32.00, 580, 0, 'medium', 'single'),
('葡国鸡饭', 38.00, 700, 0, 'heavy', 'single'),
('咸鱼鸡粒炒饭', 28.00, 620, 0, 'medium', 'single'),
('生滚牛肉粥', 18.00, 320, 0, 'light', 'single'),
('鱼片粥', 18.00, 300, 0, 'light', 'single'),
('滑鸡粥', 16.00, 320, 0, 'light', 'single'),
('猪杂粥', 18.00, 360, 0, 'medium', 'single'),
('砂锅粥', 48.00, 360, 0, 'light', 'share'),
('例汤', 12.00, 180, 0, 'light', 'single'),
('老火靓汤', 28.00, 320, 0, 'light', 'single'),
('冬瓜排骨汤', 26.00, 300, 0, 'light', 'single'),
('霸王花排骨汤', 28.00, 300, 0, 'light', 'single'),
('豉汁凤爪', 18.00, 240, 0, 'light', 'single'),
('金钱肚', 22.00, 260, 0, 'medium', 'single'),
('糯米鸡', 16.00, 420, 0, 'medium', 'single'),
('萝卜糕', 10.00, 260, 0, 'medium', 'single'),
('芋头糕', 10.00, 280, 0, 'medium', 'single'),
('萝卜牛杂', 22.00, 340, 0, 'medium', 'single'),
('牛杂煲', 48.00, 620, 0, 'heavy', 'share'),
('鱼蛋粉', 18.00, 420, 0, 'medium', 'single'),
('牛腩云吞面', 26.00, 540, 0, 'medium', 'single'),
('炸两肠粉', 16.00, 460, 0, 'medium', 'single'),
('牛肉肠粉', 18.00, 420, 0, 'medium', 'single'),
('叉烧肠粉', 18.00, 440, 0, 'medium', 'single'),
('炸鲜奶', 14.00, 340, 0, 'light', 'single'),
('双皮奶', 16.00, 280, 0, 'light', 'single'),
('姜撞奶', 16.00, 260, 0, 'light', 'single'),
('芒果班戟', 22.00, 360, 0, 'light', 'single'),
('杨枝甘露', 24.00, 380, 0, 'light', 'single'),
('红豆沙', 14.00, 300, 0, 'light', 'single'),
('绿豆沙', 14.00, 260, 0, 'light', 'single'),
('芝麻糊', 14.00, 320, 0, 'light', 'single'),
('杏仁豆腐', 16.00, 220, 0, 'light', 'single'),
('龟苓膏', 16.00, 180, 0, 'light', 'single'),
('马蹄糕', 12.00, 240, 0, 'light', 'single'),
('菠萝包', 8.00, 340, 0, 'light', 'single'),
('鸡尾包', 8.00, 320, 0, 'light', 'single'),
('叉烧酥', 12.00, 320, 0, 'medium', 'single'),
('榴莲酥', 12.00, 360, 0, 'medium', 'single'),
('流沙包', 10.00, 300, 0, 'light', 'single'),
('奶黄包', 10.00, 280, 0, 'light', 'single'),
('莲蓉包', 10.00, 280, 0, 'light', 'single'),
('咸水角', 10.00, 280, 0, 'light', 'single'),
('广式春卷', 10.00, 240, 0, 'light', 'single'),
('炸云吞', 14.00, 280, 0, 'light', 'single'),
('蛋散', 10.00, 260, 0, 'light', 'single'),
('鸳鸯奶茶', 16.00, 320, 0, 'light', 'single'),
('冻柠茶', 14.00, 160, 0, 'light', 'single'),
('港式奶茶', 15.00, 280, 0, 'light', 'single'),
('咸柠七', 10.00, 140, 0, 'light', 'single'),
('红豆冰', 18.00, 320, 0, 'light', 'single'),
('菠萝油', 12.00, 420, 0, 'medium', 'single'),
('碗仔翅', 14.00, 220, 0, 'medium', 'single'),
('鸡蛋仔', 14.00, 380, 0, 'light', 'single'),
('格仔饼', 14.00, 360, 0, 'light', 'single'),
('鱼蛋', 12.00, 240, 0, 'light', 'single'),
('干蒸烧卖', 16.00, 300, 0, 'medium', 'single'),
('油焖春笋', 32.00, 240, 0, 'medium', 'single'),
('油焖大虾', 58.00, 380, 0, 'medium', 'share'),
('响油鳝糊', 48.00, 420, 0, 'medium', 'single'),
('清炒虾仁', 52.00, 280, 0, 'light', 'single'),
('虾仁豆腐', 28.00, 260, 0, 'light', 'single'),
('蟹黄豆腐', 42.00, 340, 0, 'medium', 'single'),
('砂锅鱼头', 58.00, 620, 0, 'medium', 'share'),
('红烧甩水', 48.00, 520, 0, 'heavy', 'single'),
('红烧肚档', 46.00, 500, 0, 'heavy', 'single'),
('腌笃鲜', 48.00, 560, 0, 'medium', 'share'),
('笋干老鸭煲', 58.00, 620, 0, 'medium', 'share'),
('清炖鸡汤', 38.00, 420, 0, 'light', 'share'),
('东坡肘子', 58.00, 900, 0, 'heavy', 'share'),
('无锡排骨', 48.00, 720, 0, 'heavy', 'share'),
('酱排骨', 42.00, 700, 0, 'heavy', 'share'),
('糖醋小排', 32.00, 520, 0, 'medium', 'single'),
('糖醋里脊', 28.00, 560, 0, 'medium', 'single'),
('苏式焖肉', 30.00, 640, 0, 'heavy', 'single'),
('酒香草头', 22.00, 180, 0, 'light', 'single'),
('莼菜银鱼羹', 28.00, 160, 0, 'light', 'single'),
('荷叶粉蒸肉', 34.00, 620, 0, 'medium', 'single'),
('霉干菜烧肉', 34.00, 680, 0, 'heavy', 'single'),
('茭白炒肉丝', 20.00, 380, 0, 'medium', 'single'),
('油面筋塞肉', 26.00, 460, 0, 'medium', 'single'),
('百叶包肉', 22.00, 400, 0, 'medium', 'single'),
('油豆腐烧肉', 26.00, 520, 0, 'medium', 'single'),
('素鸡', 18.00, 260, 0, 'medium', 'single'),
('四喜烤麸', 18.00, 320, 0, 'medium', 'single'),
('醉鸡', 32.00, 380, 0, 'light', 'single'),
('醉蟹', 48.00, 180, 0, 'light', 'single'),
('酱鸭', 38.00, 480, 0, 'medium', 'single'),
('糟卤毛豆', 10.00, 160, 0, 'light', 'single'),
('西湖牛肉羹', 32.00, 280, 0, 'light', 'single'),
('宋嫂鱼羹', 36.00, 300, 0, 'light', 'single'),
('荠菜豆腐羹', 22.00, 140, 0, 'light', 'single'),
('苏式汤面', 18.00, 460, 0, 'light', 'single'),
('焖肉面', 20.00, 540, 0, 'medium', 'single'),
('爆鱼面', 22.00, 520, 0, 'medium', 'single'),
('大排面', 20.00, 560, 0, 'medium', 'single'),
('虾爆鳝面', 36.00, 540, 0, 'medium', 'single'),
('腰花面', 24.00, 500, 0, 'medium', 'single'),
('小馄饨', 12.00, 280, 0, 'light', 'single'),
('菜肉大馄饨', 14.00, 340, 0, 'light', 'single'),
('蟹粉拌面', 42.00, 520, 0, 'medium', 'single'),
('三虾面', 68.00, 480, 0, 'light', 'single'),
('奥灶面', 22.00, 500, 0, 'medium', 'single'),
('无锡小笼包', 14.00, 380, 0, 'medium', 'single'),
('蟹黄汤包', 32.00, 420, 0, 'medium', 'single'),
('灌汤包', 16.00, 360, 0, 'medium', 'single'),
('苏式绿豆汤', 14.00, 240, 0, 'light', 'single'),
('桂花糖藕', 16.00, 300, 0, 'light', 'single'),
('桂花糖芋苗', 14.00, 260, 0, 'light', 'single'),
('赤豆元宵', 12.00, 300, 0, 'light', 'single'),
('酒酿饼', 8.00, 320, 0, 'light', 'single'),
('梅花糕', 8.00, 300, 0, 'light', 'single'),
('海棠糕', 8.00, 300, 0, 'light', 'single'),
('定胜糕', 8.00, 280, 0, 'light', 'single'),
('青团', 8.00, 300, 0, 'light', 'single'),
('条头糕', 8.00, 280, 0, 'light', 'single'),
('蟹壳黄', 6.00, 280, 0, 'medium', 'single'),
('葱油饼', 8.00, 320, 0, 'medium', 'single'),
('萝卜丝饼', 8.00, 260, 0, 'medium', 'single'),
('苏式月饼', 10.00, 380, 0, 'medium', 'single'),
('白粥', 4.00, 120, 0, 'light', 'single'),
('鸭血粉丝汤', 16.00, 320, 0, 'medium', 'single'),
('南京皮肚面', 22.00, 560, 0, 'medium', 'single'),
('牛肉锅贴', 16.00, 380, 0, 'medium', 'single'),
('糖粥', 8.00, 260, 0, 'light', 'single'),
('咸豆浆', 6.00, 140, 0, 'light', 'single'),
('甜豆浆', 5.00, 130, 0, 'light', 'single'),
('核桃酪', 18.00, 280, 0, 'light', 'single'),
('桂花酒酿', 14.00, 220, 0, 'light', 'single'),
('桂花糕', 10.00, 280, 0, 'light', 'single'),
('茯苓糕', 10.00, 260, 0, 'light', 'single'),
('芡实糕', 10.00, 280, 0, 'light', 'single'),
('麻酥糖', 10.00, 340, 0, 'light', 'single'),
('五香茶叶蛋', 4.00, 90, 0, 'light', 'single'),
('五香豆', 8.00, 150, 0, 'light', 'single'),
('卤汁豆腐干', 10.00, 180, 0, 'medium', 'single'),
('蟹粉捞饭', 48.00, 620, 0, 'medium', 'single'),
('秃黄油拌饭', 78.00, 680, 0, 'heavy', 'single'),
('猪油拌饭', 12.00, 520, 0, 'medium', 'single'),
('菜饭', 16.00, 460, 0, 'medium', 'single'),
('咸肉菜饭', 18.00, 480, 0, 'medium', 'single'),
('虾籽拌面', 24.00, 480, 0, 'light', 'single'),
('雪菜肉丝面', 16.00, 480, 0, 'medium', 'single'),
('八宝辣酱', 32.00, 520, 0, 'medium', 'single'),
('糟溜鱼片', 42.00, 320, 0, 'light', 'single'),
('烩三鲜', 42.00, 460, 0, 'medium', 'single'),
('全家福', 58.00, 520, 0, 'medium', 'share'),
('香酥鸭', 46.00, 620, 0, 'medium', 'share'),
('糟卤鸡翅', 24.00, 300, 0, 'light', 'single'),
('盐水毛豆', 8.00, 130, 0, 'light', 'single'),
('凉拌马兰头', 10.00, 110, 0, 'light', 'single'),
('酱萝卜', 10.00, 90, 0, 'light', 'single'),
('北京烤鸭', 108.00, 800, 0, 'heavy', 'share'),
('京酱肉丝', 32.00, 520, 0, 'medium', 'single'),
('爆肚', 36.00, 280, 0, 'medium', 'single'),
('卤煮火烧', 28.00, 620, 0, 'heavy', 'single'),
('炒肝', 18.00, 320, 0, 'medium', 'single'),
('豆汁', 6.00, 80, 0, 'light', 'single'),
('焦圈', 6.00, 220, 0, 'light', 'single'),
('驴打滚', 10.00, 320, 0, 'light', 'single'),
('豌豆黄', 10.00, 240, 0, 'light', 'single'),
('艾窝窝', 10.00, 260, 0, 'light', 'single'),
('糖火烧', 10.00, 340, 0, 'medium', 'single'),
('门钉肉饼', 14.00, 420, 0, 'medium', 'single'),
('褡裢火烧', 16.00, 400, 0, 'medium', 'single'),
('炸咯吱盒', 10.00, 280, 0, 'light', 'single'),
('北京涮羊肉', 88.00, 780, 0, 'light', 'share'),
('爆羊肉', 42.00, 520, 0, 'medium', 'single'),
('葱爆羊肉', 42.00, 540, 0, 'medium', 'single'),
('京味烤肉', 58.00, 620, 0, 'medium', 'share'),
('麻豆腐', 16.00, 260, 0, 'medium', 'single'),
('乾隆白菜', 14.00, 180, 0, 'light', 'single'),
('老北京芥末墩', 10.00, 90, 0, 'light', 'single'),
('炒饼', 16.00, 520, 0, 'medium', 'single'),
('糊塌子', 10.00, 260, 0, 'medium', 'single'),
('炸灌肠', 12.00, 280, 0, 'light', 'single'),
('茯苓夹饼', 10.00, 260, 0, 'light', 'single'),
('锅巴菜', 10.00, 320, 0, 'medium', 'single'),
('天津麻花', 8.00, 380, 0, 'light', 'single'),
('耳朵眼炸糕', 8.00, 340, 0, 'light', 'single'),
('津味包子', 12.00, 360, 0, 'medium', 'single'),
('独面筋', 18.00, 300, 0, 'medium', 'single'),
('八珍豆腐', 38.00, 480, 0, 'medium', 'single'),
('罾蹦鲤鱼', 48.00, 560, 0, 'medium', 'share'),
('老爆三', 32.00, 460, 0, 'medium', 'single'),
('潍坊肉火烧', 10.00, 380, 0, 'medium', 'single'),
('济南把子肉', 18.00, 620, 0, 'heavy', 'single'),
('糖醋鲤鱼', 48.00, 560, 0, 'medium', 'share'),
('九转大肠', 58.00, 620, 0, 'medium', 'share'),
('葱烧海参', 98.00, 380, 0, 'medium', 'single'),
('四喜丸子', 36.00, 560, 0, 'medium', 'share'),
('临沂炒鸡', 46.00, 680, 0, 'heavy', 'share'),
('枣庄辣子鸡', 48.00, 700, 0, 'heavy', 'share'),
('山东煎饼', 6.00, 240, 0, 'medium', 'single'),
('周村烧饼', 8.00, 280, 0, 'light', 'single'),
('杠子头火烧', 5.00, 260, 0, 'medium', 'single'),
('烩面', 22.00, 560, 0, 'medium', 'single'),
('羊肉烩面', 26.00, 600, 0, 'medium', 'single'),
('河南卤面', 16.00, 520, 0, 'medium', 'single'),
('道口烧鸡', 48.00, 520, 0, 'medium', 'share'),
('浆面条', 12.00, 420, 0, 'light', 'single'),
('羊肉炕馍', 18.00, 420, 0, 'medium', 'single'),
('剔尖', 16.00, 500, 0, 'medium', 'single'),
('猫耳朵', 16.00, 480, 0, 'medium', 'single'),
('莜面栲栳栳', 20.00, 380, 0, 'light', 'single'),
('平遥牛肉', 38.00, 300, 0, 'light', 'single'),
('山西过油肉', 28.00, 480, 0, 'medium', 'single'),
('糖醋丸子', 26.00, 460, 0, 'medium', 'single'),
('烤羊排', 68.00, 720, 0, 'heavy', 'share'),
('烤羊腿', 128.00, 900, 0, 'heavy', 'share'),
('馕坑肉', 38.00, 620, 0, 'medium', 'share'),
('驴肉火烧', 12.00, 380, 0, 'medium', 'single'),
('缸炉烧饼', 5.00, 280, 0, 'medium', 'single'),
('水煎包', 10.00, 300, 0, 'medium', 'single'),
('内蒙奶茶', 12.00, 220, 0, 'light', 'single'),
('奶豆腐', 14.00, 240, 0, 'light', 'single'),
('奶皮子', 14.00, 260, 0, 'light', 'single'),
('炒疙瘩', 16.00, 480, 0, 'medium', 'single'),
('麻酱烧饼', 8.00, 340, 0, 'medium', 'single'),
('糖耳朵', 8.00, 320, 0, 'light', 'single'),
('螺丝转', 8.00, 300, 0, 'medium', 'single'),
('芝麻烧饼', 6.00, 280, 0, 'medium', 'single'),
('老北京酸奶', 8.00, 160, 0, 'light', 'single'),
('橙汁汽水', 6.00, 140, 0, 'light', 'single'),
('糖炒栗子', 12.00, 220, 0, 'light', 'single'),
('鸭架汤', 18.00, 220, 0, 'light', 'single'),
('炒红果', 10.00, 160, 0, 'light', 'single'),
('拌三丝', 10.00, 140, 0, 'light', 'single'),
('河南蒸菜', 14.00, 180, 0, 'light', 'single'),
('槐花麦饭', 14.00, 180, 0, 'light', 'single'),
('榆钱窝窝头', 6.00, 180, 0, 'light', 'single'),
('菜蟒', 10.00, 240, 0, 'medium', 'single'),
('煎饼卷大葱', 6.00, 220, 0, 'medium', 'single'),
('胶东大包子', 10.00, 360, 0, 'medium', 'single'),
('鲅鱼水饺', 22.00, 400, 0, 'medium', 'single'),
('虾仁水饺', 24.00, 400, 0, 'medium', 'single'),
('牛肉水饺', 18.00, 400, 0, 'medium', 'single'),
('素三鲜水饺', 14.00, 340, 0, 'light', 'single'),
('清汤面', 8.00, 300, 0, 'light', 'single'),
('鸡蛋汤面', 10.00, 360, 0, 'light', 'single'),
('茄丁面', 14.00, 480, 0, 'medium', 'single'),
('豆角焖面', 16.00, 520, 0, 'medium', 'single'),
('安阳烩菜', 22.00, 480, 0, 'medium', 'single'),
('大烩菜', 22.00, 460, 0, 'medium', 'single'),
('山东酥肉', 26.00, 520, 0, 'medium', 'single'),
('炸藕盒', 12.00, 360, 0, 'medium', 'single'),
('炸茄盒', 12.00, 340, 0, 'medium', 'single'),
('炸香椿鱼', 14.00, 280, 0, 'light', 'single'),
('香椿炒蛋', 20.00, 280, 0, 'medium', 'single'),
('韭菜炒鸡蛋', 14.00, 260, 0, 'medium', 'single'),
('大葱炒蛋', 14.00, 260, 0, 'medium', 'single'),
('山东葱烧豆腐', 16.00, 320, 0, 'medium', 'single'),
('溜肉段', 28.00, 580, 0, 'medium', 'single'),
('拔丝地瓜', 12.00, 420, 0, 'medium', 'single'),
('尖椒干豆腐', 16.00, 320, 1, 'medium', 'single'),
('酱大骨', 48.00, 780, 0, 'heavy', 'share'),
('汆白肉', 28.00, 520, 0, 'medium', 'share'),
('血肠', 22.00, 340, 0, 'medium', 'single'),
('杀猪菜', 48.00, 720, 0, 'heavy', 'share'),
('东北一锅出', 38.00, 680, 0, 'heavy', 'share'),
('铁锅炖大鹅', 88.00, 860, 0, 'heavy', 'share'),
('铁锅炖鱼', 78.00, 760, 0, 'heavy', 'share'),
('得莫利炖鱼', 68.00, 700, 0, 'heavy', 'share'),
('排骨炖豆角', 42.00, 680, 0, 'heavy', 'share'),
('排骨炖土豆', 38.00, 660, 0, 'heavy', 'share'),
('酸菜粉条', 18.00, 360, 0, 'medium', 'single'),
('酸菜排骨汤', 36.00, 480, 0, 'medium', 'share'),
('豆角炖土豆', 18.00, 320, 0, 'medium', 'single'),
('茄子炖土豆', 18.00, 320, 0, 'medium', 'single'),
('雪里蕻炖豆腐', 18.00, 280, 0, 'medium', 'single'),
('白菜炖冻豆腐', 18.00, 260, 0, 'light', 'single'),
('鲶鱼炖茄子', 48.00, 620, 0, 'heavy', 'share'),
('蘸酱菜', 14.00, 160, 0, 'light', 'single'),
('老虎菜', 12.00, 120, 0, 'light', 'single'),
('东北大拌菜', 18.00, 160, 0, 'light', 'single'),
('皮冻', 22.00, 260, 0, 'light', 'single'),
('哈尔滨红肠', 28.00, 380, 0, 'medium', 'single'),
('松仁小肚', 26.00, 340, 0, 'medium', 'single'),
('风干肠', 26.00, 360, 0, 'medium', 'single'),
('熏鸡', 38.00, 420, 0, 'medium', 'single'),
('黏豆包', 8.00, 280, 0, 'light', 'single'),
('东北粘火勺', 8.00, 300, 0, 'medium', 'single'),
('打糕', 10.00, 320, 0, 'medium', 'single'),
('米肠', 16.00, 300, 0, 'medium', 'single'),
('延吉冷面', 22.00, 480, 0, 'light', 'single'),
('大碴子粥', 6.00, 200, 0, 'light', 'single'),
('玉米粥', 6.00, 180, 0, 'light', 'single'),
('高粱米粥', 6.00, 180, 0, 'light', 'single'),
('窝头', 6.00, 220, 0, 'medium', 'single'),
('菜团子', 8.00, 220, 0, 'medium', 'single'),
('酸菜蒸饺', 14.00, 380, 0, 'medium', 'single'),
('粘玉米', 6.00, 180, 0, 'light', 'single'),
('大煎饼', 6.00, 240, 0, 'medium', 'single'),
('鸡蛋糕', 10.00, 200, 0, 'light', 'single'),
('东北酸菜火锅', 68.00, 720, 0, 'heavy', 'share'),
('烤鸡架', 18.00, 380, 0, 'medium', 'single'),
('烤肠', 6.00, 220, 0, 'light', 'single'),
('裤带面', 18.00, 560, 1, 'medium', 'single'),
('酿皮', 12.00, 280, 1, 'light', 'single'),
('水盆羊肉', 36.00, 520, 0, 'medium', 'single'),
('葫芦头泡馍', 32.00, 620, 0, 'heavy', 'single'),
('小炒泡馍', 32.00, 640, 0, 'heavy', 'single'),
('牛肉泡馍', 32.00, 620, 0, 'heavy', 'single'),
('粉汤羊血', 22.00, 420, 1, 'medium', 'single'),
('陕西油糕', 8.00, 320, 0, 'light', 'single'),
('甑糕', 10.00, 340, 0, 'light', 'single'),
('镜糕', 8.00, 260, 0, 'light', 'single'),
('柿子饼', 8.00, 300, 0, 'light', 'single'),
('浆水鱼鱼', 10.00, 180, 0, 'light', 'single'),
('搅团', 10.00, 200, 1, 'light', 'single'),
('荞面饸饹', 14.00, 380, 1, 'light', 'single'),
('洋芋擦擦', 12.00, 260, 1, 'medium', 'single'),
('陕西锅盔', 6.00, 300, 0, 'medium', 'single'),
('千层油酥饼', 8.00, 340, 0, 'medium', 'single'),
('酸汤水饺', 18.00, 400, 1, 'light', 'single'),
('甘肃炒炮仗', 22.00, 560, 1, 'medium', 'single'),
('张掖搓鱼面', 18.00, 500, 1, 'medium', 'single'),
('敦煌驴肉黄面', 26.00, 520, 0, 'medium', 'single'),
('天水呱呱', 10.00, 220, 1, 'medium', 'single'),
('兰州灰豆子', 8.00, 260, 0, 'light', 'single'),
('牛奶鸡蛋醪糟', 14.00, 300, 0, 'light', 'single'),
('青海老酸奶', 10.00, 180, 0, 'light', 'single'),
('青海炕锅羊肉', 58.00, 720, 1, 'heavy', 'share'),
('羊肠面', 18.00, 460, 1, 'medium', 'single'),
('羊肉臊子面', 18.00, 520, 1, 'medium', 'single'),
('沙湖大鱼头', 68.00, 620, 0, 'medium', 'share'),
('新疆椒麻鸡', 42.00, 460, 2, 'medium', 'single'),
('新疆炒米粉', 22.00, 560, 2, 'medium', 'single'),
('新疆丁丁炒面', 24.00, 580, 1, 'medium', 'single'),
('新疆揪面片', 22.00, 540, 0, 'medium', 'single'),
('新疆汤饭', 24.00, 480, 1, 'medium', 'single'),
('新疆馕包肉', 68.00, 780, 0, 'heavy', 'share'),
('馕炒肉', 48.00, 660, 0, 'heavy', 'share'),
('新疆酸奶', 12.00, 200, 0, 'light', 'single'),
('新疆奶茶', 10.00, 200, 0, 'light', 'single'),
('新疆拉条子', 24.00, 580, 1, 'medium', 'single'),
('新疆烤鸡', 58.00, 640, 0, 'medium', 'share'),
('新疆酸奶疙瘩', 14.00, 220, 0, 'light', 'single'),
('新疆薄皮包子', 8.00, 320, 0, 'medium', 'single'),
('面肺子', 18.00, 300, 1, 'medium', 'single'),
('羊肉焖饼', 48.00, 680, 0, 'heavy', 'share'),
('甘肃酸烂肉', 28.00, 520, 1, 'medium', 'single'),
('酸辣宽粉', 14.00, 420, 2, 'medium', 'single'),
('擀面皮', 12.00, 360, 1, 'medium', 'single'),
('陕西烩面片', 16.00, 500, 1, 'medium', 'single'),
('甘肃羊肉粉汤', 20.00, 420, 0, 'medium', 'single'),
('宁夏辣糊糊', 24.00, 480, 2, 'medium', 'single'),
('鲜花饼', 10.00, 320, 0, 'light', 'single'),
('破酥包', 8.00, 320, 0, 'medium', 'single'),
('烤乳扇', 12.00, 280, 0, 'light', 'single'),
('烧饵块', 8.00, 300, 0, 'medium', 'single'),
('豆花米线', 14.00, 460, 1, 'medium', 'single'),
('凉米线', 12.00, 380, 1, 'light', 'single'),
('卤鸡米线', 16.00, 460, 0, 'medium', 'single'),
('稀豆粉', 8.00, 220, 1, 'medium', 'single'),
('豌豆粉', 10.00, 200, 1, 'light', 'single'),
('云南炸洋芋', 10.00, 340, 1, 'medium', 'single'),
('白族三道茶', 10.00, 120, 0, 'light', 'single'),
('大理酸辣鱼', 48.00, 520, 1, 'medium', 'share'),
('大理砂锅鱼', 48.00, 480, 0, 'medium', 'share'),
('丽江腊排骨', 48.00, 700, 0, 'heavy', 'share'),
('贵州酸汤鸡', 46.00, 560, 1, 'medium', 'share'),
('贵州辣子鸡', 46.00, 640, 2, 'heavy', 'share'),
('酸汤肥牛', 42.00, 560, 1, 'medium', 'share'),
('酸汤猪脚', 42.00, 620, 1, 'medium', 'share'),
('折耳根炒腊肉', 34.00, 620, 1, 'heavy', 'single'),
('折耳根炒蛋', 16.00, 280, 1, 'medium', 'single'),
('贵州肠旺面', 18.00, 520, 2, 'medium', 'single'),
('贵阳素粉', 10.00, 360, 1, 'medium', 'single'),
('花溪牛肉粉', 18.00, 440, 1, 'medium', 'single'),
('贵州羊肉粉', 20.00, 460, 1, 'medium', 'single'),
('遵义豆花面', 14.00, 420, 1, 'medium', 'single'),
('贵州糯米饭', 12.00, 460, 1, 'medium', 'single'),
('贵州恋爱豆腐果', 10.00, 260, 1, 'medium', 'single'),
('鸡肉汤圆', 16.00, 360, 0, 'medium', 'single'),
('贵州酸菜豆米', 10.00, 220, 0, 'light', 'single'),
('云南野生菌火锅', 78.00, 520, 0, 'medium', 'share'),
('菌子炒饭', 22.00, 520, 0, 'medium', 'single'),
('云南包烧鱼', 52.00, 460, 1, 'medium', 'share'),
('傣味柠檬鸡', 36.00, 380, 1, 'light', 'single'),
('傣味鬼鸡', 36.00, 380, 2, 'light', 'single'),
('菠萝饭', 16.00, 420, 0, 'light', 'single'),
('竹筒饭', 12.00, 380, 0, 'light', 'single'),
('傣味烤鱼', 48.00, 520, 1, 'medium', 'share'),
('傣味烤五花肉', 42.00, 620, 1, 'medium', 'share'),
('香茅草烤鸡', 52.00, 560, 1, 'medium', 'share'),
('昆明豆焖饭', 16.00, 460, 0, 'medium', 'single'),
('台湾牛肉面', 28.00, 560, 0, 'medium', 'single'),
('大肠包小肠', 18.00, 420, 0, 'medium', 'single'),
('棺材板', 16.00, 380, 0, 'medium', 'single'),
('担仔面', 14.00, 420, 0, 'medium', 'single'),
('台湾肉圆', 10.00, 300, 0, 'medium', 'single'),
('甜不辣', 12.00, 260, 0, 'light', 'single'),
('芋圆冰', 16.00, 340, 0, 'light', 'single'),
('刨冰', 12.00, 300, 0, 'light', 'single'),
('烧仙草', 14.00, 300, 0, 'light', 'single'),
('冬瓜茶', 10.00, 160, 0, 'light', 'single'),
('红豆奶茶', 14.00, 320, 0, 'light', 'single'),
('抹茶拿铁', 18.00, 260, 0, 'light', 'single'),
('柠檬水', 8.00, 60, 0, 'light', 'single'),
('柠檬茶', 10.00, 120, 0, 'light', 'single'),
('蜂蜜柚子茶', 14.00, 200, 0, 'light', 'single'),
('百香果茶', 14.00, 160, 0, 'light', 'single'),
('芒果奶昔', 18.00, 280, 0, 'light', 'single'),
('草莓奶昔', 18.00, 280, 0, 'light', 'single'),
('香蕉牛奶', 14.00, 240, 0, 'light', 'single'),
('酸梅汤', 8.00, 140, 0, 'light', 'single'),
('豆浆', 5.00, 120, 0, 'light', 'single'),
('甜豆花', 8.00, 160, 0, 'light', 'single'),
('咸豆花', 8.00, 150, 0, 'light', 'single'),
('银耳莲子羹', 12.00, 180, 0, 'light', 'single'),
('冰糖雪梨', 10.00, 160, 0, 'light', 'single'),
('炒酸奶', 16.00, 320, 0, 'light', 'single'),
('芒果西米露', 16.00, 300, 0, 'light', 'single'),
('椰子冻', 18.00, 280, 0, 'light', 'single'),
('炸鸡排', 16.00, 520, 0, 'medium', 'single'),
('鸡米花', 16.00, 480, 0, 'medium', 'single'),
('炸洋葱圈', 12.00, 360, 0, 'medium', 'single'),
('炸年糕', 10.00, 360, 0, 'light', 'single'),
('鸡柳', 14.00, 420, 0, 'medium', 'single'),
('烤玉米', 8.00, 180, 0, 'light', 'single'),
('烤韭菜', 6.00, 90, 0, 'light', 'single'),
('烤茄子', 14.00, 220, 0, 'medium', 'single'),
('烤生蚝', 28.00, 200, 0, 'light', 'single'),
('烤五花肉', 36.00, 520, 0, 'heavy', 'single'),
('卤蛋', 3.00, 80, 0, 'light', 'single'),
('卤豆干', 10.00, 160, 0, 'medium', 'single'),
('卤海带', 8.00, 90, 0, 'light', 'single'),
('卤藕片', 8.00, 110, 0, 'light', 'single'),
('酸辣无骨鸡爪', 18.00, 260, 0, 'medium', 'single'),
('凉拌木耳', 12.00, 120, 0, 'light', 'single'),
('皮蛋豆腐', 12.00, 180, 0, 'light', 'single'),
('三文鱼寿司', 32.00, 280, 0, 'light', 'single'),
('金枪鱼寿司', 28.00, 260, 0, 'light', 'single'),
('鳗鱼寿司', 28.00, 300, 0, 'light', 'single'),
('玉子寿司', 16.00, 240, 0, 'light', 'single'),
('三文鱼丼', 48.00, 560, 0, 'medium', 'single'),
('海鲜丼', 58.00, 540, 0, 'light', 'single'),
('牛丼', 32.00, 620, 0, 'medium', 'single'),
('猪排丼', 38.00, 760, 0, 'heavy', 'single'),
('天丼', 42.00, 640, 0, 'medium', 'single'),
('鳗鱼茶泡饭', 48.00, 480, 0, 'light', 'single'),
('日式烤肉', 88.00, 780, 0, 'heavy', 'share'),
('日式烧鸟', 32.00, 420, 0, 'medium', 'single'),
('盐烤秋刀鱼', 28.00, 360, 0, 'light', 'single'),
('烤鳗鱼', 68.00, 460, 0, 'medium', 'single'),
('厚蛋烧', 16.00, 260, 0, 'light', 'single'),
('日式炸猪排', 38.00, 720, 0, 'heavy', 'single'),
('唐扬鸡块', 28.00, 520, 0, 'medium', 'single'),
('可乐饼', 12.00, 360, 0, 'medium', 'single'),
('炸鸡软骨', 28.00, 380, 0, 'medium', 'single'),
('大阪烧', 36.00, 580, 0, 'medium', 'single'),
('日式煎饺', 16.00, 360, 0, 'medium', 'single'),
('日式茶碗蒸', 18.00, 160, 0, 'light', 'single'),
('猪肉味噌汤', 22.00, 260, 0, 'medium', 'single'),
('石狩锅', 68.00, 520, 0, 'medium', 'share'),
('涮涮锅', 78.00, 640, 0, 'light', 'share'),
('相扑火锅', 78.00, 760, 0, 'heavy', 'share'),
('日式咖喱乌冬', 28.00, 560, 0, 'medium', 'single'),
('天妇罗乌冬', 32.00, 520, 0, 'medium', 'single'),
('狐乌冬', 18.00, 360, 0, 'light', 'single'),
('冷乌冬', 20.00, 340, 0, 'light', 'single'),
('荞麦凉面', 22.00, 360, 0, 'light', 'single'),
('日式炒面', 24.00, 560, 0, 'medium', 'single'),
('酱油拉面', 32.00, 560, 0, 'medium', 'single'),
('味噌拉面', 34.00, 620, 0, 'heavy', 'single'),
('盐味拉面', 30.00, 540, 0, 'light', 'single'),
('海鲜拉面', 38.00, 520, 0, 'medium', 'single'),
('沾面', 36.00, 640, 0, 'heavy', 'single'),
('烤饭团', 10.00, 240, 0, 'light', 'single'),
('茶泡饭', 12.00, 220, 0, 'light', 'single'),
('日式蛋包饭', 28.00, 620, 0, 'medium', 'single'),
('日式汉堡排', 42.00, 620, 0, 'medium', 'single'),
('日式南蛮鸡', 36.00, 560, 0, 'medium', 'single'),
('日式煮鱼', 42.00, 380, 0, 'light', 'single'),
('日式腌萝卜', 8.00, 60, 0, 'light', 'single'),
('日式纳豆', 10.00, 180, 0, 'light', 'single'),
('日式抹茶蛋糕', 22.00, 340, 0, 'light', 'single'),
('日式铜锣烧', 10.00, 300, 0, 'light', 'single'),
('日式和果子', 14.00, 260, 0, 'light', 'single'),
('日式水信玄饼', 14.00, 160, 0, 'light', 'single'),
('日式布丁', 14.00, 260, 0, 'light', 'single'),
('石锅拌饭', 32.00, 580, 1, 'medium', 'single'),
('韩式烤肉', 68.00, 720, 1, 'heavy', 'share'),
('猪五花烤肉', 58.00, 760, 0, 'heavy', 'share'),
('烤牛肠', 58.00, 620, 0, 'heavy', 'share'),
('韩式烤牛肉', 62.00, 640, 1, 'medium', 'share'),
('韩式参鸡汤', 68.00, 520, 0, 'light', 'share'),
('韩式牛骨汤', 42.00, 460, 0, 'light', 'single'),
('大酱汤', 26.00, 320, 0, 'medium', 'single'),
('嫩豆腐汤', 28.00, 340, 1, 'medium', 'single'),
('韩式海带汤', 20.00, 180, 0, 'light', 'single'),
('辣牛肉汤', 36.00, 480, 2, 'heavy', 'single'),
('韩式土豆排骨汤', 48.00, 620, 1, 'heavy', 'share'),
('春川辣炒鸡', 46.00, 640, 2, 'heavy', 'share'),
('辣炒五花肉', 48.00, 760, 2, 'heavy', 'share'),
('韩式炒牛肉', 48.00, 560, 1, 'medium', 'share'),
('韩式炖排骨', 48.00, 680, 1, 'heavy', 'share'),
('安东炖鸡', 52.00, 640, 1, 'heavy', 'share'),
('泡菜煎饼', 22.00, 400, 1, 'medium', 'single'),
('海鲜葱饼', 26.00, 420, 0, 'medium', 'single'),
('韩式拳头饭', 16.00, 340, 0, 'light', 'single'),
('韩式炸酱面', 24.00, 620, 0, 'medium', 'single'),
('韩式海鲜面', 28.00, 560, 2, 'medium', 'single'),
('韩式豆浆冷面', 24.00, 480, 0, 'light', 'single'),
('韩式拌冷面', 22.00, 480, 1, 'light', 'single'),
('韩式杂菜', 26.00, 460, 0, 'medium', 'single'),
('韩式蒸蛋', 16.00, 180, 0, 'light', 'single'),
('韩式鸡蛋卷', 18.00, 240, 0, 'light', 'single'),
('韩式米肠', 18.00, 320, 0, 'medium', 'single'),
('韩式鱼饼串', 10.00, 200, 0, 'light', 'single'),
('韩式辣鸡爪', 26.00, 360, 2, 'medium', 'single'),
('韩式泡菜', 8.00, 90, 1, 'light', 'single'),
('韩式萝卜泡菜', 8.00, 80, 1, 'light', 'single'),
('韩式甜米露', 14.00, 180, 0, 'light', 'single'),
('韩式柚子茶', 16.00, 180, 0, 'light', 'single'),
('韩式大麦茶', 6.00, 40, 0, 'light', 'single');


-- ============================================================
-- 二、新菜的 dish_tags（逐道：cuisine/type/taste/health/mood/meal/ingredient）
-- ============================================================
-- 1 泰式咖喱蟹：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '泰式咖喱蟹' AS dish_name, '东南亚' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '泰式咖喱蟹', '家常菜', 'type'
  UNION ALL SELECT '泰式咖喱蟹', '鲜', 'taste'
  UNION ALL SELECT '泰式咖喱蟹', '辣', 'taste'
  UNION ALL SELECT '泰式咖喱蟹', '高蛋白', 'health'
  UNION ALL SELECT '泰式咖喱蟹', '想犒劳自己', 'mood'
  UNION ALL SELECT '泰式咖喱蟹', '午餐', 'meal'
  UNION ALL SELECT '泰式咖喱蟹', '晚餐', 'meal'
  UNION ALL SELECT '泰式咖喱蟹', '海鲜', 'ingredient'
  UNION ALL SELECT '泰式咖喱蟹', '蒜', 'ingredient'
  UNION ALL SELECT '泰式咖喱蟹', '洋葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 2 泰式绿咖喱鸡：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '泰式绿咖喱鸡' AS dish_name, '东南亚' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '泰式绿咖喱鸡', '家常菜', 'type'
  UNION ALL SELECT '泰式绿咖喱鸡', '辣', 'taste'
  UNION ALL SELECT '泰式绿咖喱鸡', '鲜', 'taste'
  UNION ALL SELECT '泰式绿咖喱鸡', '高蛋白', 'health'
  UNION ALL SELECT '泰式绿咖喱鸡', '开心', 'mood'
  UNION ALL SELECT '泰式绿咖喱鸡', '午餐', 'meal'
  UNION ALL SELECT '泰式绿咖喱鸡', '晚餐', 'meal'
  UNION ALL SELECT '泰式绿咖喱鸡', '洋葱', 'ingredient'
  UNION ALL SELECT '泰式绿咖喱鸡', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 3 泰式红咖喱鸡：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '泰式红咖喱鸡' AS dish_name, '东南亚' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '泰式红咖喱鸡', '家常菜', 'type'
  UNION ALL SELECT '泰式红咖喱鸡', '辣', 'taste'
  UNION ALL SELECT '泰式红咖喱鸡', '鲜', 'taste'
  UNION ALL SELECT '泰式红咖喱鸡', '高蛋白', 'health'
  UNION ALL SELECT '泰式红咖喱鸡', '开心', 'mood'
  UNION ALL SELECT '泰式红咖喱鸡', '午餐', 'meal'
  UNION ALL SELECT '泰式红咖喱鸡', '晚餐', 'meal'
  UNION ALL SELECT '泰式红咖喱鸡', '洋葱', 'ingredient'
  UNION ALL SELECT '泰式红咖喱鸡', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 4 泰式咖喱虾：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '泰式咖喱虾' AS dish_name, '东南亚' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '泰式咖喱虾', '家常菜', 'type'
  UNION ALL SELECT '泰式咖喱虾', '辣', 'taste'
  UNION ALL SELECT '泰式咖喱虾', '鲜', 'taste'
  UNION ALL SELECT '泰式咖喱虾', '高蛋白', 'health'
  UNION ALL SELECT '泰式咖喱虾', '开心', 'mood'
  UNION ALL SELECT '泰式咖喱虾', '午餐', 'meal'
  UNION ALL SELECT '泰式咖喱虾', '晚餐', 'meal'
  UNION ALL SELECT '泰式咖喱虾', '海鲜', 'ingredient'
  UNION ALL SELECT '泰式咖喱虾', '洋葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 5 泰式柠檬鱼：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '泰式柠檬鱼' AS dish_name, '东南亚' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '泰式柠檬鱼', '家常菜', 'type'
  UNION ALL SELECT '泰式柠檬鱼', '酸甜', 'taste'
  UNION ALL SELECT '泰式柠檬鱼', '辣', 'taste'
  UNION ALL SELECT '泰式柠檬鱼', '高蛋白', 'health'
  UNION ALL SELECT '泰式柠檬鱼', '开心', 'mood'
  UNION ALL SELECT '泰式柠檬鱼', '没胃口', 'mood'
  UNION ALL SELECT '泰式柠檬鱼', '午餐', 'meal'
  UNION ALL SELECT '泰式柠檬鱼', '晚餐', 'meal'
  UNION ALL SELECT '泰式柠檬鱼', '海鲜', 'ingredient'
  UNION ALL SELECT '泰式柠檬鱼', '香菜', 'ingredient'
  UNION ALL SELECT '泰式柠檬鱼', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 6 泰式香茅烤鸡：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '泰式香茅烤鸡' AS dish_name, '东南亚' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '泰式香茅烤鸡', '烧烤', 'type'
  UNION ALL SELECT '泰式香茅烤鸡', '鲜', 'taste'
  UNION ALL SELECT '泰式香茅烤鸡', '辣', 'taste'
  UNION ALL SELECT '泰式香茅烤鸡', '高蛋白', 'health'
  UNION ALL SELECT '泰式香茅烤鸡', '开心', 'mood'
  UNION ALL SELECT '泰式香茅烤鸡', '晚餐', 'meal'
  UNION ALL SELECT '泰式香茅烤鸡', '姜', 'ingredient'
  UNION ALL SELECT '泰式香茅烤鸡', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 7 泰式烤猪颈肉：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '泰式烤猪颈肉' AS dish_name, '东南亚' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '泰式烤猪颈肉', '烧烤', 'type'
  UNION ALL SELECT '泰式烤猪颈肉', '鲜', 'taste'
  UNION ALL SELECT '泰式烤猪颈肉', '重口', 'taste'
  UNION ALL SELECT '泰式烤猪颈肉', '高蛋白', 'health'
  UNION ALL SELECT '泰式烤猪颈肉', '开心', 'mood'
  UNION ALL SELECT '泰式烤猪颈肉', '晚餐', 'meal'
  UNION ALL SELECT '泰式烤猪颈肉', '猪肉', 'ingredient'
  UNION ALL SELECT '泰式烤猪颈肉', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 8 泰式烤肉串：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '泰式烤肉串' AS dish_name, '东南亚' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '泰式烤肉串', '烧烤', 'type'
  UNION ALL SELECT '泰式烤肉串', '鲜', 'taste'
  UNION ALL SELECT '泰式烤肉串', '甜', 'taste'
  UNION ALL SELECT '泰式烤肉串', '高蛋白', 'health'
  UNION ALL SELECT '泰式烤肉串', '开心', 'mood'
  UNION ALL SELECT '泰式烤肉串', '晚餐', 'meal'
  UNION ALL SELECT '泰式烤肉串', '夜宵', 'meal'
  UNION ALL SELECT '泰式烤肉串', '猪肉', 'ingredient'
  UNION ALL SELECT '泰式烤肉串', '花生', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 9 泰式虾饼：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '泰式虾饼' AS dish_name, '东南亚' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '泰式虾饼', '炸物', 'type'
  UNION ALL SELECT '泰式虾饼', '鲜', 'taste'
  UNION ALL SELECT '泰式虾饼', '高蛋白', 'health'
  UNION ALL SELECT '泰式虾饼', '油炸', 'health'
  UNION ALL SELECT '泰式虾饼', '开心', 'mood'
  UNION ALL SELECT '泰式虾饼', '下午茶', 'meal'
  UNION ALL SELECT '泰式虾饼', '晚餐', 'meal'
  UNION ALL SELECT '泰式虾饼', '海鲜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 10 泰式鱼饼：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '泰式鱼饼' AS dish_name, '东南亚' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '泰式鱼饼', '炸物', 'type'
  UNION ALL SELECT '泰式鱼饼', '鲜', 'taste'
  UNION ALL SELECT '泰式鱼饼', '辣', 'taste'
  UNION ALL SELECT '泰式鱼饼', '高蛋白', 'health'
  UNION ALL SELECT '泰式鱼饼', '油炸', 'health'
  UNION ALL SELECT '泰式鱼饼', '开心', 'mood'
  UNION ALL SELECT '泰式鱼饼', '下午茶', 'meal'
  UNION ALL SELECT '泰式鱼饼', '海鲜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 11 泰式春卷：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '泰式春卷' AS dish_name, '东南亚' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '泰式春卷', '炸物', 'type'
  UNION ALL SELECT '泰式春卷', '鲜', 'taste'
  UNION ALL SELECT '泰式春卷', '油炸', 'health'
  UNION ALL SELECT '泰式春卷', '开心', 'mood'
  UNION ALL SELECT '泰式春卷', '下午茶', 'meal'
  UNION ALL SELECT '泰式春卷', '猪肉', 'ingredient'
  UNION ALL SELECT '泰式春卷', '香菇', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 12 泰式芒果糯米饭：5 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '泰式芒果糯米饭' AS dish_name, '东南亚' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '泰式芒果糯米饭', '甜品', 'type'
  UNION ALL SELECT '泰式芒果糯米饭', '甜', 'taste'
  UNION ALL SELECT '泰式芒果糯米饭', '开心', 'mood'
  UNION ALL SELECT '泰式芒果糯米饭', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 13 泰式椰奶冻：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '泰式椰奶冻' AS dish_name, '东南亚' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '泰式椰奶冻', '甜品', 'type'
  UNION ALL SELECT '泰式椰奶冻', '甜', 'taste'
  UNION ALL SELECT '泰式椰奶冻', '开心', 'mood'
  UNION ALL SELECT '泰式椰奶冻', '下午茶', 'meal'
  UNION ALL SELECT '泰式椰奶冻', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 14 泰式芒果布丁：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '泰式芒果布丁' AS dish_name, '东南亚' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '泰式芒果布丁', '甜品', 'type'
  UNION ALL SELECT '泰式芒果布丁', '甜', 'taste'
  UNION ALL SELECT '泰式芒果布丁', '开心', 'mood'
  UNION ALL SELECT '泰式芒果布丁', '下午茶', 'meal'
  UNION ALL SELECT '泰式芒果布丁', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 15 泰式奶茶：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '泰式奶茶' AS dish_name, '东南亚' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '泰式奶茶', '饮品', 'type'
  UNION ALL SELECT '泰式奶茶', '甜', 'taste'
  UNION ALL SELECT '泰式奶茶', '开心', 'mood'
  UNION ALL SELECT '泰式奶茶', '下午茶', 'meal'
  UNION ALL SELECT '泰式奶茶', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 16 泰式绿奶茶：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '泰式绿奶茶' AS dish_name, '东南亚' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '泰式绿奶茶', '饮品', 'type'
  UNION ALL SELECT '泰式绿奶茶', '甜', 'taste'
  UNION ALL SELECT '泰式绿奶茶', '开心', 'mood'
  UNION ALL SELECT '泰式绿奶茶', '下午茶', 'meal'
  UNION ALL SELECT '泰式绿奶茶', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 17 泰式柠檬茶：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '泰式柠檬茶' AS dish_name, '东南亚' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '泰式柠檬茶', '饮品', 'type'
  UNION ALL SELECT '泰式柠檬茶', '酸甜', 'taste'
  UNION ALL SELECT '泰式柠檬茶', '甜', 'taste'
  UNION ALL SELECT '泰式柠檬茶', '开心', 'mood'
  UNION ALL SELECT '泰式柠檬茶', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 18 泰式椰子水：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '泰式椰子水' AS dish_name, '东南亚' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '泰式椰子水', '饮品', 'type'
  UNION ALL SELECT '泰式椰子水', '清淡', 'taste'
  UNION ALL SELECT '泰式椰子水', '甜', 'taste'
  UNION ALL SELECT '泰式椰子水', '开心', 'mood'
  UNION ALL SELECT '泰式椰子水', '平静', 'mood'
  UNION ALL SELECT '泰式椰子水', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 19 泰式青木瓜沙拉：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '泰式青木瓜沙拉' AS dish_name, '东南亚' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '泰式青木瓜沙拉', '凉菜', 'type'
  UNION ALL SELECT '泰式青木瓜沙拉', '酸甜', 'taste'
  UNION ALL SELECT '泰式青木瓜沙拉', '辣', 'taste'
  UNION ALL SELECT '泰式青木瓜沙拉', '蔬菜', 'health'
  UNION ALL SELECT '泰式青木瓜沙拉', '没胃口', 'mood'
  UNION ALL SELECT '泰式青木瓜沙拉', '开心', 'mood'
  UNION ALL SELECT '泰式青木瓜沙拉', '午餐', 'meal'
  UNION ALL SELECT '泰式青木瓜沙拉', '晚餐', 'meal'
  UNION ALL SELECT '泰式青木瓜沙拉', '花生', 'ingredient'
  UNION ALL SELECT '泰式青木瓜沙拉', '青椒', 'ingredient'
  UNION ALL SELECT '泰式青木瓜沙拉', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 20 泰式凉拌粉丝：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '泰式凉拌粉丝' AS dish_name, '东南亚' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '泰式凉拌粉丝', '凉菜', 'type'
  UNION ALL SELECT '泰式凉拌粉丝', '酸甜', 'taste'
  UNION ALL SELECT '泰式凉拌粉丝', '辣', 'taste'
  UNION ALL SELECT '泰式凉拌粉丝', '没胃口', 'mood'
  UNION ALL SELECT '泰式凉拌粉丝', '午餐', 'meal'
  UNION ALL SELECT '泰式凉拌粉丝', '晚餐', 'meal'
  UNION ALL SELECT '泰式凉拌粉丝', '海鲜', 'ingredient'
  UNION ALL SELECT '泰式凉拌粉丝', '花生', 'ingredient'
  UNION ALL SELECT '泰式凉拌粉丝', '青椒', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 21 泰式打抛饭：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '泰式打抛饭' AS dish_name, '东南亚' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '泰式打抛饭', '饭', 'type'
  UNION ALL SELECT '泰式打抛饭', '辣', 'taste'
  UNION ALL SELECT '泰式打抛饭', '重口', 'taste'
  UNION ALL SELECT '泰式打抛饭', '高蛋白', 'health'
  UNION ALL SELECT '泰式打抛饭', '开心', 'mood'
  UNION ALL SELECT '泰式打抛饭', '午餐', 'meal'
  UNION ALL SELECT '泰式打抛饭', '晚餐', 'meal'
  UNION ALL SELECT '泰式打抛饭', '猪肉', 'ingredient'
  UNION ALL SELECT '泰式打抛饭', '鸡蛋', 'ingredient'
  UNION ALL SELECT '泰式打抛饭', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 22 泰式咖喱饭：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '泰式咖喱饭' AS dish_name, '东南亚' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '泰式咖喱饭', '饭', 'type'
  UNION ALL SELECT '泰式咖喱饭', '辣', 'taste'
  UNION ALL SELECT '泰式咖喱饭', '鲜', 'taste'
  UNION ALL SELECT '泰式咖喱饭', '高蛋白', 'health'
  UNION ALL SELECT '泰式咖喱饭', '开心', 'mood'
  UNION ALL SELECT '泰式咖喱饭', '午餐', 'meal'
  UNION ALL SELECT '泰式咖喱饭', '晚餐', 'meal'
  UNION ALL SELECT '泰式咖喱饭', '洋葱', 'ingredient'
  UNION ALL SELECT '泰式咖喱饭', '萝卜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 23 泰式烤鱼：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '泰式烤鱼' AS dish_name, '东南亚' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '泰式烤鱼', '烧烤', 'type'
  UNION ALL SELECT '泰式烤鱼', '鲜', 'taste'
  UNION ALL SELECT '泰式烤鱼', '辣', 'taste'
  UNION ALL SELECT '泰式烤鱼', '高蛋白', 'health'
  UNION ALL SELECT '泰式烤鱼', '开心', 'mood'
  UNION ALL SELECT '泰式烤鱼', '晚餐', 'meal'
  UNION ALL SELECT '泰式烤鱼', '海鲜', 'ingredient'
  UNION ALL SELECT '泰式烤鱼', '香菜', 'ingredient'
  UNION ALL SELECT '泰式烤鱼', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 24 泰式船面：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '泰式船面' AS dish_name, '东南亚' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '泰式船面', '面', 'type'
  UNION ALL SELECT '泰式船面', '鲜', 'taste'
  UNION ALL SELECT '泰式船面', '重口', 'taste'
  UNION ALL SELECT '泰式船面', '高蛋白', 'health'
  UNION ALL SELECT '泰式船面', '开心', 'mood'
  UNION ALL SELECT '泰式船面', '午餐', 'meal'
  UNION ALL SELECT '泰式船面', '牛羊肉', 'ingredient'
  UNION ALL SELECT '泰式船面', '花生', 'ingredient'
  UNION ALL SELECT '泰式船面', '香菜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 25 泰式冬粉：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '泰式冬粉' AS dish_name, '东南亚' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '泰式冬粉', '粉', 'type'
  UNION ALL SELECT '泰式冬粉', '酸甜', 'taste'
  UNION ALL SELECT '泰式冬粉', '辣', 'taste'
  UNION ALL SELECT '泰式冬粉', '开心', 'mood'
  UNION ALL SELECT '泰式冬粉', '午餐', 'meal'
  UNION ALL SELECT '泰式冬粉', '晚餐', 'meal'
  UNION ALL SELECT '泰式冬粉', '海鲜', 'ingredient'
  UNION ALL SELECT '泰式冬粉', '花生', 'ingredient'
  UNION ALL SELECT '泰式冬粉', '青椒', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 26 泰式炒粉丝：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '泰式炒粉丝' AS dish_name, '东南亚' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '泰式炒粉丝', '粉', 'type'
  UNION ALL SELECT '泰式炒粉丝', '酸甜', 'taste'
  UNION ALL SELECT '泰式炒粉丝', '鲜', 'taste'
  UNION ALL SELECT '泰式炒粉丝', '开心', 'mood'
  UNION ALL SELECT '泰式炒粉丝', '午餐', 'meal'
  UNION ALL SELECT '泰式炒粉丝', '晚餐', 'meal'
  UNION ALL SELECT '泰式炒粉丝', '海鲜', 'ingredient'
  UNION ALL SELECT '泰式炒粉丝', '鸡蛋', 'ingredient'
  UNION ALL SELECT '泰式炒粉丝', '花生', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 27 越南鸡肉河粉：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '越南鸡肉河粉' AS dish_name, '东南亚' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '越南鸡肉河粉', '粉', 'type'
  UNION ALL SELECT '越南鸡肉河粉', '清淡', 'taste'
  UNION ALL SELECT '越南鸡肉河粉', '鲜', 'taste'
  UNION ALL SELECT '越南鸡肉河粉', '高蛋白', 'health'
  UNION ALL SELECT '越南鸡肉河粉', '平静', 'mood'
  UNION ALL SELECT '越南鸡肉河粉', '疲惫', 'mood'
  UNION ALL SELECT '越南鸡肉河粉', '午餐', 'meal'
  UNION ALL SELECT '越南鸡肉河粉', '晚餐', 'meal'
  UNION ALL SELECT '越南鸡肉河粉', '姜', 'ingredient'
  UNION ALL SELECT '越南鸡肉河粉', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 28 越南虾饼：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '越南虾饼' AS dish_name, '东南亚' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '越南虾饼', '炸物', 'type'
  UNION ALL SELECT '越南虾饼', '鲜', 'taste'
  UNION ALL SELECT '越南虾饼', '高蛋白', 'health'
  UNION ALL SELECT '越南虾饼', '油炸', 'health'
  UNION ALL SELECT '越南虾饼', '开心', 'mood'
  UNION ALL SELECT '越南虾饼', '下午茶', 'meal'
  UNION ALL SELECT '越南虾饼', '海鲜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 29 越南法棍：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '越南法棍' AS dish_name, '东南亚' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '越南法棍', '饼', 'type'
  UNION ALL SELECT '越南法棍', '鲜', 'taste'
  UNION ALL SELECT '越南法棍', '重口', 'taste'
  UNION ALL SELECT '越南法棍', '高蛋白', 'health'
  UNION ALL SELECT '越南法棍', '开心', 'mood'
  UNION ALL SELECT '越南法棍', '早餐', 'meal'
  UNION ALL SELECT '越南法棍', '午餐', 'meal'
  UNION ALL SELECT '越南法棍', '猪肉', 'ingredient'
  UNION ALL SELECT '越南法棍', '萝卜', 'ingredient'
  UNION ALL SELECT '越南法棍', '香菜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 30 越南烤肉米粉：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '越南烤肉米粉' AS dish_name, '东南亚' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '越南烤肉米粉', '粉', 'type'
  UNION ALL SELECT '越南烤肉米粉', '酸甜', 'taste'
  UNION ALL SELECT '越南烤肉米粉', '鲜', 'taste'
  UNION ALL SELECT '越南烤肉米粉', '高蛋白', 'health'
  UNION ALL SELECT '越南烤肉米粉', '开心', 'mood'
  UNION ALL SELECT '越南烤肉米粉', '午餐', 'meal'
  UNION ALL SELECT '越南烤肉米粉', '晚餐', 'meal'
  UNION ALL SELECT '越南烤肉米粉', '猪肉', 'ingredient'
  UNION ALL SELECT '越南烤肉米粉', '花生', 'ingredient'
  UNION ALL SELECT '越南烤肉米粉', '香菜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 31 越南滴漏咖啡：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '越南滴漏咖啡' AS dish_name, '东南亚' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '越南滴漏咖啡', '饮品', 'type'
  UNION ALL SELECT '越南滴漏咖啡', '甜', 'taste'
  UNION ALL SELECT '越南滴漏咖啡', '重口', 'taste'
  UNION ALL SELECT '越南滴漏咖啡', '开心', 'mood'
  UNION ALL SELECT '越南滴漏咖啡', '疲惫', 'mood'
  UNION ALL SELECT '越南滴漏咖啡', '下午茶', 'meal'
  UNION ALL SELECT '越南滴漏咖啡', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 32 越南甘蔗虾：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '越南甘蔗虾' AS dish_name, '东南亚' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '越南甘蔗虾', '小食', 'type'
  UNION ALL SELECT '越南甘蔗虾', '鲜', 'taste'
  UNION ALL SELECT '越南甘蔗虾', '高蛋白', 'health'
  UNION ALL SELECT '越南甘蔗虾', '油炸', 'health'
  UNION ALL SELECT '越南甘蔗虾', '开心', 'mood'
  UNION ALL SELECT '越南甘蔗虾', '下午茶', 'meal'
  UNION ALL SELECT '越南甘蔗虾', '海鲜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 33 越南牛肉沙拉：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '越南牛肉沙拉' AS dish_name, '东南亚' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '越南牛肉沙拉', '凉菜', 'type'
  UNION ALL SELECT '越南牛肉沙拉', '酸甜', 'taste'
  UNION ALL SELECT '越南牛肉沙拉', '辣', 'taste'
  UNION ALL SELECT '越南牛肉沙拉', '高蛋白', 'health'
  UNION ALL SELECT '越南牛肉沙拉', '开心', 'mood'
  UNION ALL SELECT '越南牛肉沙拉', '没胃口', 'mood'
  UNION ALL SELECT '越南牛肉沙拉', '午餐', 'meal'
  UNION ALL SELECT '越南牛肉沙拉', '晚餐', 'meal'
  UNION ALL SELECT '越南牛肉沙拉', '牛羊肉', 'ingredient'
  UNION ALL SELECT '越南牛肉沙拉', '花生', 'ingredient'
  UNION ALL SELECT '越南牛肉沙拉', '香菜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 34 越式炸春卷：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '越式炸春卷' AS dish_name, '东南亚' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '越式炸春卷', '小食', 'type'
  UNION ALL SELECT '越式炸春卷', '鲜', 'taste'
  UNION ALL SELECT '越式炸春卷', '油炸', 'health'
  UNION ALL SELECT '越式炸春卷', '开心', 'mood'
  UNION ALL SELECT '越式炸春卷', '下午茶', 'meal'
  UNION ALL SELECT '越式炸春卷', '猪肉', 'ingredient'
  UNION ALL SELECT '越式炸春卷', '香菇', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 35 越南莲藕沙拉：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '越南莲藕沙拉' AS dish_name, '东南亚' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '越南莲藕沙拉', '凉菜', 'type'
  UNION ALL SELECT '越南莲藕沙拉', '酸甜', 'taste'
  UNION ALL SELECT '越南莲藕沙拉', '蔬菜', 'health'
  UNION ALL SELECT '越南莲藕沙拉', '没胃口', 'mood'
  UNION ALL SELECT '越南莲藕沙拉', '午餐', 'meal'
  UNION ALL SELECT '越南莲藕沙拉', '花生', 'ingredient'
  UNION ALL SELECT '越南莲藕沙拉', '青椒', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 36 星洲辣椒蟹：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '星洲辣椒蟹' AS dish_name, '东南亚' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '星洲辣椒蟹', '家常菜', 'type'
  UNION ALL SELECT '星洲辣椒蟹', '酸甜', 'taste'
  UNION ALL SELECT '星洲辣椒蟹', '辣', 'taste'
  UNION ALL SELECT '星洲辣椒蟹', '高蛋白', 'health'
  UNION ALL SELECT '星洲辣椒蟹', '想犒劳自己', 'mood'
  UNION ALL SELECT '星洲辣椒蟹', '晚餐', 'meal'
  UNION ALL SELECT '星洲辣椒蟹', '海鲜', 'ingredient'
  UNION ALL SELECT '星洲辣椒蟹', '鸡蛋', 'ingredient'
  UNION ALL SELECT '星洲辣椒蟹', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 37 新加坡叻沙：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '新加坡叻沙' AS dish_name, '东南亚' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '新加坡叻沙', '面', 'type'
  UNION ALL SELECT '新加坡叻沙', '鲜', 'taste'
  UNION ALL SELECT '新加坡叻沙', '辣', 'taste'
  UNION ALL SELECT '新加坡叻沙', '开心', 'mood'
  UNION ALL SELECT '新加坡叻沙', '午餐', 'meal'
  UNION ALL SELECT '新加坡叻沙', '晚餐', 'meal'
  UNION ALL SELECT '新加坡叻沙', '海鲜', 'ingredient'
  UNION ALL SELECT '新加坡叻沙', '鸡蛋', 'ingredient'
  UNION ALL SELECT '新加坡叻沙', '洋葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 38 新加坡福建炒虾面：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '新加坡福建炒虾面' AS dish_name, '东南亚' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '新加坡福建炒虾面', '面', 'type'
  UNION ALL SELECT '新加坡福建炒虾面', '鲜', 'taste'
  UNION ALL SELECT '新加坡福建炒虾面', '辣', 'taste'
  UNION ALL SELECT '新加坡福建炒虾面', '开心', 'mood'
  UNION ALL SELECT '新加坡福建炒虾面', '午餐', 'meal'
  UNION ALL SELECT '新加坡福建炒虾面', '晚餐', 'meal'
  UNION ALL SELECT '新加坡福建炒虾面', '海鲜', 'ingredient'
  UNION ALL SELECT '新加坡福建炒虾面', '猪肉', 'ingredient'
  UNION ALL SELECT '新加坡福建炒虾面', '鸡蛋', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 39 新加坡咖喱鱼头：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '新加坡咖喱鱼头' AS dish_name, '东南亚' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '新加坡咖喱鱼头', '家常菜', 'type'
  UNION ALL SELECT '新加坡咖喱鱼头', '鲜', 'taste'
  UNION ALL SELECT '新加坡咖喱鱼头', '辣', 'taste'
  UNION ALL SELECT '新加坡咖喱鱼头', '高蛋白', 'health'
  UNION ALL SELECT '新加坡咖喱鱼头', '想犒劳自己', 'mood'
  UNION ALL SELECT '新加坡咖喱鱼头', '午餐', 'meal'
  UNION ALL SELECT '新加坡咖喱鱼头', '晚餐', 'meal'
  UNION ALL SELECT '新加坡咖喱鱼头', '海鲜', 'ingredient'
  UNION ALL SELECT '新加坡咖喱鱼头', '洋葱', 'ingredient'
  UNION ALL SELECT '新加坡咖喱鱼头', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 40 新加坡肉脞面：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '新加坡肉脞面' AS dish_name, '东南亚' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '新加坡肉脞面', '面', 'type'
  UNION ALL SELECT '新加坡肉脞面', '鲜', 'taste'
  UNION ALL SELECT '新加坡肉脞面', '辣', 'taste'
  UNION ALL SELECT '新加坡肉脞面', '开心', 'mood'
  UNION ALL SELECT '新加坡肉脞面', '午餐', 'meal'
  UNION ALL SELECT '新加坡肉脞面', '晚餐', 'meal'
  UNION ALL SELECT '新加坡肉脞面', '猪肉', 'ingredient'
  UNION ALL SELECT '新加坡肉脞面', '葱', 'ingredient'
  UNION ALL SELECT '新加坡肉脞面', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 41 新加坡炒萝卜糕：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '新加坡炒萝卜糕' AS dish_name, '东南亚' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '新加坡炒萝卜糕', '小食', 'type'
  UNION ALL SELECT '新加坡炒萝卜糕', '甜', 'taste'
  UNION ALL SELECT '新加坡炒萝卜糕', '重口', 'taste'
  UNION ALL SELECT '新加坡炒萝卜糕', '开心', 'mood'
  UNION ALL SELECT '新加坡炒萝卜糕', '午餐', 'meal'
  UNION ALL SELECT '新加坡炒萝卜糕', '晚餐', 'meal'
  UNION ALL SELECT '新加坡炒萝卜糕', '鸡蛋', 'ingredient'
  UNION ALL SELECT '新加坡炒萝卜糕', '萝卜', 'ingredient'
  UNION ALL SELECT '新加坡炒萝卜糕', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 42 马来炒粿条：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '马来炒粿条' AS dish_name, '东南亚' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '马来炒粿条', '粉', 'type'
  UNION ALL SELECT '马来炒粿条', '鲜', 'taste'
  UNION ALL SELECT '马来炒粿条', '辣', 'taste'
  UNION ALL SELECT '马来炒粿条', '开心', 'mood'
  UNION ALL SELECT '马来炒粿条', '午餐', 'meal'
  UNION ALL SELECT '马来炒粿条', '晚餐', 'meal'
  UNION ALL SELECT '马来炒粿条', '海鲜', 'ingredient'
  UNION ALL SELECT '马来炒粿条', '鸡蛋', 'ingredient'
  UNION ALL SELECT '马来炒粿条', '猪肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 43 马来椰浆饭：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '马来椰浆饭' AS dish_name, '东南亚' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '马来椰浆饭', '饭', 'type'
  UNION ALL SELECT '马来椰浆饭', '鲜', 'taste'
  UNION ALL SELECT '马来椰浆饭', '辣', 'taste'
  UNION ALL SELECT '马来椰浆饭', '高蛋白', 'health'
  UNION ALL SELECT '马来椰浆饭', '开心', 'mood'
  UNION ALL SELECT '马来椰浆饭', '午餐', 'meal'
  UNION ALL SELECT '马来椰浆饭', '晚餐', 'meal'
  UNION ALL SELECT '马来椰浆饭', '花生', 'ingredient'
  UNION ALL SELECT '马来椰浆饭', '鸡蛋', 'ingredient'
  UNION ALL SELECT '马来椰浆饭', '海鲜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 44 马来沙爹肉串：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '马来沙爹肉串' AS dish_name, '东南亚' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '马来沙爹肉串', '烧烤', 'type'
  UNION ALL SELECT '马来沙爹肉串', '甜', 'taste'
  UNION ALL SELECT '马来沙爹肉串', '重口', 'taste'
  UNION ALL SELECT '马来沙爹肉串', '高蛋白', 'health'
  UNION ALL SELECT '马来沙爹肉串', '开心', 'mood'
  UNION ALL SELECT '马来沙爹肉串', '晚餐', 'meal'
  UNION ALL SELECT '马来沙爹肉串', '牛羊肉', 'ingredient'
  UNION ALL SELECT '马来沙爹肉串', '花生', 'ingredient'
  UNION ALL SELECT '马来沙爹肉串', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 45 马来煎蕊：5 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '马来煎蕊' AS dish_name, '东南亚' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '马来煎蕊', '甜品', 'type'
  UNION ALL SELECT '马来煎蕊', '甜', 'taste'
  UNION ALL SELECT '马来煎蕊', '开心', 'mood'
  UNION ALL SELECT '马来煎蕊', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 46 马来拉茶：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '马来拉茶' AS dish_name, '东南亚' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '马来拉茶', '饮品', 'type'
  UNION ALL SELECT '马来拉茶', '甜', 'taste'
  UNION ALL SELECT '马来拉茶', '开心', 'mood'
  UNION ALL SELECT '马来拉茶', '下午茶', 'meal'
  UNION ALL SELECT '马来拉茶', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 47 印尼炒饭：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '印尼炒饭' AS dish_name, '东南亚' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '印尼炒饭', '饭', 'type'
  UNION ALL SELECT '印尼炒饭', '鲜', 'taste'
  UNION ALL SELECT '印尼炒饭', '辣', 'taste'
  UNION ALL SELECT '印尼炒饭', '开心', 'mood'
  UNION ALL SELECT '印尼炒饭', '午餐', 'meal'
  UNION ALL SELECT '印尼炒饭', '晚餐', 'meal'
  UNION ALL SELECT '印尼炒饭', '鸡蛋', 'ingredient'
  UNION ALL SELECT '印尼炒饭', '猪肉', 'ingredient'
  UNION ALL SELECT '印尼炒饭', '花生', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 48 印尼炒面：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '印尼炒面' AS dish_name, '东南亚' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '印尼炒面', '面', 'type'
  UNION ALL SELECT '印尼炒面', '甜', 'taste'
  UNION ALL SELECT '印尼炒面', '鲜', 'taste'
  UNION ALL SELECT '印尼炒面', '开心', 'mood'
  UNION ALL SELECT '印尼炒面', '午餐', 'meal'
  UNION ALL SELECT '印尼炒面', '晚餐', 'meal'
  UNION ALL SELECT '印尼炒面', '鸡蛋', 'ingredient'
  UNION ALL SELECT '印尼炒面', '葱', 'ingredient'
  UNION ALL SELECT '印尼炒面', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 49 印尼加多加多：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '印尼加多加多' AS dish_name, '东南亚' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '印尼加多加多', '凉菜', 'type'
  UNION ALL SELECT '印尼加多加多', '甜', 'taste'
  UNION ALL SELECT '印尼加多加多', '辣', 'taste'
  UNION ALL SELECT '印尼加多加多', '蔬菜', 'health'
  UNION ALL SELECT '印尼加多加多', '没胃口', 'mood'
  UNION ALL SELECT '印尼加多加多', '午餐', 'meal'
  UNION ALL SELECT '印尼加多加多', '花生', 'ingredient'
  UNION ALL SELECT '印尼加多加多', '鸡蛋', 'ingredient'
  UNION ALL SELECT '印尼加多加多', '青椒', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 50 印尼牛肉丸汤：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '印尼牛肉丸汤' AS dish_name, '东南亚' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '印尼牛肉丸汤', '汤', 'type'
  UNION ALL SELECT '印尼牛肉丸汤', '鲜', 'taste'
  UNION ALL SELECT '印尼牛肉丸汤', '清淡', 'taste'
  UNION ALL SELECT '印尼牛肉丸汤', '高蛋白', 'health'
  UNION ALL SELECT '印尼牛肉丸汤', '开心', 'mood'
  UNION ALL SELECT '印尼牛肉丸汤', '午餐', 'meal'
  UNION ALL SELECT '印尼牛肉丸汤', '晚餐', 'meal'
  UNION ALL SELECT '印尼牛肉丸汤', '牛羊肉', 'ingredient'
  UNION ALL SELECT '印尼牛肉丸汤', '葱', 'ingredient'
  UNION ALL SELECT '印尼牛肉丸汤', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 51 美式松饼：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '美式松饼' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '美式松饼', '甜品', 'type'
  UNION ALL SELECT '美式松饼', '甜', 'taste'
  UNION ALL SELECT '美式松饼', '开心', 'mood'
  UNION ALL SELECT '美式松饼', '早餐', 'meal'
  UNION ALL SELECT '美式松饼', '下午茶', 'meal'
  UNION ALL SELECT '美式松饼', '鸡蛋', 'ingredient'
  UNION ALL SELECT '美式松饼', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 52 华夫饼：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '华夫饼' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '华夫饼', '甜品', 'type'
  UNION ALL SELECT '华夫饼', '甜', 'taste'
  UNION ALL SELECT '华夫饼', '开心', 'mood'
  UNION ALL SELECT '华夫饼', '早餐', 'meal'
  UNION ALL SELECT '华夫饼', '下午茶', 'meal'
  UNION ALL SELECT '华夫饼', '鸡蛋', 'ingredient'
  UNION ALL SELECT '华夫饼', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 53 肉桂卷：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '肉桂卷' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '肉桂卷', '甜品', 'type'
  UNION ALL SELECT '肉桂卷', '甜', 'taste'
  UNION ALL SELECT '肉桂卷', '开心', 'mood'
  UNION ALL SELECT '肉桂卷', '早餐', 'meal'
  UNION ALL SELECT '肉桂卷', '下午茶', 'meal'
  UNION ALL SELECT '肉桂卷', '牛奶', 'ingredient'
  UNION ALL SELECT '肉桂卷', '鸡蛋', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 54 蓝莓麦芬：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '蓝莓麦芬' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '蓝莓麦芬', '甜品', 'type'
  UNION ALL SELECT '蓝莓麦芬', '甜', 'taste'
  UNION ALL SELECT '蓝莓麦芬', '开心', 'mood'
  UNION ALL SELECT '蓝莓麦芬', '早餐', 'meal'
  UNION ALL SELECT '蓝莓麦芬', '下午茶', 'meal'
  UNION ALL SELECT '蓝莓麦芬', '鸡蛋', 'ingredient'
  UNION ALL SELECT '蓝莓麦芬', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 55 巧克力麦芬：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '巧克力麦芬' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '巧克力麦芬', '甜品', 'type'
  UNION ALL SELECT '巧克力麦芬', '甜', 'taste'
  UNION ALL SELECT '巧克力麦芬', '开心', 'mood'
  UNION ALL SELECT '巧克力麦芬', '下午茶', 'meal'
  UNION ALL SELECT '巧克力麦芬', '鸡蛋', 'ingredient'
  UNION ALL SELECT '巧克力麦芬', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 56 司康：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '司康' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '司康', '甜品', 'type'
  UNION ALL SELECT '司康', '甜', 'taste'
  UNION ALL SELECT '司康', '开心', 'mood'
  UNION ALL SELECT '司康', '下午茶', 'meal'
  UNION ALL SELECT '司康', '牛奶', 'ingredient'
  UNION ALL SELECT '司康', '鸡蛋', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 57 布朗尼：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '布朗尼' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '布朗尼', '甜品', 'type'
  UNION ALL SELECT '布朗尼', '甜', 'taste'
  UNION ALL SELECT '布朗尼', '开心', 'mood'
  UNION ALL SELECT '布朗尼', '下午茶', 'meal'
  UNION ALL SELECT '布朗尼', '鸡蛋', 'ingredient'
  UNION ALL SELECT '布朗尼', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 58 曲奇饼干：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '曲奇饼干' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '曲奇饼干', '甜品', 'type'
  UNION ALL SELECT '曲奇饼干', '甜', 'taste'
  UNION ALL SELECT '曲奇饼干', '开心', 'mood'
  UNION ALL SELECT '曲奇饼干', '下午茶', 'meal'
  UNION ALL SELECT '曲奇饼干', '牛奶', 'ingredient'
  UNION ALL SELECT '曲奇饼干', '鸡蛋', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 59 全麦面包：5 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '全麦面包' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '全麦面包', '饼', 'type'
  UNION ALL SELECT '全麦面包', '清淡', 'taste'
  UNION ALL SELECT '全麦面包', '开心', 'mood'
  UNION ALL SELECT '全麦面包', '早餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 60 法棍：5 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '法棍' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '法棍', '饼', 'type'
  UNION ALL SELECT '法棍', '清淡', 'taste'
  UNION ALL SELECT '法棍', '开心', 'mood'
  UNION ALL SELECT '法棍', '早餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 61 吐司煎蛋：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '吐司煎蛋' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '吐司煎蛋', '小食', 'type'
  UNION ALL SELECT '吐司煎蛋', '鲜', 'taste'
  UNION ALL SELECT '吐司煎蛋', '高蛋白', 'health'
  UNION ALL SELECT '吐司煎蛋', '开心', 'mood'
  UNION ALL SELECT '吐司煎蛋', '早餐', 'meal'
  UNION ALL SELECT '吐司煎蛋', '鸡蛋', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 62 班尼迪克蛋：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '班尼迪克蛋' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '班尼迪克蛋', '小食', 'type'
  UNION ALL SELECT '班尼迪克蛋', '鲜', 'taste'
  UNION ALL SELECT '班尼迪克蛋', '高蛋白', 'health'
  UNION ALL SELECT '班尼迪克蛋', '开心', 'mood'
  UNION ALL SELECT '班尼迪克蛋', '早餐', 'meal'
  UNION ALL SELECT '班尼迪克蛋', '午餐', 'meal'
  UNION ALL SELECT '班尼迪克蛋', '鸡蛋', 'ingredient'
  UNION ALL SELECT '班尼迪克蛋', '猪肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 63 火腿芝士三明治：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '火腿芝士三明治' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '火腿芝士三明治', '小食', 'type'
  UNION ALL SELECT '火腿芝士三明治', '鲜', 'taste'
  UNION ALL SELECT '火腿芝士三明治', '高蛋白', 'health'
  UNION ALL SELECT '火腿芝士三明治', '开心', 'mood'
  UNION ALL SELECT '火腿芝士三明治', '早餐', 'meal'
  UNION ALL SELECT '火腿芝士三明治', '午餐', 'meal'
  UNION ALL SELECT '火腿芝士三明治', '猪肉', 'ingredient'
  UNION ALL SELECT '火腿芝士三明治', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 64 俱乐部三明治：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '俱乐部三明治' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '俱乐部三明治', '小食', 'type'
  UNION ALL SELECT '俱乐部三明治', '鲜', 'taste'
  UNION ALL SELECT '俱乐部三明治', '高蛋白', 'health'
  UNION ALL SELECT '俱乐部三明治', '开心', 'mood'
  UNION ALL SELECT '俱乐部三明治', '午餐', 'meal'
  UNION ALL SELECT '俱乐部三明治', '猪肉', 'ingredient'
  UNION ALL SELECT '俱乐部三明治', '鸡蛋', 'ingredient'
  UNION ALL SELECT '俱乐部三明治', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 65 培根鸡蛋堡：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '培根鸡蛋堡' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '培根鸡蛋堡', '小食', 'type'
  UNION ALL SELECT '培根鸡蛋堡', '重口', 'taste'
  UNION ALL SELECT '培根鸡蛋堡', '鲜', 'taste'
  UNION ALL SELECT '培根鸡蛋堡', '高蛋白', 'health'
  UNION ALL SELECT '培根鸡蛋堡', '开心', 'mood'
  UNION ALL SELECT '培根鸡蛋堡', '早餐', 'meal'
  UNION ALL SELECT '培根鸡蛋堡', '午餐', 'meal'
  UNION ALL SELECT '培根鸡蛋堡', '猪肉', 'ingredient'
  UNION ALL SELECT '培根鸡蛋堡', '鸡蛋', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 66 贝果三明治：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '贝果三明治' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '贝果三明治', '小食', 'type'
  UNION ALL SELECT '贝果三明治', '鲜', 'taste'
  UNION ALL SELECT '贝果三明治', '开心', 'mood'
  UNION ALL SELECT '贝果三明治', '早餐', 'meal'
  UNION ALL SELECT '贝果三明治', '午餐', 'meal'
  UNION ALL SELECT '贝果三明治', '牛奶', 'ingredient'
  UNION ALL SELECT '贝果三明治', '鸡蛋', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 67 早餐土豆饼：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '早餐土豆饼' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '早餐土豆饼', '小食', 'type'
  UNION ALL SELECT '早餐土豆饼', '鲜', 'taste'
  UNION ALL SELECT '早餐土豆饼', '重口', 'taste'
  UNION ALL SELECT '早餐土豆饼', '油炸', 'health'
  UNION ALL SELECT '早餐土豆饼', '开心', 'mood'
  UNION ALL SELECT '早餐土豆饼', '早餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 68 燕麦粥：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '燕麦粥' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '燕麦粥', '粥', 'type'
  UNION ALL SELECT '燕麦粥', '甜', 'taste'
  UNION ALL SELECT '燕麦粥', '清淡', 'taste'
  UNION ALL SELECT '燕麦粥', '低脂', 'health'
  UNION ALL SELECT '燕麦粥', '平静', 'mood'
  UNION ALL SELECT '燕麦粥', '疲惫', 'mood'
  UNION ALL SELECT '燕麦粥', '早餐', 'meal'
  UNION ALL SELECT '燕麦粥', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 69 牛奶麦片：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '牛奶麦片' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '牛奶麦片', '粥', 'type'
  UNION ALL SELECT '牛奶麦片', '甜', 'taste'
  UNION ALL SELECT '牛奶麦片', '高蛋白', 'health'
  UNION ALL SELECT '牛奶麦片', '开心', 'mood'
  UNION ALL SELECT '牛奶麦片', '早餐', 'meal'
  UNION ALL SELECT '牛奶麦片', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 70 水果燕麦碗：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '水果燕麦碗' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '水果燕麦碗', '轻食', 'type'
  UNION ALL SELECT '水果燕麦碗', '甜', 'taste'
  UNION ALL SELECT '水果燕麦碗', '低脂', 'health'
  UNION ALL SELECT '水果燕麦碗', '开心', 'mood'
  UNION ALL SELECT '水果燕麦碗', '早餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 71 希腊沙拉：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '希腊沙拉' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '希腊沙拉', '轻食', 'type'
  UNION ALL SELECT '希腊沙拉', '清淡', 'taste'
  UNION ALL SELECT '希腊沙拉', '酸甜', 'taste'
  UNION ALL SELECT '希腊沙拉', '蔬菜', 'health'
  UNION ALL SELECT '希腊沙拉', '平静', 'mood'
  UNION ALL SELECT '希腊沙拉', '没胃口', 'mood'
  UNION ALL SELECT '希腊沙拉', '午餐', 'meal'
  UNION ALL SELECT '希腊沙拉', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 72 田园沙拉：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '田园沙拉' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '田园沙拉', '轻食', 'type'
  UNION ALL SELECT '田园沙拉', '清淡', 'taste'
  UNION ALL SELECT '田园沙拉', '蔬菜', 'health'
  UNION ALL SELECT '田园沙拉', '平静', 'mood'
  UNION ALL SELECT '田园沙拉', '没胃口', 'mood'
  UNION ALL SELECT '田园沙拉', '午餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 73 考伯沙拉：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '考伯沙拉' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '考伯沙拉', '轻食', 'type'
  UNION ALL SELECT '考伯沙拉', '鲜', 'taste'
  UNION ALL SELECT '考伯沙拉', '高蛋白', 'health'
  UNION ALL SELECT '考伯沙拉', '开心', 'mood'
  UNION ALL SELECT '考伯沙拉', '午餐', 'meal'
  UNION ALL SELECT '考伯沙拉', '鸡蛋', 'ingredient'
  UNION ALL SELECT '考伯沙拉', '猪肉', 'ingredient'
  UNION ALL SELECT '考伯沙拉', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 74 华尔道夫沙拉：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '华尔道夫沙拉' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '华尔道夫沙拉', '轻食', 'type'
  UNION ALL SELECT '华尔道夫沙拉', '甜', 'taste'
  UNION ALL SELECT '华尔道夫沙拉', '开心', 'mood'
  UNION ALL SELECT '华尔道夫沙拉', '午餐', 'meal'
  UNION ALL SELECT '华尔道夫沙拉', '牛奶', 'ingredient'
  UNION ALL SELECT '华尔道夫沙拉', '鸡蛋', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 75 南瓜浓汤：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '南瓜浓汤' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '南瓜浓汤', '汤', 'type'
  UNION ALL SELECT '南瓜浓汤', '甜', 'taste'
  UNION ALL SELECT '南瓜浓汤', '清淡', 'taste'
  UNION ALL SELECT '南瓜浓汤', '低脂', 'health'
  UNION ALL SELECT '南瓜浓汤', '平静', 'mood'
  UNION ALL SELECT '南瓜浓汤', '午餐', 'meal'
  UNION ALL SELECT '南瓜浓汤', '晚餐', 'meal'
  UNION ALL SELECT '南瓜浓汤', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 76 番茄浓汤：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '番茄浓汤' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '番茄浓汤', '汤', 'type'
  UNION ALL SELECT '番茄浓汤', '酸甜', 'taste'
  UNION ALL SELECT '番茄浓汤', '蔬菜', 'health'
  UNION ALL SELECT '番茄浓汤', '没胃口', 'mood'
  UNION ALL SELECT '番茄浓汤', '午餐', 'meal'
  UNION ALL SELECT '番茄浓汤', '晚餐', 'meal'
  UNION ALL SELECT '番茄浓汤', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 77 罗宋汤：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '罗宋汤' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '罗宋汤', '汤', 'type'
  UNION ALL SELECT '罗宋汤', '酸甜', 'taste'
  UNION ALL SELECT '罗宋汤', '重口', 'taste'
  UNION ALL SELECT '罗宋汤', '开心', 'mood'
  UNION ALL SELECT '罗宋汤', '疲惫', 'mood'
  UNION ALL SELECT '罗宋汤', '午餐', 'meal'
  UNION ALL SELECT '罗宋汤', '晚餐', 'meal'
  UNION ALL SELECT '罗宋汤', '牛羊肉', 'ingredient'
  UNION ALL SELECT '罗宋汤', '萝卜', 'ingredient'
  UNION ALL SELECT '罗宋汤', '洋葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 78 洋葱汤：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '洋葱汤' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '洋葱汤', '汤', 'type'
  UNION ALL SELECT '洋葱汤', '鲜', 'taste'
  UNION ALL SELECT '洋葱汤', '甜', 'taste'
  UNION ALL SELECT '洋葱汤', '开心', 'mood'
  UNION ALL SELECT '洋葱汤', '午餐', 'meal'
  UNION ALL SELECT '洋葱汤', '晚餐', 'meal'
  UNION ALL SELECT '洋葱汤', '牛奶', 'ingredient'
  UNION ALL SELECT '洋葱汤', '洋葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 79 海鲜浓汤：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '海鲜浓汤' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '海鲜浓汤', '汤', 'type'
  UNION ALL SELECT '海鲜浓汤', '鲜', 'taste'
  UNION ALL SELECT '海鲜浓汤', '高蛋白', 'health'
  UNION ALL SELECT '海鲜浓汤', '开心', 'mood'
  UNION ALL SELECT '海鲜浓汤', '晚餐', 'meal'
  UNION ALL SELECT '海鲜浓汤', '海鲜', 'ingredient'
  UNION ALL SELECT '海鲜浓汤', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 80 蛤蜊浓汤：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '蛤蜊浓汤' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '蛤蜊浓汤', '汤', 'type'
  UNION ALL SELECT '蛤蜊浓汤', '鲜', 'taste'
  UNION ALL SELECT '蛤蜊浓汤', '高蛋白', 'health'
  UNION ALL SELECT '蛤蜊浓汤', '开心', 'mood'
  UNION ALL SELECT '蛤蜊浓汤', '午餐', 'meal'
  UNION ALL SELECT '蛤蜊浓汤', '晚餐', 'meal'
  UNION ALL SELECT '蛤蜊浓汤', '海鲜', 'ingredient'
  UNION ALL SELECT '蛤蜊浓汤', '牛奶', 'ingredient'
  UNION ALL SELECT '蛤蜊浓汤', '猪肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 81 玉米浓汤：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '玉米浓汤' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '玉米浓汤', '汤', 'type'
  UNION ALL SELECT '玉米浓汤', '甜', 'taste'
  UNION ALL SELECT '玉米浓汤', '清淡', 'taste'
  UNION ALL SELECT '玉米浓汤', '蔬菜', 'health'
  UNION ALL SELECT '玉米浓汤', '开心', 'mood'
  UNION ALL SELECT '玉米浓汤', '没胃口', 'mood'
  UNION ALL SELECT '玉米浓汤', '午餐', 'meal'
  UNION ALL SELECT '玉米浓汤', '晚餐', 'meal'
  UNION ALL SELECT '玉米浓汤', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 82 西班牙冷汤：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '西班牙冷汤' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '西班牙冷汤', '汤', 'type'
  UNION ALL SELECT '西班牙冷汤', '酸甜', 'taste'
  UNION ALL SELECT '西班牙冷汤', '清淡', 'taste'
  UNION ALL SELECT '西班牙冷汤', '蔬菜', 'health'
  UNION ALL SELECT '西班牙冷汤', '没胃口', 'mood'
  UNION ALL SELECT '西班牙冷汤', '午餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 83 蒜香面包：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '蒜香面包' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '蒜香面包', '小食', 'type'
  UNION ALL SELECT '蒜香面包', '鲜', 'taste'
  UNION ALL SELECT '蒜香面包', '重口', 'taste'
  UNION ALL SELECT '蒜香面包', '开心', 'mood'
  UNION ALL SELECT '蒜香面包', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 84 芝士焗蘑菇：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '芝士焗蘑菇' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '芝士焗蘑菇', '小食', 'type'
  UNION ALL SELECT '芝士焗蘑菇', '鲜', 'taste'
  UNION ALL SELECT '芝士焗蘑菇', '高蛋白', 'health'
  UNION ALL SELECT '芝士焗蘑菇', '开心', 'mood'
  UNION ALL SELECT '芝士焗蘑菇', '午餐', 'meal'
  UNION ALL SELECT '芝士焗蘑菇', '晚餐', 'meal'
  UNION ALL SELECT '芝士焗蘑菇', '牛奶', 'ingredient'
  UNION ALL SELECT '芝士焗蘑菇', '香菇', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 85 炸鸡翅：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '炸鸡翅' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '炸鸡翅', '炸物', 'type'
  UNION ALL SELECT '炸鸡翅', '鲜', 'taste'
  UNION ALL SELECT '炸鸡翅', '重口', 'taste'
  UNION ALL SELECT '炸鸡翅', '油炸', 'health'
  UNION ALL SELECT '炸鸡翅', '开心', 'mood'
  UNION ALL SELECT '炸鸡翅', '下午茶', 'meal'
  UNION ALL SELECT '炸鸡翅', '夜宵', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 86 西冷牛排：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '西冷牛排' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '西冷牛排', '家常菜', 'type'
  UNION ALL SELECT '西冷牛排', '鲜', 'taste'
  UNION ALL SELECT '西冷牛排', '高蛋白', 'health'
  UNION ALL SELECT '西冷牛排', '想犒劳自己', 'mood'
  UNION ALL SELECT '西冷牛排', '午餐', 'meal'
  UNION ALL SELECT '西冷牛排', '晚餐', 'meal'
  UNION ALL SELECT '西冷牛排', '牛羊肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 87 肋眼牛排：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '肋眼牛排' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '肋眼牛排', '家常菜', 'type'
  UNION ALL SELECT '肋眼牛排', '鲜', 'taste'
  UNION ALL SELECT '肋眼牛排', '重口', 'taste'
  UNION ALL SELECT '肋眼牛排', '高蛋白', 'health'
  UNION ALL SELECT '肋眼牛排', '想犒劳自己', 'mood'
  UNION ALL SELECT '肋眼牛排', '晚餐', 'meal'
  UNION ALL SELECT '肋眼牛排', '牛羊肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 88 黑椒牛排：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '黑椒牛排' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '黑椒牛排', '家常菜', 'type'
  UNION ALL SELECT '黑椒牛排', '鲜', 'taste'
  UNION ALL SELECT '黑椒牛排', '重口', 'taste'
  UNION ALL SELECT '黑椒牛排', '高蛋白', 'health'
  UNION ALL SELECT '黑椒牛排', '开心', 'mood'
  UNION ALL SELECT '黑椒牛排', '午餐', 'meal'
  UNION ALL SELECT '黑椒牛排', '晚餐', 'meal'
  UNION ALL SELECT '黑椒牛排', '牛羊肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 89 惠灵顿牛排：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '惠灵顿牛排' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '惠灵顿牛排', '家常菜', 'type'
  UNION ALL SELECT '惠灵顿牛排', '鲜', 'taste'
  UNION ALL SELECT '惠灵顿牛排', '高蛋白', 'health'
  UNION ALL SELECT '惠灵顿牛排', '想犒劳自己', 'mood'
  UNION ALL SELECT '惠灵顿牛排', '晚餐', 'meal'
  UNION ALL SELECT '惠灵顿牛排', '牛羊肉', 'ingredient'
  UNION ALL SELECT '惠灵顿牛排', '香菇', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 90 红酒炖牛肉：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '红酒炖牛肉' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '红酒炖牛肉', '家常菜', 'type'
  UNION ALL SELECT '红酒炖牛肉', '鲜', 'taste'
  UNION ALL SELECT '红酒炖牛肉', '重口', 'taste'
  UNION ALL SELECT '红酒炖牛肉', '高蛋白', 'health'
  UNION ALL SELECT '红酒炖牛肉', '想犒劳自己', 'mood'
  UNION ALL SELECT '红酒炖牛肉', '午餐', 'meal'
  UNION ALL SELECT '红酒炖牛肉', '晚餐', 'meal'
  UNION ALL SELECT '红酒炖牛肉', '牛羊肉', 'ingredient'
  UNION ALL SELECT '红酒炖牛肉', '洋葱', 'ingredient'
  UNION ALL SELECT '红酒炖牛肉', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 91 香煎羊排：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '香煎羊排' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '香煎羊排', '家常菜', 'type'
  UNION ALL SELECT '香煎羊排', '鲜', 'taste'
  UNION ALL SELECT '香煎羊排', '重口', 'taste'
  UNION ALL SELECT '香煎羊排', '高蛋白', 'health'
  UNION ALL SELECT '香煎羊排', '想犒劳自己', 'mood'
  UNION ALL SELECT '香煎羊排', '晚餐', 'meal'
  UNION ALL SELECT '香煎羊排', '牛羊肉', 'ingredient'
  UNION ALL SELECT '香煎羊排', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 92 烤猪肋排：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '烤猪肋排' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '烤猪肋排', '烧烤', 'type'
  UNION ALL SELECT '烤猪肋排', '甜', 'taste'
  UNION ALL SELECT '烤猪肋排', '重口', 'taste'
  UNION ALL SELECT '烤猪肋排', '高蛋白', 'health'
  UNION ALL SELECT '烤猪肋排', '开心', 'mood'
  UNION ALL SELECT '烤猪肋排', '想犒劳自己', 'mood'
  UNION ALL SELECT '烤猪肋排', '晚餐', 'meal'
  UNION ALL SELECT '烤猪肋排', '猪肉', 'ingredient'
  UNION ALL SELECT '烤猪肋排', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 93 烤半鸡：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '烤半鸡' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '烤半鸡', '烧烤', 'type'
  UNION ALL SELECT '烤半鸡', '鲜', 'taste'
  UNION ALL SELECT '烤半鸡', '重口', 'taste'
  UNION ALL SELECT '烤半鸡', '高蛋白', 'health'
  UNION ALL SELECT '烤半鸡', '开心', 'mood'
  UNION ALL SELECT '烤半鸡', '午餐', 'meal'
  UNION ALL SELECT '烤半鸡', '晚餐', 'meal'
  UNION ALL SELECT '烤半鸡', '姜', 'ingredient'
  UNION ALL SELECT '烤半鸡', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 94 烤三文鱼：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '烤三文鱼' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '烤三文鱼', '家常菜', 'type'
  UNION ALL SELECT '烤三文鱼', '鲜', 'taste'
  UNION ALL SELECT '烤三文鱼', '高蛋白', 'health'
  UNION ALL SELECT '烤三文鱼', '开心', 'mood'
  UNION ALL SELECT '烤三文鱼', '平静', 'mood'
  UNION ALL SELECT '烤三文鱼', '午餐', 'meal'
  UNION ALL SELECT '烤三文鱼', '晚餐', 'meal'
  UNION ALL SELECT '烤三文鱼', '海鲜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 95 香煎鳕鱼：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '香煎鳕鱼' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '香煎鳕鱼', '家常菜', 'type'
  UNION ALL SELECT '香煎鳕鱼', '鲜', 'taste'
  UNION ALL SELECT '香煎鳕鱼', '高蛋白', 'health'
  UNION ALL SELECT '香煎鳕鱼', '平静', 'mood'
  UNION ALL SELECT '香煎鳕鱼', '午餐', 'meal'
  UNION ALL SELECT '香煎鳕鱼', '晚餐', 'meal'
  UNION ALL SELECT '香煎鳕鱼', '海鲜', 'ingredient'
  UNION ALL SELECT '香煎鳕鱼', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 96 香煎龙利鱼：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '香煎龙利鱼' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '香煎龙利鱼', '家常菜', 'type'
  UNION ALL SELECT '香煎龙利鱼', '鲜', 'taste'
  UNION ALL SELECT '香煎龙利鱼', '高蛋白', 'health'
  UNION ALL SELECT '香煎龙利鱼', '平静', 'mood'
  UNION ALL SELECT '香煎龙利鱼', '没胃口', 'mood'
  UNION ALL SELECT '香煎龙利鱼', '午餐', 'meal'
  UNION ALL SELECT '香煎龙利鱼', '晚餐', 'meal'
  UNION ALL SELECT '香煎龙利鱼', '海鲜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 97 烤鸡腿：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '烤鸡腿' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '烤鸡腿', '烧烤', 'type'
  UNION ALL SELECT '烤鸡腿', '鲜', 'taste'
  UNION ALL SELECT '烤鸡腿', '重口', 'taste'
  UNION ALL SELECT '烤鸡腿', '高蛋白', 'health'
  UNION ALL SELECT '烤鸡腿', '开心', 'mood'
  UNION ALL SELECT '烤鸡腿', '午餐', 'meal'
  UNION ALL SELECT '烤鸡腿', '晚餐', 'meal'
  UNION ALL SELECT '烤鸡腿', '姜', 'ingredient'
  UNION ALL SELECT '烤鸡腿', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 98 芝士汉堡：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '芝士汉堡' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '芝士汉堡', '小食', 'type'
  UNION ALL SELECT '芝士汉堡', '鲜', 'taste'
  UNION ALL SELECT '芝士汉堡', '重口', 'taste'
  UNION ALL SELECT '芝士汉堡', '高蛋白', 'health'
  UNION ALL SELECT '芝士汉堡', '开心', 'mood'
  UNION ALL SELECT '芝士汉堡', '午餐', 'meal'
  UNION ALL SELECT '芝士汉堡', '晚餐', 'meal'
  UNION ALL SELECT '芝士汉堡', '牛羊肉', 'ingredient'
  UNION ALL SELECT '芝士汉堡', '牛奶', 'ingredient'
  UNION ALL SELECT '芝士汉堡', '洋葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 99 牛肉汉堡：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '牛肉汉堡' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '牛肉汉堡', '小食', 'type'
  UNION ALL SELECT '牛肉汉堡', '鲜', 'taste'
  UNION ALL SELECT '牛肉汉堡', '重口', 'taste'
  UNION ALL SELECT '牛肉汉堡', '高蛋白', 'health'
  UNION ALL SELECT '牛肉汉堡', '开心', 'mood'
  UNION ALL SELECT '牛肉汉堡', '午餐', 'meal'
  UNION ALL SELECT '牛肉汉堡', '晚餐', 'meal'
  UNION ALL SELECT '牛肉汉堡', '牛羊肉', 'ingredient'
  UNION ALL SELECT '牛肉汉堡', '洋葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 100 炸鸡汉堡：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '炸鸡汉堡' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '炸鸡汉堡', '小食', 'type'
  UNION ALL SELECT '炸鸡汉堡', '鲜', 'taste'
  UNION ALL SELECT '炸鸡汉堡', '重口', 'taste'
  UNION ALL SELECT '炸鸡汉堡', '油炸', 'health'
  UNION ALL SELECT '炸鸡汉堡', '开心', 'mood'
  UNION ALL SELECT '炸鸡汉堡', '午餐', 'meal'
  UNION ALL SELECT '炸鸡汉堡', '晚餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 101 培根汉堡：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '培根汉堡' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '培根汉堡', '小食', 'type'
  UNION ALL SELECT '培根汉堡', '鲜', 'taste'
  UNION ALL SELECT '培根汉堡', '重口', 'taste'
  UNION ALL SELECT '培根汉堡', '高蛋白', 'health'
  UNION ALL SELECT '培根汉堡', '开心', 'mood'
  UNION ALL SELECT '培根汉堡', '午餐', 'meal'
  UNION ALL SELECT '培根汉堡', '晚餐', 'meal'
  UNION ALL SELECT '培根汉堡', '猪肉', 'ingredient'
  UNION ALL SELECT '培根汉堡', '牛羊肉', 'ingredient'
  UNION ALL SELECT '培根汉堡', '洋葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 102 牛肉卷：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '牛肉卷' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '牛肉卷', '小食', 'type'
  UNION ALL SELECT '牛肉卷', '鲜', 'taste'
  UNION ALL SELECT '牛肉卷', '重口', 'taste'
  UNION ALL SELECT '牛肉卷', '高蛋白', 'health'
  UNION ALL SELECT '牛肉卷', '开心', 'mood'
  UNION ALL SELECT '牛肉卷', '午餐', 'meal'
  UNION ALL SELECT '牛肉卷', '牛羊肉', 'ingredient'
  UNION ALL SELECT '牛肉卷', '洋葱', 'ingredient'
  UNION ALL SELECT '牛肉卷', '青椒', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 103 土豆泥：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '土豆泥' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '土豆泥', '小食', 'type'
  UNION ALL SELECT '土豆泥', '甜', 'taste'
  UNION ALL SELECT '土豆泥', '清淡', 'taste'
  UNION ALL SELECT '土豆泥', '开心', 'mood'
  UNION ALL SELECT '土豆泥', '午餐', 'meal'
  UNION ALL SELECT '土豆泥', '晚餐', 'meal'
  UNION ALL SELECT '土豆泥', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 104 芝士焗土豆：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '芝士焗土豆' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '芝士焗土豆', '小食', 'type'
  UNION ALL SELECT '芝士焗土豆', '鲜', 'taste'
  UNION ALL SELECT '芝士焗土豆', '高蛋白', 'health'
  UNION ALL SELECT '芝士焗土豆', '开心', 'mood'
  UNION ALL SELECT '芝士焗土豆', '午餐', 'meal'
  UNION ALL SELECT '芝士焗土豆', '晚餐', 'meal'
  UNION ALL SELECT '芝士焗土豆', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 105 奶油培根意面：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '奶油培根意面' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '奶油培根意面', '面', 'type'
  UNION ALL SELECT '奶油培根意面', '鲜', 'taste'
  UNION ALL SELECT '奶油培根意面', '重口', 'taste'
  UNION ALL SELECT '奶油培根意面', '高蛋白', 'health'
  UNION ALL SELECT '奶油培根意面', '开心', 'mood'
  UNION ALL SELECT '奶油培根意面', '想犒劳自己', 'mood'
  UNION ALL SELECT '奶油培根意面', '午餐', 'meal'
  UNION ALL SELECT '奶油培根意面', '晚餐', 'meal'
  UNION ALL SELECT '奶油培根意面', '猪肉', 'ingredient'
  UNION ALL SELECT '奶油培根意面', '牛奶', 'ingredient'
  UNION ALL SELECT '奶油培根意面', '鸡蛋', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 106 番茄海鲜意面：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '番茄海鲜意面' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '番茄海鲜意面', '面', 'type'
  UNION ALL SELECT '番茄海鲜意面', '酸甜', 'taste'
  UNION ALL SELECT '番茄海鲜意面', '鲜', 'taste'
  UNION ALL SELECT '番茄海鲜意面', '高蛋白', 'health'
  UNION ALL SELECT '番茄海鲜意面', '开心', 'mood'
  UNION ALL SELECT '番茄海鲜意面', '午餐', 'meal'
  UNION ALL SELECT '番茄海鲜意面', '晚餐', 'meal'
  UNION ALL SELECT '番茄海鲜意面', '海鲜', 'ingredient'
  UNION ALL SELECT '番茄海鲜意面', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 107 青酱意面：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '青酱意面' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '青酱意面', '面', 'type'
  UNION ALL SELECT '青酱意面', '鲜', 'taste'
  UNION ALL SELECT '青酱意面', '清淡', 'taste'
  UNION ALL SELECT '青酱意面', '开心', 'mood'
  UNION ALL SELECT '青酱意面', '平静', 'mood'
  UNION ALL SELECT '青酱意面', '午餐', 'meal'
  UNION ALL SELECT '青酱意面', '晚餐', 'meal'
  UNION ALL SELECT '青酱意面', '牛奶', 'ingredient'
  UNION ALL SELECT '青酱意面', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 108 黑椒牛柳意面：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '黑椒牛柳意面' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '黑椒牛柳意面', '面', 'type'
  UNION ALL SELECT '黑椒牛柳意面', '鲜', 'taste'
  UNION ALL SELECT '黑椒牛柳意面', '重口', 'taste'
  UNION ALL SELECT '黑椒牛柳意面', '高蛋白', 'health'
  UNION ALL SELECT '黑椒牛柳意面', '开心', 'mood'
  UNION ALL SELECT '黑椒牛柳意面', '午餐', 'meal'
  UNION ALL SELECT '黑椒牛柳意面', '晚餐', 'meal'
  UNION ALL SELECT '黑椒牛柳意面', '牛羊肉', 'ingredient'
  UNION ALL SELECT '黑椒牛柳意面', '青椒', 'ingredient'
  UNION ALL SELECT '黑椒牛柳意面', '洋葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 109 通心粉：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '通心粉' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '通心粉', '面', 'type'
  UNION ALL SELECT '通心粉', '酸甜', 'taste'
  UNION ALL SELECT '通心粉', '开心', 'mood'
  UNION ALL SELECT '通心粉', '午餐', 'meal'
  UNION ALL SELECT '通心粉', '晚餐', 'meal'
  UNION ALL SELECT '通心粉', '猪肉', 'ingredient'
  UNION ALL SELECT '通心粉', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 110 奶油蘑菇意面：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '奶油蘑菇意面' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '奶油蘑菇意面', '面', 'type'
  UNION ALL SELECT '奶油蘑菇意面', '鲜', 'taste'
  UNION ALL SELECT '奶油蘑菇意面', '重口', 'taste'
  UNION ALL SELECT '奶油蘑菇意面', '开心', 'mood'
  UNION ALL SELECT '奶油蘑菇意面', '午餐', 'meal'
  UNION ALL SELECT '奶油蘑菇意面', '晚餐', 'meal'
  UNION ALL SELECT '奶油蘑菇意面', '牛奶', 'ingredient'
  UNION ALL SELECT '奶油蘑菇意面', '香菇', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 111 玛格丽特披萨：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '玛格丽特披萨' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '玛格丽特披萨', '饼', 'type'
  UNION ALL SELECT '玛格丽特披萨', '酸甜', 'taste'
  UNION ALL SELECT '玛格丽特披萨', '鲜', 'taste'
  UNION ALL SELECT '玛格丽特披萨', '开心', 'mood'
  UNION ALL SELECT '玛格丽特披萨', '午餐', 'meal'
  UNION ALL SELECT '玛格丽特披萨', '晚餐', 'meal'
  UNION ALL SELECT '玛格丽特披萨', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 112 培根蘑菇披萨：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '培根蘑菇披萨' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '培根蘑菇披萨', '饼', 'type'
  UNION ALL SELECT '培根蘑菇披萨', '鲜', 'taste'
  UNION ALL SELECT '培根蘑菇披萨', '重口', 'taste'
  UNION ALL SELECT '培根蘑菇披萨', '高蛋白', 'health'
  UNION ALL SELECT '培根蘑菇披萨', '开心', 'mood'
  UNION ALL SELECT '培根蘑菇披萨', '午餐', 'meal'
  UNION ALL SELECT '培根蘑菇披萨', '晚餐', 'meal'
  UNION ALL SELECT '培根蘑菇披萨', '猪肉', 'ingredient'
  UNION ALL SELECT '培根蘑菇披萨', '牛奶', 'ingredient'
  UNION ALL SELECT '培根蘑菇披萨', '香菇', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 113 海鲜披萨：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '海鲜披萨' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '海鲜披萨', '饼', 'type'
  UNION ALL SELECT '海鲜披萨', '鲜', 'taste'
  UNION ALL SELECT '海鲜披萨', '高蛋白', 'health'
  UNION ALL SELECT '海鲜披萨', '开心', 'mood'
  UNION ALL SELECT '海鲜披萨', '午餐', 'meal'
  UNION ALL SELECT '海鲜披萨', '晚餐', 'meal'
  UNION ALL SELECT '海鲜披萨', '海鲜', 'ingredient'
  UNION ALL SELECT '海鲜披萨', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 114 榴莲披萨：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '榴莲披萨' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '榴莲披萨', '饼', 'type'
  UNION ALL SELECT '榴莲披萨', '甜', 'taste'
  UNION ALL SELECT '榴莲披萨', '开心', 'mood'
  UNION ALL SELECT '榴莲披萨', '想犒劳自己', 'mood'
  UNION ALL SELECT '榴莲披萨', '午餐', 'meal'
  UNION ALL SELECT '榴莲披萨', '晚餐', 'meal'
  UNION ALL SELECT '榴莲披萨', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 115 腊肠披萨：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '腊肠披萨' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '腊肠披萨', '饼', 'type'
  UNION ALL SELECT '腊肠披萨', '鲜', 'taste'
  UNION ALL SELECT '腊肠披萨', '重口', 'taste'
  UNION ALL SELECT '腊肠披萨', '高蛋白', 'health'
  UNION ALL SELECT '腊肠披萨', '开心', 'mood'
  UNION ALL SELECT '腊肠披萨', '午餐', 'meal'
  UNION ALL SELECT '腊肠披萨', '晚餐', 'meal'
  UNION ALL SELECT '腊肠披萨', '猪肉', 'ingredient'
  UNION ALL SELECT '腊肠披萨', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 116 法式咸派：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '法式咸派' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '法式咸派', '饼', 'type'
  UNION ALL SELECT '法式咸派', '鲜', 'taste'
  UNION ALL SELECT '法式咸派', '高蛋白', 'health'
  UNION ALL SELECT '法式咸派', '开心', 'mood'
  UNION ALL SELECT '法式咸派', '午餐', 'meal'
  UNION ALL SELECT '法式咸派', '鸡蛋', 'ingredient'
  UNION ALL SELECT '法式咸派', '猪肉', 'ingredient'
  UNION ALL SELECT '法式咸派', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 117 法式红酒鸡：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '法式红酒鸡' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '法式红酒鸡', '家常菜', 'type'
  UNION ALL SELECT '法式红酒鸡', '鲜', 'taste'
  UNION ALL SELECT '法式红酒鸡', '重口', 'taste'
  UNION ALL SELECT '法式红酒鸡', '高蛋白', 'health'
  UNION ALL SELECT '法式红酒鸡', '开心', 'mood'
  UNION ALL SELECT '法式红酒鸡', '午餐', 'meal'
  UNION ALL SELECT '法式红酒鸡', '晚餐', 'meal'
  UNION ALL SELECT '法式红酒鸡', '姜', 'ingredient'
  UNION ALL SELECT '法式红酒鸡', '洋葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 118 法式油封鸭腿：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '法式油封鸭腿' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '法式油封鸭腿', '家常菜', 'type'
  UNION ALL SELECT '法式油封鸭腿', '鲜', 'taste'
  UNION ALL SELECT '法式油封鸭腿', '重口', 'taste'
  UNION ALL SELECT '法式油封鸭腿', '高蛋白', 'health'
  UNION ALL SELECT '法式油封鸭腿', '想犒劳自己', 'mood'
  UNION ALL SELECT '法式油封鸭腿', '晚餐', 'meal'
  UNION ALL SELECT '法式油封鸭腿', '姜', 'ingredient'
  UNION ALL SELECT '法式油封鸭腿', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 119 德式烤猪肘：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '德式烤猪肘' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '德式烤猪肘', '家常菜', 'type'
  UNION ALL SELECT '德式烤猪肘', '鲜', 'taste'
  UNION ALL SELECT '德式烤猪肘', '重口', 'taste'
  UNION ALL SELECT '德式烤猪肘', '高蛋白', 'health'
  UNION ALL SELECT '德式烤猪肘', '想犒劳自己', 'mood'
  UNION ALL SELECT '德式烤猪肘', '晚餐', 'meal'
  UNION ALL SELECT '德式烤猪肘', '猪肉', 'ingredient'
  UNION ALL SELECT '德式烤猪肘', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 120 德式香肠：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '德式香肠' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '德式香肠', '小食', 'type'
  UNION ALL SELECT '德式香肠', '鲜', 'taste'
  UNION ALL SELECT '德式香肠', '重口', 'taste'
  UNION ALL SELECT '德式香肠', '高蛋白', 'health'
  UNION ALL SELECT '德式香肠', '开心', 'mood'
  UNION ALL SELECT '德式香肠', '午餐', 'meal'
  UNION ALL SELECT '德式香肠', '晚餐', 'meal'
  UNION ALL SELECT '德式香肠', '猪肉', 'ingredient'
  UNION ALL SELECT '德式香肠', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 121 意式海鲜烩饭：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '意式海鲜烩饭' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '意式海鲜烩饭', '饭', 'type'
  UNION ALL SELECT '意式海鲜烩饭', '鲜', 'taste'
  UNION ALL SELECT '意式海鲜烩饭', '高蛋白', 'health'
  UNION ALL SELECT '意式海鲜烩饭', '开心', 'mood'
  UNION ALL SELECT '意式海鲜烩饭', '午餐', 'meal'
  UNION ALL SELECT '意式海鲜烩饭', '晚餐', 'meal'
  UNION ALL SELECT '意式海鲜烩饭', '海鲜', 'ingredient'
  UNION ALL SELECT '意式海鲜烩饭', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 122 意式蔬菜汤：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '意式蔬菜汤' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '意式蔬菜汤', '汤', 'type'
  UNION ALL SELECT '意式蔬菜汤', '清淡', 'taste'
  UNION ALL SELECT '意式蔬菜汤', '酸甜', 'taste'
  UNION ALL SELECT '意式蔬菜汤', '蔬菜', 'health'
  UNION ALL SELECT '意式蔬菜汤', '平静', 'mood'
  UNION ALL SELECT '意式蔬菜汤', '午餐', 'meal'
  UNION ALL SELECT '意式蔬菜汤', '晚餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 123 意式生火腿蜜瓜：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '意式生火腿蜜瓜' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '意式生火腿蜜瓜', '凉菜', 'type'
  UNION ALL SELECT '意式生火腿蜜瓜', '甜', 'taste'
  UNION ALL SELECT '意式生火腿蜜瓜', '鲜', 'taste'
  UNION ALL SELECT '意式生火腿蜜瓜', '高蛋白', 'health'
  UNION ALL SELECT '意式生火腿蜜瓜', '开心', 'mood'
  UNION ALL SELECT '意式生火腿蜜瓜', '下午茶', 'meal'
  UNION ALL SELECT '意式生火腿蜜瓜', '午餐', 'meal'
  UNION ALL SELECT '意式生火腿蜜瓜', '猪肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 124 意式奶冻：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '意式奶冻' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '意式奶冻', '甜品', 'type'
  UNION ALL SELECT '意式奶冻', '甜', 'taste'
  UNION ALL SELECT '意式奶冻', '开心', 'mood'
  UNION ALL SELECT '意式奶冻', '下午茶', 'meal'
  UNION ALL SELECT '意式奶冻', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 125 焦糖布丁：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '焦糖布丁' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '焦糖布丁', '甜品', 'type'
  UNION ALL SELECT '焦糖布丁', '甜', 'taste'
  UNION ALL SELECT '焦糖布丁', '开心', 'mood'
  UNION ALL SELECT '焦糖布丁', '下午茶', 'meal'
  UNION ALL SELECT '焦糖布丁', '牛奶', 'ingredient'
  UNION ALL SELECT '焦糖布丁', '鸡蛋', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 126 巧克力熔岩蛋糕：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '巧克力熔岩蛋糕' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '巧克力熔岩蛋糕', '甜品', 'type'
  UNION ALL SELECT '巧克力熔岩蛋糕', '甜', 'taste'
  UNION ALL SELECT '巧克力熔岩蛋糕', '开心', 'mood'
  UNION ALL SELECT '巧克力熔岩蛋糕', '下午茶', 'meal'
  UNION ALL SELECT '巧克力熔岩蛋糕', '牛奶', 'ingredient'
  UNION ALL SELECT '巧克力熔岩蛋糕', '鸡蛋', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 127 苹果派：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '苹果派' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '苹果派', '甜品', 'type'
  UNION ALL SELECT '苹果派', '甜', 'taste'
  UNION ALL SELECT '苹果派', '开心', 'mood'
  UNION ALL SELECT '苹果派', '下午茶', 'meal'
  UNION ALL SELECT '苹果派', '牛奶', 'ingredient'
  UNION ALL SELECT '苹果派', '鸡蛋', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 128 蓝莓芝士蛋糕：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '蓝莓芝士蛋糕' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '蓝莓芝士蛋糕', '甜品', 'type'
  UNION ALL SELECT '蓝莓芝士蛋糕', '甜', 'taste'
  UNION ALL SELECT '蓝莓芝士蛋糕', '开心', 'mood'
  UNION ALL SELECT '蓝莓芝士蛋糕', '下午茶', 'meal'
  UNION ALL SELECT '蓝莓芝士蛋糕', '牛奶', 'ingredient'
  UNION ALL SELECT '蓝莓芝士蛋糕', '鸡蛋', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 129 纽约芝士蛋糕：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '纽约芝士蛋糕' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '纽约芝士蛋糕', '甜品', 'type'
  UNION ALL SELECT '纽约芝士蛋糕', '甜', 'taste'
  UNION ALL SELECT '纽约芝士蛋糕', '开心', 'mood'
  UNION ALL SELECT '纽约芝士蛋糕', '下午茶', 'meal'
  UNION ALL SELECT '纽约芝士蛋糕', '牛奶', 'ingredient'
  UNION ALL SELECT '纽约芝士蛋糕', '鸡蛋', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 130 甜甜圈：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '甜甜圈' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '甜甜圈', '甜品', 'type'
  UNION ALL SELECT '甜甜圈', '甜', 'taste'
  UNION ALL SELECT '甜甜圈', '油炸', 'health'
  UNION ALL SELECT '甜甜圈', '开心', 'mood'
  UNION ALL SELECT '甜甜圈', '下午茶', 'meal'
  UNION ALL SELECT '甜甜圈', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 131 冰淇淋：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '冰淇淋' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '冰淇淋', '甜品', 'type'
  UNION ALL SELECT '冰淇淋', '甜', 'taste'
  UNION ALL SELECT '冰淇淋', '开心', 'mood'
  UNION ALL SELECT '冰淇淋', '下午茶', 'meal'
  UNION ALL SELECT '冰淇淋', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 132 美式咖啡：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '美式咖啡' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '美式咖啡', '饮品', 'type'
  UNION ALL SELECT '美式咖啡', '重口', 'taste'
  UNION ALL SELECT '美式咖啡', '开心', 'mood'
  UNION ALL SELECT '美式咖啡', '疲惫', 'mood'
  UNION ALL SELECT '美式咖啡', '早餐', 'meal'
  UNION ALL SELECT '美式咖啡', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 133 拿铁咖啡：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '拿铁咖啡' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '拿铁咖啡', '饮品', 'type'
  UNION ALL SELECT '拿铁咖啡', '甜', 'taste'
  UNION ALL SELECT '拿铁咖啡', '清淡', 'taste'
  UNION ALL SELECT '拿铁咖啡', '高蛋白', 'health'
  UNION ALL SELECT '拿铁咖啡', '开心', 'mood'
  UNION ALL SELECT '拿铁咖啡', '疲惫', 'mood'
  UNION ALL SELECT '拿铁咖啡', '早餐', 'meal'
  UNION ALL SELECT '拿铁咖啡', '下午茶', 'meal'
  UNION ALL SELECT '拿铁咖啡', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 134 卡布奇诺：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '卡布奇诺' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '卡布奇诺', '饮品', 'type'
  UNION ALL SELECT '卡布奇诺', '甜', 'taste'
  UNION ALL SELECT '卡布奇诺', '高蛋白', 'health'
  UNION ALL SELECT '卡布奇诺', '开心', 'mood'
  UNION ALL SELECT '卡布奇诺', '早餐', 'meal'
  UNION ALL SELECT '卡布奇诺', '下午茶', 'meal'
  UNION ALL SELECT '卡布奇诺', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 135 摩卡咖啡：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '摩卡咖啡' AS dish_name, '西式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '摩卡咖啡', '饮品', 'type'
  UNION ALL SELECT '摩卡咖啡', '甜', 'taste'
  UNION ALL SELECT '摩卡咖啡', '高蛋白', 'health'
  UNION ALL SELECT '摩卡咖啡', '开心', 'mood'
  UNION ALL SELECT '摩卡咖啡', '下午茶', 'meal'
  UNION ALL SELECT '摩卡咖啡', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 136 鱼香茄子：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '鱼香茄子' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '鱼香茄子', '家常菜', 'type'
  UNION ALL SELECT '鱼香茄子', '川味', 'taste'
  UNION ALL SELECT '鱼香茄子', '重口', 'taste'
  UNION ALL SELECT '鱼香茄子', '辣', 'taste'
  UNION ALL SELECT '鱼香茄子', '开心', 'mood'
  UNION ALL SELECT '鱼香茄子', '没胃口', 'mood'
  UNION ALL SELECT '鱼香茄子', '午餐', 'meal'
  UNION ALL SELECT '鱼香茄子', '晚餐', 'meal'
  UNION ALL SELECT '鱼香茄子', '蒜', 'ingredient'
  UNION ALL SELECT '鱼香茄子', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 137 鱼香豆腐：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '鱼香豆腐' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '鱼香豆腐', '家常菜', 'type'
  UNION ALL SELECT '鱼香豆腐', '川味', 'taste'
  UNION ALL SELECT '鱼香豆腐', '重口', 'taste'
  UNION ALL SELECT '鱼香豆腐', '酸甜', 'taste'
  UNION ALL SELECT '鱼香豆腐', '高蛋白', 'health'
  UNION ALL SELECT '鱼香豆腐', '开心', 'mood'
  UNION ALL SELECT '鱼香豆腐', '没胃口', 'mood'
  UNION ALL SELECT '鱼香豆腐', '午餐', 'meal'
  UNION ALL SELECT '鱼香豆腐', '晚餐', 'meal'
  UNION ALL SELECT '鱼香豆腐', '蒜', 'ingredient'
  UNION ALL SELECT '鱼香豆腐', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 138 家常豆腐：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '家常豆腐' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '家常豆腐', '家常菜', 'type'
  UNION ALL SELECT '家常豆腐', '川味', 'taste'
  UNION ALL SELECT '家常豆腐', '重口', 'taste'
  UNION ALL SELECT '家常豆腐', '辣', 'taste'
  UNION ALL SELECT '家常豆腐', '高蛋白', 'health'
  UNION ALL SELECT '家常豆腐', '开心', 'mood'
  UNION ALL SELECT '家常豆腐', '午餐', 'meal'
  UNION ALL SELECT '家常豆腐', '晚餐', 'meal'
  UNION ALL SELECT '家常豆腐', '蒜', 'ingredient'
  UNION ALL SELECT '家常豆腐', '青椒', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 139 熊掌豆腐：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '熊掌豆腐' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '熊掌豆腐', '家常菜', 'type'
  UNION ALL SELECT '熊掌豆腐', '川味', 'taste'
  UNION ALL SELECT '熊掌豆腐', '重口', 'taste'
  UNION ALL SELECT '熊掌豆腐', '高蛋白', 'health'
  UNION ALL SELECT '熊掌豆腐', '开心', 'mood'
  UNION ALL SELECT '熊掌豆腐', '午餐', 'meal'
  UNION ALL SELECT '熊掌豆腐', '晚餐', 'meal'
  UNION ALL SELECT '熊掌豆腐', '蒜', 'ingredient'
  UNION ALL SELECT '熊掌豆腐', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 140 宫保虾仁：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '宫保虾仁' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '宫保虾仁', '家常菜', 'type'
  UNION ALL SELECT '宫保虾仁', '川味', 'taste'
  UNION ALL SELECT '宫保虾仁', '酸甜', 'taste'
  UNION ALL SELECT '宫保虾仁', '高蛋白', 'health'
  UNION ALL SELECT '宫保虾仁', '开心', 'mood'
  UNION ALL SELECT '宫保虾仁', '午餐', 'meal'
  UNION ALL SELECT '宫保虾仁', '晚餐', 'meal'
  UNION ALL SELECT '宫保虾仁', '花生', 'ingredient'
  UNION ALL SELECT '宫保虾仁', '海鲜', 'ingredient'
  UNION ALL SELECT '宫保虾仁', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 141 干锅花菜：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '干锅花菜' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '干锅花菜', '家常菜', 'type'
  UNION ALL SELECT '干锅花菜', '川味', 'taste'
  UNION ALL SELECT '干锅花菜', '辣', 'taste'
  UNION ALL SELECT '干锅花菜', '蔬菜', 'health'
  UNION ALL SELECT '干锅花菜', '开心', 'mood'
  UNION ALL SELECT '干锅花菜', '午餐', 'meal'
  UNION ALL SELECT '干锅花菜', '晚餐', 'meal'
  UNION ALL SELECT '干锅花菜', '猪肉', 'ingredient'
  UNION ALL SELECT '干锅花菜', '青椒', 'ingredient'
  UNION ALL SELECT '干锅花菜', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 142 干锅肥肠：13 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '干锅肥肠' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '干锅肥肠', '家常菜', 'type'
  UNION ALL SELECT '干锅肥肠', '川味', 'taste'
  UNION ALL SELECT '干锅肥肠', '重口', 'taste'
  UNION ALL SELECT '干锅肥肠', '辣', 'taste'
  UNION ALL SELECT '干锅肥肠', '高蛋白', 'health'
  UNION ALL SELECT '干锅肥肠', '想解压', 'mood'
  UNION ALL SELECT '干锅肥肠', '午餐', 'meal'
  UNION ALL SELECT '干锅肥肠', '晚餐', 'meal'
  UNION ALL SELECT '干锅肥肠', '夜宵', 'meal'
  UNION ALL SELECT '干锅肥肠', '内脏', 'ingredient'
  UNION ALL SELECT '干锅肥肠', '青椒', 'ingredient'
  UNION ALL SELECT '干锅肥肠', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 143 干锅鸡：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '干锅鸡' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '干锅鸡', '家常菜', 'type'
  UNION ALL SELECT '干锅鸡', '川味', 'taste'
  UNION ALL SELECT '干锅鸡', '重口', 'taste'
  UNION ALL SELECT '干锅鸡', '辣', 'taste'
  UNION ALL SELECT '干锅鸡', '高蛋白', 'health'
  UNION ALL SELECT '干锅鸡', '想解压', 'mood'
  UNION ALL SELECT '干锅鸡', '午餐', 'meal'
  UNION ALL SELECT '干锅鸡', '晚餐', 'meal'
  UNION ALL SELECT '干锅鸡', '蒜', 'ingredient'
  UNION ALL SELECT '干锅鸡', '青椒', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 144 干锅土豆片：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '干锅土豆片' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '干锅土豆片', '家常菜', 'type'
  UNION ALL SELECT '干锅土豆片', '川味', 'taste'
  UNION ALL SELECT '干锅土豆片', '辣', 'taste'
  UNION ALL SELECT '干锅土豆片', '蔬菜', 'health'
  UNION ALL SELECT '干锅土豆片', '开心', 'mood'
  UNION ALL SELECT '干锅土豆片', '午餐', 'meal'
  UNION ALL SELECT '干锅土豆片', '晚餐', 'meal'
  UNION ALL SELECT '干锅土豆片', '猪肉', 'ingredient'
  UNION ALL SELECT '干锅土豆片', '青椒', 'ingredient'
  UNION ALL SELECT '干锅土豆片', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 145 干锅茶树菇：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '干锅茶树菇' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '干锅茶树菇', '家常菜', 'type'
  UNION ALL SELECT '干锅茶树菇', '川味', 'taste'
  UNION ALL SELECT '干锅茶树菇', '重口', 'taste'
  UNION ALL SELECT '干锅茶树菇', '辣', 'taste'
  UNION ALL SELECT '干锅茶树菇', '蔬菜', 'health'
  UNION ALL SELECT '干锅茶树菇', '开心', 'mood'
  UNION ALL SELECT '干锅茶树菇', '午餐', 'meal'
  UNION ALL SELECT '干锅茶树菇', '晚餐', 'meal'
  UNION ALL SELECT '干锅茶树菇', '猪肉', 'ingredient'
  UNION ALL SELECT '干锅茶树菇', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 146 干锅千页豆腐：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '干锅千页豆腐' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '干锅千页豆腐', '家常菜', 'type'
  UNION ALL SELECT '干锅千页豆腐', '川味', 'taste'
  UNION ALL SELECT '干锅千页豆腐', '重口', 'taste'
  UNION ALL SELECT '干锅千页豆腐', '辣', 'taste'
  UNION ALL SELECT '干锅千页豆腐', '高蛋白', 'health'
  UNION ALL SELECT '干锅千页豆腐', '开心', 'mood'
  UNION ALL SELECT '干锅千页豆腐', '午餐', 'meal'
  UNION ALL SELECT '干锅千页豆腐', '晚餐', 'meal'
  UNION ALL SELECT '干锅千页豆腐', '蒜', 'ingredient'
  UNION ALL SELECT '干锅千页豆腐', '青椒', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 147 回锅腊肉：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '回锅腊肉' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '回锅腊肉', '家常菜', 'type'
  UNION ALL SELECT '回锅腊肉', '川味', 'taste'
  UNION ALL SELECT '回锅腊肉', '重口', 'taste'
  UNION ALL SELECT '回锅腊肉', '高蛋白', 'health'
  UNION ALL SELECT '回锅腊肉', '想犒劳自己', 'mood'
  UNION ALL SELECT '回锅腊肉', '午餐', 'meal'
  UNION ALL SELECT '回锅腊肉', '晚餐', 'meal'
  UNION ALL SELECT '回锅腊肉', '猪肉', 'ingredient'
  UNION ALL SELECT '回锅腊肉', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 148 豆花鱼：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '豆花鱼' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '豆花鱼', '家常菜', 'type'
  UNION ALL SELECT '豆花鱼', '川味', 'taste'
  UNION ALL SELECT '豆花鱼', '重口', 'taste'
  UNION ALL SELECT '豆花鱼', '辣', 'taste'
  UNION ALL SELECT '豆花鱼', '高蛋白', 'health'
  UNION ALL SELECT '豆花鱼', '想解压', 'mood'
  UNION ALL SELECT '豆花鱼', '午餐', 'meal'
  UNION ALL SELECT '豆花鱼', '晚餐', 'meal'
  UNION ALL SELECT '豆花鱼', '海鲜', 'ingredient'
  UNION ALL SELECT '豆花鱼', '蒜', 'ingredient'
  UNION ALL SELECT '豆花鱼', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 149 豆花牛肉：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '豆花牛肉' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '豆花牛肉', '家常菜', 'type'
  UNION ALL SELECT '豆花牛肉', '川味', 'taste'
  UNION ALL SELECT '豆花牛肉', '重口', 'taste'
  UNION ALL SELECT '豆花牛肉', '辣', 'taste'
  UNION ALL SELECT '豆花牛肉', '高蛋白', 'health'
  UNION ALL SELECT '豆花牛肉', '想解压', 'mood'
  UNION ALL SELECT '豆花牛肉', '午餐', 'meal'
  UNION ALL SELECT '豆花牛肉', '晚餐', 'meal'
  UNION ALL SELECT '豆花牛肉', '牛羊肉', 'ingredient'
  UNION ALL SELECT '豆花牛肉', '蒜', 'ingredient'
  UNION ALL SELECT '豆花牛肉', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 150 自贡冷吃兔：13 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '自贡冷吃兔' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '自贡冷吃兔', '凉菜', 'type'
  UNION ALL SELECT '自贡冷吃兔', '川味', 'taste'
  UNION ALL SELECT '自贡冷吃兔', '重口', 'taste'
  UNION ALL SELECT '自贡冷吃兔', '辣', 'taste'
  UNION ALL SELECT '自贡冷吃兔', '高蛋白', 'health'
  UNION ALL SELECT '自贡冷吃兔', '想解压', 'mood'
  UNION ALL SELECT '自贡冷吃兔', '开心', 'mood'
  UNION ALL SELECT '自贡冷吃兔', '午餐', 'meal'
  UNION ALL SELECT '自贡冷吃兔', '晚餐', 'meal'
  UNION ALL SELECT '自贡冷吃兔', '夜宵', 'meal'
  UNION ALL SELECT '自贡冷吃兔', '蒜', 'ingredient'
  UNION ALL SELECT '自贡冷吃兔', '姜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 151 鲜锅兔：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '鲜锅兔' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '鲜锅兔', '家常菜', 'type'
  UNION ALL SELECT '鲜锅兔', '川味', 'taste'
  UNION ALL SELECT '鲜锅兔', '重口', 'taste'
  UNION ALL SELECT '鲜锅兔', '辣', 'taste'
  UNION ALL SELECT '鲜锅兔', '高蛋白', 'health'
  UNION ALL SELECT '鲜锅兔', '想解压', 'mood'
  UNION ALL SELECT '鲜锅兔', '午餐', 'meal'
  UNION ALL SELECT '鲜锅兔', '晚餐', 'meal'
  UNION ALL SELECT '鲜锅兔', '青椒', 'ingredient'
  UNION ALL SELECT '鲜锅兔', '姜', 'ingredient'
  UNION ALL SELECT '鲜锅兔', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 152 跳水蛙：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '跳水蛙' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '跳水蛙', '家常菜', 'type'
  UNION ALL SELECT '跳水蛙', '川味', 'taste'
  UNION ALL SELECT '跳水蛙', '重口', 'taste'
  UNION ALL SELECT '跳水蛙', '辣', 'taste'
  UNION ALL SELECT '跳水蛙', '高蛋白', 'health'
  UNION ALL SELECT '跳水蛙', '想解压', 'mood'
  UNION ALL SELECT '跳水蛙', '午餐', 'meal'
  UNION ALL SELECT '跳水蛙', '晚餐', 'meal'
  UNION ALL SELECT '跳水蛙', '青椒', 'ingredient'
  UNION ALL SELECT '跳水蛙', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 153 冷锅鱼：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '冷锅鱼' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '冷锅鱼', '火锅', 'type'
  UNION ALL SELECT '冷锅鱼', '川味', 'taste'
  UNION ALL SELECT '冷锅鱼', '重口', 'taste'
  UNION ALL SELECT '冷锅鱼', '辣', 'taste'
  UNION ALL SELECT '冷锅鱼', '高蛋白', 'health'
  UNION ALL SELECT '冷锅鱼', '想解压', 'mood'
  UNION ALL SELECT '冷锅鱼', '午餐', 'meal'
  UNION ALL SELECT '冷锅鱼', '晚餐', 'meal'
  UNION ALL SELECT '冷锅鱼', '海鲜', 'ingredient'
  UNION ALL SELECT '冷锅鱼', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 154 双椒鸡：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '双椒鸡' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '双椒鸡', '家常菜', 'type'
  UNION ALL SELECT '双椒鸡', '川味', 'taste'
  UNION ALL SELECT '双椒鸡', '辣', 'taste'
  UNION ALL SELECT '双椒鸡', '高蛋白', 'health'
  UNION ALL SELECT '双椒鸡', '开心', 'mood'
  UNION ALL SELECT '双椒鸡', '午餐', 'meal'
  UNION ALL SELECT '双椒鸡', '晚餐', 'meal'
  UNION ALL SELECT '双椒鸡', '青椒', 'ingredient'
  UNION ALL SELECT '双椒鸡', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 155 青椒鸡：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '青椒鸡' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '青椒鸡', '家常菜', 'type'
  UNION ALL SELECT '青椒鸡', '川味', 'taste'
  UNION ALL SELECT '青椒鸡', '辣', 'taste'
  UNION ALL SELECT '青椒鸡', '高蛋白', 'health'
  UNION ALL SELECT '青椒鸡', '开心', 'mood'
  UNION ALL SELECT '青椒鸡', '午餐', 'meal'
  UNION ALL SELECT '青椒鸡', '晚餐', 'meal'
  UNION ALL SELECT '青椒鸡', '青椒', 'ingredient'
  UNION ALL SELECT '青椒鸡', '姜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 156 盐煎肉：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '盐煎肉' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '盐煎肉', '家常菜', 'type'
  UNION ALL SELECT '盐煎肉', '川味', 'taste'
  UNION ALL SELECT '盐煎肉', '重口', 'taste'
  UNION ALL SELECT '盐煎肉', '高蛋白', 'health'
  UNION ALL SELECT '盐煎肉', '开心', 'mood'
  UNION ALL SELECT '盐煎肉', '午餐', 'meal'
  UNION ALL SELECT '盐煎肉', '晚餐', 'meal'
  UNION ALL SELECT '盐煎肉', '猪肉', 'ingredient'
  UNION ALL SELECT '盐煎肉', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 157 蒜苔肉丝：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '蒜苔肉丝' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '蒜苔肉丝', '家常菜', 'type'
  UNION ALL SELECT '蒜苔肉丝', '川味', 'taste'
  UNION ALL SELECT '蒜苔肉丝', '重口', 'taste'
  UNION ALL SELECT '蒜苔肉丝', '开心', 'mood'
  UNION ALL SELECT '蒜苔肉丝', '午餐', 'meal'
  UNION ALL SELECT '蒜苔肉丝', '晚餐', 'meal'
  UNION ALL SELECT '蒜苔肉丝', '猪肉', 'ingredient'
  UNION ALL SELECT '蒜苔肉丝', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 158 青椒肉丝：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '青椒肉丝' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '青椒肉丝', '家常菜', 'type'
  UNION ALL SELECT '青椒肉丝', '川味', 'taste'
  UNION ALL SELECT '青椒肉丝', '开心', 'mood'
  UNION ALL SELECT '青椒肉丝', '午餐', 'meal'
  UNION ALL SELECT '青椒肉丝', '晚餐', 'meal'
  UNION ALL SELECT '青椒肉丝', '猪肉', 'ingredient'
  UNION ALL SELECT '青椒肉丝', '青椒', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 159 木耳肉片：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '木耳肉片' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '木耳肉片', '家常菜', 'type'
  UNION ALL SELECT '木耳肉片', '川味', 'taste'
  UNION ALL SELECT '木耳肉片', '开心', 'mood'
  UNION ALL SELECT '木耳肉片', '午餐', 'meal'
  UNION ALL SELECT '木耳肉片', '晚餐', 'meal'
  UNION ALL SELECT '木耳肉片', '猪肉', 'ingredient'
  UNION ALL SELECT '木耳肉片', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 160 泡椒牛蛙：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '泡椒牛蛙' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '泡椒牛蛙', '家常菜', 'type'
  UNION ALL SELECT '泡椒牛蛙', '川味', 'taste'
  UNION ALL SELECT '泡椒牛蛙', '重口', 'taste'
  UNION ALL SELECT '泡椒牛蛙', '辣', 'taste'
  UNION ALL SELECT '泡椒牛蛙', '高蛋白', 'health'
  UNION ALL SELECT '泡椒牛蛙', '想解压', 'mood'
  UNION ALL SELECT '泡椒牛蛙', '午餐', 'meal'
  UNION ALL SELECT '泡椒牛蛙', '晚餐', 'meal'
  UNION ALL SELECT '泡椒牛蛙', '青椒', 'ingredient'
  UNION ALL SELECT '泡椒牛蛙', '蒜', 'ingredient'
  UNION ALL SELECT '泡椒牛蛙', '姜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 161 泡椒猪肝：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '泡椒猪肝' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '泡椒猪肝', '家常菜', 'type'
  UNION ALL SELECT '泡椒猪肝', '川味', 'taste'
  UNION ALL SELECT '泡椒猪肝', '重口', 'taste'
  UNION ALL SELECT '泡椒猪肝', '辣', 'taste'
  UNION ALL SELECT '泡椒猪肝', '高蛋白', 'health'
  UNION ALL SELECT '泡椒猪肝', '没胃口', 'mood'
  UNION ALL SELECT '泡椒猪肝', '午餐', 'meal'
  UNION ALL SELECT '泡椒猪肝', '晚餐', 'meal'
  UNION ALL SELECT '泡椒猪肝', '内脏', 'ingredient'
  UNION ALL SELECT '泡椒猪肝', '青椒', 'ingredient'
  UNION ALL SELECT '泡椒猪肝', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 162 火爆腰花：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '火爆腰花' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '火爆腰花', '家常菜', 'type'
  UNION ALL SELECT '火爆腰花', '川味', 'taste'
  UNION ALL SELECT '火爆腰花', '重口', 'taste'
  UNION ALL SELECT '火爆腰花', '辣', 'taste'
  UNION ALL SELECT '火爆腰花', '高蛋白', 'health'
  UNION ALL SELECT '火爆腰花', '想解压', 'mood'
  UNION ALL SELECT '火爆腰花', '午餐', 'meal'
  UNION ALL SELECT '火爆腰花', '晚餐', 'meal'
  UNION ALL SELECT '火爆腰花', '内脏', 'ingredient'
  UNION ALL SELECT '火爆腰花', '青椒', 'ingredient'
  UNION ALL SELECT '火爆腰花', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 163 火爆黄喉：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '火爆黄喉' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '火爆黄喉', '家常菜', 'type'
  UNION ALL SELECT '火爆黄喉', '川味', 'taste'
  UNION ALL SELECT '火爆黄喉', '重口', 'taste'
  UNION ALL SELECT '火爆黄喉', '辣', 'taste'
  UNION ALL SELECT '火爆黄喉', '高蛋白', 'health'
  UNION ALL SELECT '火爆黄喉', '开心', 'mood'
  UNION ALL SELECT '火爆黄喉', '午餐', 'meal'
  UNION ALL SELECT '火爆黄喉', '晚餐', 'meal'
  UNION ALL SELECT '火爆黄喉', '内脏', 'ingredient'
  UNION ALL SELECT '火爆黄喉', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 164 水煮牛蛙：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '水煮牛蛙' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '水煮牛蛙', '家常菜', 'type'
  UNION ALL SELECT '水煮牛蛙', '川味', 'taste'
  UNION ALL SELECT '水煮牛蛙', '重口', 'taste'
  UNION ALL SELECT '水煮牛蛙', '辣', 'taste'
  UNION ALL SELECT '水煮牛蛙', '高蛋白', 'health'
  UNION ALL SELECT '水煮牛蛙', '想解压', 'mood'
  UNION ALL SELECT '水煮牛蛙', '午餐', 'meal'
  UNION ALL SELECT '水煮牛蛙', '晚餐', 'meal'
  UNION ALL SELECT '水煮牛蛙', '蒜', 'ingredient'
  UNION ALL SELECT '水煮牛蛙', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 165 万州烤鱼：14 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '万州烤鱼' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '万州烤鱼', '家常菜', 'type'
  UNION ALL SELECT '万州烤鱼', '川味', 'taste'
  UNION ALL SELECT '万州烤鱼', '重口', 'taste'
  UNION ALL SELECT '万州烤鱼', '辣', 'taste'
  UNION ALL SELECT '万州烤鱼', '高蛋白', 'health'
  UNION ALL SELECT '万州烤鱼', '想解压', 'mood'
  UNION ALL SELECT '万州烤鱼', '开心', 'mood'
  UNION ALL SELECT '万州烤鱼', '午餐', 'meal'
  UNION ALL SELECT '万州烤鱼', '晚餐', 'meal'
  UNION ALL SELECT '万州烤鱼', '夜宵', 'meal'
  UNION ALL SELECT '万州烤鱼', '海鲜', 'ingredient'
  UNION ALL SELECT '万州烤鱼', '花生', 'ingredient'
  UNION ALL SELECT '万州烤鱼', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 166 豆豉烤鱼：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '豆豉烤鱼' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '豆豉烤鱼', '家常菜', 'type'
  UNION ALL SELECT '豆豉烤鱼', '川味', 'taste'
  UNION ALL SELECT '豆豉烤鱼', '重口', 'taste'
  UNION ALL SELECT '豆豉烤鱼', '高蛋白', 'health'
  UNION ALL SELECT '豆豉烤鱼', '开心', 'mood'
  UNION ALL SELECT '豆豉烤鱼', '午餐', 'meal'
  UNION ALL SELECT '豆豉烤鱼', '晚餐', 'meal'
  UNION ALL SELECT '豆豉烤鱼', '海鲜', 'ingredient'
  UNION ALL SELECT '豆豉烤鱼', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 167 香辣烤鱼：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '香辣烤鱼' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '香辣烤鱼', '家常菜', 'type'
  UNION ALL SELECT '香辣烤鱼', '川味', 'taste'
  UNION ALL SELECT '香辣烤鱼', '重口', 'taste'
  UNION ALL SELECT '香辣烤鱼', '辣', 'taste'
  UNION ALL SELECT '香辣烤鱼', '高蛋白', 'health'
  UNION ALL SELECT '香辣烤鱼', '想解压', 'mood'
  UNION ALL SELECT '香辣烤鱼', '午餐', 'meal'
  UNION ALL SELECT '香辣烤鱼', '晚餐', 'meal'
  UNION ALL SELECT '香辣烤鱼', '海鲜', 'ingredient'
  UNION ALL SELECT '香辣烤鱼', '蒜', 'ingredient'
  UNION ALL SELECT '香辣烤鱼', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 168 芋儿鸡：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '芋儿鸡' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '芋儿鸡', '家常菜', 'type'
  UNION ALL SELECT '芋儿鸡', '川味', 'taste'
  UNION ALL SELECT '芋儿鸡', '重口', 'taste'
  UNION ALL SELECT '芋儿鸡', '辣', 'taste'
  UNION ALL SELECT '芋儿鸡', '高蛋白', 'health'
  UNION ALL SELECT '芋儿鸡', '开心', 'mood'
  UNION ALL SELECT '芋儿鸡', '午餐', 'meal'
  UNION ALL SELECT '芋儿鸡', '晚餐', 'meal'
  UNION ALL SELECT '芋儿鸡', '蒜', 'ingredient'
  UNION ALL SELECT '芋儿鸡', '青椒', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 169 重庆鸡公煲：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '重庆鸡公煲' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '重庆鸡公煲', '家常菜', 'type'
  UNION ALL SELECT '重庆鸡公煲', '川味', 'taste'
  UNION ALL SELECT '重庆鸡公煲', '重口', 'taste'
  UNION ALL SELECT '重庆鸡公煲', '高蛋白', 'health'
  UNION ALL SELECT '重庆鸡公煲', '想解压', 'mood'
  UNION ALL SELECT '重庆鸡公煲', '开心', 'mood'
  UNION ALL SELECT '重庆鸡公煲', '午餐', 'meal'
  UNION ALL SELECT '重庆鸡公煲', '晚餐', 'meal'
  UNION ALL SELECT '重庆鸡公煲', '青椒', 'ingredient'
  UNION ALL SELECT '重庆鸡公煲', '蒜', 'ingredient'
  UNION ALL SELECT '重庆鸡公煲', '洋葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 170 烧鸡公：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '烧鸡公' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '烧鸡公', '家常菜', 'type'
  UNION ALL SELECT '烧鸡公', '川味', 'taste'
  UNION ALL SELECT '烧鸡公', '重口', 'taste'
  UNION ALL SELECT '烧鸡公', '辣', 'taste'
  UNION ALL SELECT '烧鸡公', '高蛋白', 'health'
  UNION ALL SELECT '烧鸡公', '想解压', 'mood'
  UNION ALL SELECT '烧鸡公', '午餐', 'meal'
  UNION ALL SELECT '烧鸡公', '晚餐', 'meal'
  UNION ALL SELECT '烧鸡公', '蒜', 'ingredient'
  UNION ALL SELECT '烧鸡公', '青椒', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 171 啤酒鸭：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '啤酒鸭' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '啤酒鸭', '家常菜', 'type'
  UNION ALL SELECT '啤酒鸭', '川味', 'taste'
  UNION ALL SELECT '啤酒鸭', '重口', 'taste'
  UNION ALL SELECT '啤酒鸭', '想犒劳自己', 'mood'
  UNION ALL SELECT '啤酒鸭', '午餐', 'meal'
  UNION ALL SELECT '啤酒鸭', '晚餐', 'meal'
  UNION ALL SELECT '啤酒鸭', '姜', 'ingredient'
  UNION ALL SELECT '啤酒鸭', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 172 辣子肥肠：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '辣子肥肠' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '辣子肥肠', '家常菜', 'type'
  UNION ALL SELECT '辣子肥肠', '川味', 'taste'
  UNION ALL SELECT '辣子肥肠', '重口', 'taste'
  UNION ALL SELECT '辣子肥肠', '辣', 'taste'
  UNION ALL SELECT '辣子肥肠', '高蛋白', 'health'
  UNION ALL SELECT '辣子肥肠', '想解压', 'mood'
  UNION ALL SELECT '辣子肥肠', '午餐', 'meal'
  UNION ALL SELECT '辣子肥肠', '晚餐', 'meal'
  UNION ALL SELECT '辣子肥肠', '夜宵', 'meal'
  UNION ALL SELECT '辣子肥肠', '内脏', 'ingredient'
  UNION ALL SELECT '辣子肥肠', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 173 川味香辣蟹：13 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '川味香辣蟹' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '川味香辣蟹', '家常菜', 'type'
  UNION ALL SELECT '川味香辣蟹', '川味', 'taste'
  UNION ALL SELECT '川味香辣蟹', '重口', 'taste'
  UNION ALL SELECT '川味香辣蟹', '辣', 'taste'
  UNION ALL SELECT '川味香辣蟹', '高蛋白', 'health'
  UNION ALL SELECT '川味香辣蟹', '想解压', 'mood'
  UNION ALL SELECT '川味香辣蟹', '开心', 'mood'
  UNION ALL SELECT '川味香辣蟹', '晚餐', 'meal'
  UNION ALL SELECT '川味香辣蟹', '夜宵', 'meal'
  UNION ALL SELECT '川味香辣蟹', '海鲜', 'ingredient'
  UNION ALL SELECT '川味香辣蟹', '蒜', 'ingredient'
  UNION ALL SELECT '川味香辣蟹', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 174 泡椒鸡杂：13 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '泡椒鸡杂' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '泡椒鸡杂', '家常菜', 'type'
  UNION ALL SELECT '泡椒鸡杂', '川味', 'taste'
  UNION ALL SELECT '泡椒鸡杂', '重口', 'taste'
  UNION ALL SELECT '泡椒鸡杂', '辣', 'taste'
  UNION ALL SELECT '泡椒鸡杂', '高蛋白', 'health'
  UNION ALL SELECT '泡椒鸡杂', '开心', 'mood'
  UNION ALL SELECT '泡椒鸡杂', '没胃口', 'mood'
  UNION ALL SELECT '泡椒鸡杂', '午餐', 'meal'
  UNION ALL SELECT '泡椒鸡杂', '晚餐', 'meal'
  UNION ALL SELECT '泡椒鸡杂', '内脏', 'ingredient'
  UNION ALL SELECT '泡椒鸡杂', '青椒', 'ingredient'
  UNION ALL SELECT '泡椒鸡杂', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 175 蒜香排骨：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '蒜香排骨' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '蒜香排骨', '家常菜', 'type'
  UNION ALL SELECT '蒜香排骨', '川味', 'taste'
  UNION ALL SELECT '蒜香排骨', '重口', 'taste'
  UNION ALL SELECT '蒜香排骨', '鲜', 'taste'
  UNION ALL SELECT '蒜香排骨', '高蛋白', 'health'
  UNION ALL SELECT '蒜香排骨', '开心', 'mood'
  UNION ALL SELECT '蒜香排骨', '想犒劳自己', 'mood'
  UNION ALL SELECT '蒜香排骨', '午餐', 'meal'
  UNION ALL SELECT '蒜香排骨', '晚餐', 'meal'
  UNION ALL SELECT '蒜香排骨', '猪肉', 'ingredient'
  UNION ALL SELECT '蒜香排骨', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 176 蒜泥茄子：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '蒜泥茄子' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '蒜泥茄子', '凉菜', 'type'
  UNION ALL SELECT '蒜泥茄子', '川味', 'taste'
  UNION ALL SELECT '蒜泥茄子', '重口', 'taste'
  UNION ALL SELECT '蒜泥茄子', '辣', 'taste'
  UNION ALL SELECT '蒜泥茄子', '蔬菜', 'health'
  UNION ALL SELECT '蒜泥茄子', '没胃口', 'mood'
  UNION ALL SELECT '蒜泥茄子', '午餐', 'meal'
  UNION ALL SELECT '蒜泥茄子', '晚餐', 'meal'
  UNION ALL SELECT '蒜泥茄子', '蒜', 'ingredient'
  UNION ALL SELECT '蒜泥茄子', '香菜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 177 红油耳丝：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '红油耳丝' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '红油耳丝', '凉菜', 'type'
  UNION ALL SELECT '红油耳丝', '川味', 'taste'
  UNION ALL SELECT '红油耳丝', '重口', 'taste'
  UNION ALL SELECT '红油耳丝', '辣', 'taste'
  UNION ALL SELECT '红油耳丝', '高蛋白', 'health'
  UNION ALL SELECT '红油耳丝', '开心', 'mood'
  UNION ALL SELECT '红油耳丝', '午餐', 'meal'
  UNION ALL SELECT '红油耳丝', '晚餐', 'meal'
  UNION ALL SELECT '红油耳丝', '内脏', 'ingredient'
  UNION ALL SELECT '红油耳丝', '花生', 'ingredient'
  UNION ALL SELECT '红油耳丝', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 178 麻辣牛肉干：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '麻辣牛肉干' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '麻辣牛肉干', '小食', 'type'
  UNION ALL SELECT '麻辣牛肉干', '川味', 'taste'
  UNION ALL SELECT '麻辣牛肉干', '重口', 'taste'
  UNION ALL SELECT '麻辣牛肉干', '辣', 'taste'
  UNION ALL SELECT '麻辣牛肉干', '高蛋白', 'health'
  UNION ALL SELECT '麻辣牛肉干', '开心', 'mood'
  UNION ALL SELECT '麻辣牛肉干', '想解压', 'mood'
  UNION ALL SELECT '麻辣牛肉干', '下午茶', 'meal'
  UNION ALL SELECT '麻辣牛肉干', '夜宵', 'meal'
  UNION ALL SELECT '麻辣牛肉干', '牛羊肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 179 麻辣豆干：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '麻辣豆干' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '麻辣豆干', '小食', 'type'
  UNION ALL SELECT '麻辣豆干', '川味', 'taste'
  UNION ALL SELECT '麻辣豆干', '重口', 'taste'
  UNION ALL SELECT '麻辣豆干', '辣', 'taste'
  UNION ALL SELECT '麻辣豆干', '低脂', 'health'
  UNION ALL SELECT '麻辣豆干', '开心', 'mood'
  UNION ALL SELECT '麻辣豆干', '下午茶', 'meal'
  UNION ALL SELECT '麻辣豆干', '夜宵', 'meal'
  UNION ALL SELECT '麻辣豆干', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 180 四川泡菜：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '四川泡菜' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '四川泡菜', '凉菜', 'type'
  UNION ALL SELECT '四川泡菜', '川味', 'taste'
  UNION ALL SELECT '四川泡菜', '辣', 'taste'
  UNION ALL SELECT '四川泡菜', '蔬菜', 'health'
  UNION ALL SELECT '四川泡菜', '没胃口', 'mood'
  UNION ALL SELECT '四川泡菜', '早餐', 'meal'
  UNION ALL SELECT '四川泡菜', '午餐', 'meal'
  UNION ALL SELECT '四川泡菜', '晚餐', 'meal'
  UNION ALL SELECT '四川泡菜', '萝卜', 'ingredient'
  UNION ALL SELECT '四川泡菜', '青椒', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 181 酸辣蕨根粉：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '酸辣蕨根粉' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '酸辣蕨根粉', '凉菜', 'type'
  UNION ALL SELECT '酸辣蕨根粉', '川味', 'taste'
  UNION ALL SELECT '酸辣蕨根粉', '重口', 'taste'
  UNION ALL SELECT '酸辣蕨根粉', '辣', 'taste'
  UNION ALL SELECT '酸辣蕨根粉', '低脂', 'health'
  UNION ALL SELECT '酸辣蕨根粉', '没胃口', 'mood'
  UNION ALL SELECT '酸辣蕨根粉', '开心', 'mood'
  UNION ALL SELECT '酸辣蕨根粉', '午餐', 'meal'
  UNION ALL SELECT '酸辣蕨根粉', '晚餐', 'meal'
  UNION ALL SELECT '酸辣蕨根粉', '香菜', 'ingredient'
  UNION ALL SELECT '酸辣蕨根粉', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 182 川北凉粉：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '川北凉粉' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '川北凉粉', '凉菜', 'type'
  UNION ALL SELECT '川北凉粉', '川味', 'taste'
  UNION ALL SELECT '川北凉粉', '重口', 'taste'
  UNION ALL SELECT '川北凉粉', '辣', 'taste'
  UNION ALL SELECT '川北凉粉', '没胃口', 'mood'
  UNION ALL SELECT '川北凉粉', '午餐', 'meal'
  UNION ALL SELECT '川北凉粉', '下午茶', 'meal'
  UNION ALL SELECT '川北凉粉', '花生', 'ingredient'
  UNION ALL SELECT '川北凉粉', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 183 伤心凉粉：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '伤心凉粉' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '伤心凉粉', '凉菜', 'type'
  UNION ALL SELECT '伤心凉粉', '川味', 'taste'
  UNION ALL SELECT '伤心凉粉', '重口', 'taste'
  UNION ALL SELECT '伤心凉粉', '辣', 'taste'
  UNION ALL SELECT '伤心凉粉', '想解压', 'mood'
  UNION ALL SELECT '伤心凉粉', '午餐', 'meal'
  UNION ALL SELECT '伤心凉粉', '晚餐', 'meal'
  UNION ALL SELECT '伤心凉粉', '夜宵', 'meal'
  UNION ALL SELECT '伤心凉粉', '蒜', 'ingredient'
  UNION ALL SELECT '伤心凉粉', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 184 红油凉面：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '红油凉面' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '红油凉面', '面', 'type'
  UNION ALL SELECT '红油凉面', '川味', 'taste'
  UNION ALL SELECT '红油凉面', '重口', 'taste'
  UNION ALL SELECT '红油凉面', '辣', 'taste'
  UNION ALL SELECT '红油凉面', '开心', 'mood'
  UNION ALL SELECT '红油凉面', '没胃口', 'mood'
  UNION ALL SELECT '红油凉面', '午餐', 'meal'
  UNION ALL SELECT '红油凉面', '下午茶', 'meal'
  UNION ALL SELECT '红油凉面', '花生', 'ingredient'
  UNION ALL SELECT '红油凉面', '蒜', 'ingredient'
  UNION ALL SELECT '红油凉面', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 185 鸡丝凉面：13 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '鸡丝凉面' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '鸡丝凉面', '面', 'type'
  UNION ALL SELECT '鸡丝凉面', '川味', 'taste'
  UNION ALL SELECT '鸡丝凉面', '重口', 'taste'
  UNION ALL SELECT '鸡丝凉面', '辣', 'taste'
  UNION ALL SELECT '鸡丝凉面', '高蛋白', 'health'
  UNION ALL SELECT '鸡丝凉面', '开心', 'mood'
  UNION ALL SELECT '鸡丝凉面', '没胃口', 'mood'
  UNION ALL SELECT '鸡丝凉面', '午餐', 'meal'
  UNION ALL SELECT '鸡丝凉面', '下午茶', 'meal'
  UNION ALL SELECT '鸡丝凉面', '花生', 'ingredient'
  UNION ALL SELECT '鸡丝凉面', '葱', 'ingredient'
  UNION ALL SELECT '鸡丝凉面', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 186 宜宾燃面：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '宜宾燃面' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '宜宾燃面', '面', 'type'
  UNION ALL SELECT '宜宾燃面', '川味', 'taste'
  UNION ALL SELECT '宜宾燃面', '重口', 'taste'
  UNION ALL SELECT '宜宾燃面', '辣', 'taste'
  UNION ALL SELECT '宜宾燃面', '开心', 'mood'
  UNION ALL SELECT '宜宾燃面', '想解压', 'mood'
  UNION ALL SELECT '宜宾燃面', '早餐', 'meal'
  UNION ALL SELECT '宜宾燃面', '午餐', 'meal'
  UNION ALL SELECT '宜宾燃面', '花生', 'ingredient'
  UNION ALL SELECT '宜宾燃面', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 187 甜水面：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '甜水面' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '甜水面', '面', 'type'
  UNION ALL SELECT '甜水面', '川味', 'taste'
  UNION ALL SELECT '甜水面', '重口', 'taste'
  UNION ALL SELECT '甜水面', '甜', 'taste'
  UNION ALL SELECT '甜水面', '辣', 'taste'
  UNION ALL SELECT '甜水面', '开心', 'mood'
  UNION ALL SELECT '甜水面', '午餐', 'meal'
  UNION ALL SELECT '甜水面', '下午茶', 'meal'
  UNION ALL SELECT '甜水面', '花生', 'ingredient'
  UNION ALL SELECT '甜水面', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 188 钟水饺：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '钟水饺' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '钟水饺', '小食', 'type'
  UNION ALL SELECT '钟水饺', '川味', 'taste'
  UNION ALL SELECT '钟水饺', '重口', 'taste'
  UNION ALL SELECT '钟水饺', '甜', 'taste'
  UNION ALL SELECT '钟水饺', '开心', 'mood'
  UNION ALL SELECT '钟水饺', '早餐', 'meal'
  UNION ALL SELECT '钟水饺', '午餐', 'meal'
  UNION ALL SELECT '钟水饺', '猪肉', 'ingredient'
  UNION ALL SELECT '钟水饺', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 189 肥肠粉：13 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '肥肠粉' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '肥肠粉', '粉', 'type'
  UNION ALL SELECT '肥肠粉', '川味', 'taste'
  UNION ALL SELECT '肥肠粉', '重口', 'taste'
  UNION ALL SELECT '肥肠粉', '辣', 'taste'
  UNION ALL SELECT '肥肠粉', '开心', 'mood'
  UNION ALL SELECT '肥肠粉', '想解压', 'mood'
  UNION ALL SELECT '肥肠粉', '早餐', 'meal'
  UNION ALL SELECT '肥肠粉', '午餐', 'meal'
  UNION ALL SELECT '肥肠粉', '夜宵', 'meal'
  UNION ALL SELECT '肥肠粉', '内脏', 'ingredient'
  UNION ALL SELECT '肥肠粉', '葱', 'ingredient'
  UNION ALL SELECT '肥肠粉', '花生', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 190 绵阳米粉：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '绵阳米粉' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '绵阳米粉', '粉', 'type'
  UNION ALL SELECT '绵阳米粉', '川味', 'taste'
  UNION ALL SELECT '绵阳米粉', '重口', 'taste'
  UNION ALL SELECT '绵阳米粉', '辣', 'taste'
  UNION ALL SELECT '绵阳米粉', '开心', 'mood'
  UNION ALL SELECT '绵阳米粉', '早餐', 'meal'
  UNION ALL SELECT '绵阳米粉', '午餐', 'meal'
  UNION ALL SELECT '绵阳米粉', '牛羊肉', 'ingredient'
  UNION ALL SELECT '绵阳米粉', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 191 南充米粉：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '南充米粉' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '南充米粉', '粉', 'type'
  UNION ALL SELECT '南充米粉', '川味', 'taste'
  UNION ALL SELECT '南充米粉', '重口', 'taste'
  UNION ALL SELECT '南充米粉', '开心', 'mood'
  UNION ALL SELECT '南充米粉', '早餐', 'meal'
  UNION ALL SELECT '南充米粉', '午餐', 'meal'
  UNION ALL SELECT '南充米粉', '猪肉', 'ingredient'
  UNION ALL SELECT '南充米粉', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 192 三大炮：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '三大炮' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '三大炮', '甜品', 'type'
  UNION ALL SELECT '三大炮', '甜', 'taste'
  UNION ALL SELECT '三大炮', '开心', 'mood'
  UNION ALL SELECT '三大炮', '下午茶', 'meal'
  UNION ALL SELECT '三大炮', '花生', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 193 糖油果子：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '糖油果子' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '糖油果子', '甜品', 'type'
  UNION ALL SELECT '糖油果子', '甜', 'taste'
  UNION ALL SELECT '糖油果子', '油炸', 'health'
  UNION ALL SELECT '糖油果子', '开心', 'mood'
  UNION ALL SELECT '糖油果子', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 194 蛋烘糕：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '蛋烘糕' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '蛋烘糕', '甜品', 'type'
  UNION ALL SELECT '蛋烘糕', '甜', 'taste'
  UNION ALL SELECT '蛋烘糕', '开心', 'mood'
  UNION ALL SELECT '蛋烘糕', '早餐', 'meal'
  UNION ALL SELECT '蛋烘糕', '下午茶', 'meal'
  UNION ALL SELECT '蛋烘糕', '鸡蛋', 'ingredient'
  UNION ALL SELECT '蛋烘糕', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 195 叶儿粑：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '叶儿粑' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '叶儿粑', '小食', 'type'
  UNION ALL SELECT '叶儿粑', '鲜', 'taste'
  UNION ALL SELECT '叶儿粑', '甜', 'taste'
  UNION ALL SELECT '叶儿粑', '开心', 'mood'
  UNION ALL SELECT '叶儿粑', '早餐', 'meal'
  UNION ALL SELECT '叶儿粑', '下午茶', 'meal'
  UNION ALL SELECT '叶儿粑', '猪肉', 'ingredient'
  UNION ALL SELECT '叶儿粑', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 196 凉糕：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '凉糕' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '凉糕', '甜品', 'type'
  UNION ALL SELECT '凉糕', '甜', 'taste'
  UNION ALL SELECT '凉糕', '开心', 'mood'
  UNION ALL SELECT '凉糕', '平静', 'mood'
  UNION ALL SELECT '凉糕', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 197 凉虾：5 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '凉虾' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '凉虾', '甜品', 'type'
  UNION ALL SELECT '凉虾', '甜', 'taste'
  UNION ALL SELECT '凉虾', '开心', 'mood'
  UNION ALL SELECT '凉虾', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 198 红糖糍粑：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '红糖糍粑' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '红糖糍粑', '甜品', 'type'
  UNION ALL SELECT '红糖糍粑', '甜', 'taste'
  UNION ALL SELECT '红糖糍粑', '油炸', 'health'
  UNION ALL SELECT '红糖糍粑', '开心', 'mood'
  UNION ALL SELECT '红糖糍粑', '低落', 'mood'
  UNION ALL SELECT '红糖糍粑', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 199 乐山甜皮鸭：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '乐山甜皮鸭' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '乐山甜皮鸭', '凉菜', 'type'
  UNION ALL SELECT '乐山甜皮鸭', '甜', 'taste'
  UNION ALL SELECT '乐山甜皮鸭', '鲜', 'taste'
  UNION ALL SELECT '乐山甜皮鸭', '高蛋白', 'health'
  UNION ALL SELECT '乐山甜皮鸭', '开心', 'mood'
  UNION ALL SELECT '乐山甜皮鸭', '想犒劳自己', 'mood'
  UNION ALL SELECT '乐山甜皮鸭', '午餐', 'meal'
  UNION ALL SELECT '乐山甜皮鸭', '晚餐', 'meal'
  UNION ALL SELECT '乐山甜皮鸭', '姜', 'ingredient'
  UNION ALL SELECT '乐山甜皮鸭', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 200 樟茶鸭：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '樟茶鸭' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '樟茶鸭', '家常菜', 'type'
  UNION ALL SELECT '樟茶鸭', '鲜', 'taste'
  UNION ALL SELECT '樟茶鸭', '重口', 'taste'
  UNION ALL SELECT '樟茶鸭', '高蛋白', 'health'
  UNION ALL SELECT '樟茶鸭', '想犒劳自己', 'mood'
  UNION ALL SELECT '樟茶鸭', '午餐', 'meal'
  UNION ALL SELECT '樟茶鸭', '晚餐', 'meal'
  UNION ALL SELECT '樟茶鸭', '姜', 'ingredient'
  UNION ALL SELECT '樟茶鸭', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 201 麻辣兔头：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '麻辣兔头' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '麻辣兔头', '小食', 'type'
  UNION ALL SELECT '麻辣兔头', '川味', 'taste'
  UNION ALL SELECT '麻辣兔头', '重口', 'taste'
  UNION ALL SELECT '麻辣兔头', '辣', 'taste'
  UNION ALL SELECT '麻辣兔头', '高蛋白', 'health'
  UNION ALL SELECT '麻辣兔头', '想解压', 'mood'
  UNION ALL SELECT '麻辣兔头', '晚餐', 'meal'
  UNION ALL SELECT '麻辣兔头', '夜宵', 'meal'
  UNION ALL SELECT '麻辣兔头', '花生', 'ingredient'
  UNION ALL SELECT '麻辣兔头', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 202 麻辣鸭头：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '麻辣鸭头' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '麻辣鸭头', '小食', 'type'
  UNION ALL SELECT '麻辣鸭头', '川味', 'taste'
  UNION ALL SELECT '麻辣鸭头', '重口', 'taste'
  UNION ALL SELECT '麻辣鸭头', '辣', 'taste'
  UNION ALL SELECT '麻辣鸭头', '想解压', 'mood'
  UNION ALL SELECT '麻辣鸭头', '晚餐', 'meal'
  UNION ALL SELECT '麻辣鸭头', '夜宵', 'meal'
  UNION ALL SELECT '麻辣鸭头', '姜', 'ingredient'
  UNION ALL SELECT '麻辣鸭头', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 203 麻辣鸭脖：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '麻辣鸭脖' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '麻辣鸭脖', '小食', 'type'
  UNION ALL SELECT '麻辣鸭脖', '川味', 'taste'
  UNION ALL SELECT '麻辣鸭脖', '重口', 'taste'
  UNION ALL SELECT '麻辣鸭脖', '辣', 'taste'
  UNION ALL SELECT '麻辣鸭脖', '开心', 'mood'
  UNION ALL SELECT '麻辣鸭脖', '想解压', 'mood'
  UNION ALL SELECT '麻辣鸭脖', '下午茶', 'meal'
  UNION ALL SELECT '麻辣鸭脖', '夜宵', 'meal'
  UNION ALL SELECT '麻辣鸭脖', '姜', 'ingredient'
  UNION ALL SELECT '麻辣鸭脖', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 204 川味腊肠：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '川味腊肠' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '川味腊肠', '小食', 'type'
  UNION ALL SELECT '川味腊肠', '川味', 'taste'
  UNION ALL SELECT '川味腊肠', '重口', 'taste'
  UNION ALL SELECT '川味腊肠', '想犒劳自己', 'mood'
  UNION ALL SELECT '川味腊肠', '午餐', 'meal'
  UNION ALL SELECT '川味腊肠', '晚餐', 'meal'
  UNION ALL SELECT '川味腊肠', '下午茶', 'meal'
  UNION ALL SELECT '川味腊肠', '猪肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 205 四川腊肉：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '四川腊肉' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '四川腊肉', '凉菜', 'type'
  UNION ALL SELECT '四川腊肉', '川味', 'taste'
  UNION ALL SELECT '四川腊肉', '重口', 'taste'
  UNION ALL SELECT '四川腊肉', '高蛋白', 'health'
  UNION ALL SELECT '四川腊肉', '想犒劳自己', 'mood'
  UNION ALL SELECT '四川腊肉', '午餐', 'meal'
  UNION ALL SELECT '四川腊肉', '晚餐', 'meal'
  UNION ALL SELECT '四川腊肉', '猪肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 206 九宫格火锅：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '九宫格火锅' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '九宫格火锅', '火锅', 'type'
  UNION ALL SELECT '九宫格火锅', '川味', 'taste'
  UNION ALL SELECT '九宫格火锅', '重口', 'taste'
  UNION ALL SELECT '九宫格火锅', '辣', 'taste'
  UNION ALL SELECT '九宫格火锅', '想解压', 'mood'
  UNION ALL SELECT '九宫格火锅', '开心', 'mood'
  UNION ALL SELECT '九宫格火锅', '晚餐', 'meal'
  UNION ALL SELECT '九宫格火锅', '夜宵', 'meal'
  UNION ALL SELECT '九宫格火锅', '牛羊肉', 'ingredient'
  UNION ALL SELECT '九宫格火锅', '内脏', 'ingredient'
  UNION ALL SELECT '九宫格火锅', '香菜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 207 美蛙鱼头火锅：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '美蛙鱼头火锅' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '美蛙鱼头火锅', '火锅', 'type'
  UNION ALL SELECT '美蛙鱼头火锅', '川味', 'taste'
  UNION ALL SELECT '美蛙鱼头火锅', '重口', 'taste'
  UNION ALL SELECT '美蛙鱼头火锅', '辣', 'taste'
  UNION ALL SELECT '美蛙鱼头火锅', '高蛋白', 'health'
  UNION ALL SELECT '美蛙鱼头火锅', '想解压', 'mood'
  UNION ALL SELECT '美蛙鱼头火锅', '晚餐', 'meal'
  UNION ALL SELECT '美蛙鱼头火锅', '海鲜', 'ingredient'
  UNION ALL SELECT '美蛙鱼头火锅', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 208 鱼头火锅：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '鱼头火锅' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '鱼头火锅', '火锅', 'type'
  UNION ALL SELECT '鱼头火锅', '川味', 'taste'
  UNION ALL SELECT '鱼头火锅', '重口', 'taste'
  UNION ALL SELECT '鱼头火锅', '辣', 'taste'
  UNION ALL SELECT '鱼头火锅', '高蛋白', 'health'
  UNION ALL SELECT '鱼头火锅', '想解压', 'mood'
  UNION ALL SELECT '鱼头火锅', '开心', 'mood'
  UNION ALL SELECT '鱼头火锅', '午餐', 'meal'
  UNION ALL SELECT '鱼头火锅', '晚餐', 'meal'
  UNION ALL SELECT '鱼头火锅', '海鲜', 'ingredient'
  UNION ALL SELECT '鱼头火锅', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 209 冷锅串串：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '冷锅串串' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '冷锅串串', '火锅', 'type'
  UNION ALL SELECT '冷锅串串', '川味', 'taste'
  UNION ALL SELECT '冷锅串串', '重口', 'taste'
  UNION ALL SELECT '冷锅串串', '辣', 'taste'
  UNION ALL SELECT '冷锅串串', '开心', 'mood'
  UNION ALL SELECT '冷锅串串', '想解压', 'mood'
  UNION ALL SELECT '冷锅串串', '晚餐', 'meal'
  UNION ALL SELECT '冷锅串串', '夜宵', 'meal'
  UNION ALL SELECT '冷锅串串', '牛羊肉', 'ingredient'
  UNION ALL SELECT '冷锅串串', '猪肉', 'ingredient'
  UNION ALL SELECT '冷锅串串', '香菜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 210 连锅汤：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '连锅汤' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '连锅汤', '汤', 'type'
  UNION ALL SELECT '连锅汤', '川味', 'taste'
  UNION ALL SELECT '连锅汤', '清淡', 'taste'
  UNION ALL SELECT '连锅汤', '鲜', 'taste'
  UNION ALL SELECT '连锅汤', '高蛋白', 'health'
  UNION ALL SELECT '连锅汤', '平静', 'mood'
  UNION ALL SELECT '连锅汤', '午餐', 'meal'
  UNION ALL SELECT '连锅汤', '晚餐', 'meal'
  UNION ALL SELECT '连锅汤', '猪肉', 'ingredient'
  UNION ALL SELECT '连锅汤', '萝卜', 'ingredient'
  UNION ALL SELECT '连锅汤', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 211 开水白菜：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '开水白菜' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '开水白菜', '汤', 'type'
  UNION ALL SELECT '开水白菜', '清淡', 'taste'
  UNION ALL SELECT '开水白菜', '鲜', 'taste'
  UNION ALL SELECT '开水白菜', '低脂', 'health'
  UNION ALL SELECT '开水白菜', '平静', 'mood'
  UNION ALL SELECT '开水白菜', '午餐', 'meal'
  UNION ALL SELECT '开水白菜', '晚餐', 'meal'
  UNION ALL SELECT '开水白菜', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 212 酸萝卜老鸭汤：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '酸萝卜老鸭汤' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '酸萝卜老鸭汤', '汤', 'type'
  UNION ALL SELECT '酸萝卜老鸭汤', '川味', 'taste'
  UNION ALL SELECT '酸萝卜老鸭汤', '清淡', 'taste'
  UNION ALL SELECT '酸萝卜老鸭汤', '鲜', 'taste'
  UNION ALL SELECT '酸萝卜老鸭汤', '高蛋白', 'health'
  UNION ALL SELECT '酸萝卜老鸭汤', '平静', 'mood'
  UNION ALL SELECT '酸萝卜老鸭汤', '疲惫', 'mood'
  UNION ALL SELECT '酸萝卜老鸭汤', '午餐', 'meal'
  UNION ALL SELECT '酸萝卜老鸭汤', '晚餐', 'meal'
  UNION ALL SELECT '酸萝卜老鸭汤', '萝卜', 'ingredient'
  UNION ALL SELECT '酸萝卜老鸭汤', '姜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 213 老妈蹄花：14 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '老妈蹄花' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '老妈蹄花', '汤', 'type'
  UNION ALL SELECT '老妈蹄花', '川味', 'taste'
  UNION ALL SELECT '老妈蹄花', '清淡', 'taste'
  UNION ALL SELECT '老妈蹄花', '鲜', 'taste'
  UNION ALL SELECT '老妈蹄花', '高蛋白', 'health'
  UNION ALL SELECT '老妈蹄花', '疲惫', 'mood'
  UNION ALL SELECT '老妈蹄花', '想犒劳自己', 'mood'
  UNION ALL SELECT '老妈蹄花', '午餐', 'meal'
  UNION ALL SELECT '老妈蹄花', '晚餐', 'meal'
  UNION ALL SELECT '老妈蹄花', '夜宵', 'meal'
  UNION ALL SELECT '老妈蹄花', '猪肉', 'ingredient'
  UNION ALL SELECT '老妈蹄花', '姜', 'ingredient'
  UNION ALL SELECT '老妈蹄花', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 214 豆花饭：13 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '豆花饭' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '豆花饭', '饭', 'type'
  UNION ALL SELECT '豆花饭', '川味', 'taste'
  UNION ALL SELECT '豆花饭', '重口', 'taste'
  UNION ALL SELECT '豆花饭', '辣', 'taste'
  UNION ALL SELECT '豆花饭', '高蛋白', 'health'
  UNION ALL SELECT '豆花饭', '没胃口', 'mood'
  UNION ALL SELECT '豆花饭', '开心', 'mood'
  UNION ALL SELECT '豆花饭', '早餐', 'meal'
  UNION ALL SELECT '豆花饭', '午餐', 'meal'
  UNION ALL SELECT '豆花饭', '花生', 'ingredient'
  UNION ALL SELECT '豆花饭', '葱', 'ingredient'
  UNION ALL SELECT '豆花饭', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 215 腊肉炒饭：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '腊肉炒饭' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '腊肉炒饭', '饭', 'type'
  UNION ALL SELECT '腊肉炒饭', '川味', 'taste'
  UNION ALL SELECT '腊肉炒饭', '重口', 'taste'
  UNION ALL SELECT '腊肉炒饭', '开心', 'mood'
  UNION ALL SELECT '腊肉炒饭', '午餐', 'meal'
  UNION ALL SELECT '腊肉炒饭', '晚餐', 'meal'
  UNION ALL SELECT '腊肉炒饭', '猪肉', 'ingredient'
  UNION ALL SELECT '腊肉炒饭', '鸡蛋', 'ingredient'
  UNION ALL SELECT '腊肉炒饭', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 216 香肠炒饭：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '香肠炒饭' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '香肠炒饭', '饭', 'type'
  UNION ALL SELECT '香肠炒饭', '川味', 'taste'
  UNION ALL SELECT '香肠炒饭', '重口', 'taste'
  UNION ALL SELECT '香肠炒饭', '开心', 'mood'
  UNION ALL SELECT '香肠炒饭', '午餐', 'meal'
  UNION ALL SELECT '香肠炒饭', '晚餐', 'meal'
  UNION ALL SELECT '香肠炒饭', '猪肉', 'ingredient'
  UNION ALL SELECT '香肠炒饭', '鸡蛋', 'ingredient'
  UNION ALL SELECT '香肠炒饭', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 217 豌杂面：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '豌杂面' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '豌杂面', '面', 'type'
  UNION ALL SELECT '豌杂面', '川味', 'taste'
  UNION ALL SELECT '豌杂面', '重口', 'taste'
  UNION ALL SELECT '豌杂面', '辣', 'taste'
  UNION ALL SELECT '豌杂面', '开心', 'mood'
  UNION ALL SELECT '豌杂面', '早餐', 'meal'
  UNION ALL SELECT '豌杂面', '午餐', 'meal'
  UNION ALL SELECT '豌杂面', '猪肉', 'ingredient'
  UNION ALL SELECT '豌杂面', '葱', 'ingredient'
  UNION ALL SELECT '豌杂面', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 218 火锅粉：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '火锅粉' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '火锅粉', '粉', 'type'
  UNION ALL SELECT '火锅粉', '川味', 'taste'
  UNION ALL SELECT '火锅粉', '重口', 'taste'
  UNION ALL SELECT '火锅粉', '辣', 'taste'
  UNION ALL SELECT '火锅粉', '没胃口', 'mood'
  UNION ALL SELECT '火锅粉', '午餐', 'meal'
  UNION ALL SELECT '火锅粉', '晚餐', 'meal'
  UNION ALL SELECT '火锅粉', '夜宵', 'meal'
  UNION ALL SELECT '火锅粉', '蒜', 'ingredient'
  UNION ALL SELECT '火锅粉', '香菜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 219 椒麻鸡：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '椒麻鸡' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '椒麻鸡', '凉菜', 'type'
  UNION ALL SELECT '椒麻鸡', '川味', 'taste'
  UNION ALL SELECT '椒麻鸡', '重口', 'taste'
  UNION ALL SELECT '椒麻鸡', '辣', 'taste'
  UNION ALL SELECT '椒麻鸡', '高蛋白', 'health'
  UNION ALL SELECT '椒麻鸡', '开心', 'mood'
  UNION ALL SELECT '椒麻鸡', '午餐', 'meal'
  UNION ALL SELECT '椒麻鸡', '晚餐', 'meal'
  UNION ALL SELECT '椒麻鸡', '葱', 'ingredient'
  UNION ALL SELECT '椒麻鸡', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 220 藤椒鱼：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '藤椒鱼' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '藤椒鱼', '家常菜', 'type'
  UNION ALL SELECT '藤椒鱼', '川味', 'taste'
  UNION ALL SELECT '藤椒鱼', '重口', 'taste'
  UNION ALL SELECT '藤椒鱼', '辣', 'taste'
  UNION ALL SELECT '藤椒鱼', '高蛋白', 'health'
  UNION ALL SELECT '藤椒鱼', '开心', 'mood'
  UNION ALL SELECT '藤椒鱼', '午餐', 'meal'
  UNION ALL SELECT '藤椒鱼', '晚餐', 'meal'
  UNION ALL SELECT '藤椒鱼', '海鲜', 'ingredient'
  UNION ALL SELECT '藤椒鱼', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 221 藤椒鸡：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '藤椒鸡' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '藤椒鸡', '凉菜', 'type'
  UNION ALL SELECT '藤椒鸡', '川味', 'taste'
  UNION ALL SELECT '藤椒鸡', '重口', 'taste'
  UNION ALL SELECT '藤椒鸡', '辣', 'taste'
  UNION ALL SELECT '藤椒鸡', '高蛋白', 'health'
  UNION ALL SELECT '藤椒鸡', '开心', 'mood'
  UNION ALL SELECT '藤椒鸡', '午餐', 'meal'
  UNION ALL SELECT '藤椒鸡', '晚餐', 'meal'
  UNION ALL SELECT '藤椒鸡', '葱', 'ingredient'
  UNION ALL SELECT '藤椒鸡', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 222 冒烤鸭：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '冒烤鸭' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '冒烤鸭', '家常菜', 'type'
  UNION ALL SELECT '冒烤鸭', '川味', 'taste'
  UNION ALL SELECT '冒烤鸭', '重口', 'taste'
  UNION ALL SELECT '冒烤鸭', '辣', 'taste'
  UNION ALL SELECT '冒烤鸭', '高蛋白', 'health'
  UNION ALL SELECT '冒烤鸭', '想解压', 'mood'
  UNION ALL SELECT '冒烤鸭', '开心', 'mood'
  UNION ALL SELECT '冒烤鸭', '午餐', 'meal'
  UNION ALL SELECT '冒烤鸭', '晚餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 223 麻辣拌：13 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '麻辣拌' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '麻辣拌', '凉菜', 'type'
  UNION ALL SELECT '麻辣拌', '川味', 'taste'
  UNION ALL SELECT '麻辣拌', '重口', 'taste'
  UNION ALL SELECT '麻辣拌', '辣', 'taste'
  UNION ALL SELECT '麻辣拌', '蔬菜', 'health'
  UNION ALL SELECT '麻辣拌', '开心', 'mood'
  UNION ALL SELECT '麻辣拌', '没胃口', 'mood'
  UNION ALL SELECT '麻辣拌', '午餐', 'meal'
  UNION ALL SELECT '麻辣拌', '晚餐', 'meal'
  UNION ALL SELECT '麻辣拌', '花生', 'ingredient'
  UNION ALL SELECT '麻辣拌', '香菜', 'ingredient'
  UNION ALL SELECT '麻辣拌', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 224 冷吃牛肉：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '冷吃牛肉' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '冷吃牛肉', '小食', 'type'
  UNION ALL SELECT '冷吃牛肉', '川味', 'taste'
  UNION ALL SELECT '冷吃牛肉', '重口', 'taste'
  UNION ALL SELECT '冷吃牛肉', '辣', 'taste'
  UNION ALL SELECT '冷吃牛肉', '高蛋白', 'health'
  UNION ALL SELECT '冷吃牛肉', '想解压', 'mood'
  UNION ALL SELECT '冷吃牛肉', '下午茶', 'meal'
  UNION ALL SELECT '冷吃牛肉', '夜宵', 'meal'
  UNION ALL SELECT '冷吃牛肉', '牛羊肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 225 卤鸡爪：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '卤鸡爪' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '卤鸡爪', '小食', 'type'
  UNION ALL SELECT '卤鸡爪', '川味', 'taste'
  UNION ALL SELECT '卤鸡爪', '重口', 'taste'
  UNION ALL SELECT '卤鸡爪', '辣', 'taste'
  UNION ALL SELECT '卤鸡爪', '高蛋白', 'health'
  UNION ALL SELECT '卤鸡爪', '开心', 'mood'
  UNION ALL SELECT '卤鸡爪', '下午茶', 'meal'
  UNION ALL SELECT '卤鸡爪', '夜宵', 'meal'
  UNION ALL SELECT '卤鸡爪', '姜', 'ingredient'
  UNION ALL SELECT '卤鸡爪', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 226 剁椒金针菇：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '剁椒金针菇' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '剁椒金针菇', '家常菜', 'type'
  UNION ALL SELECT '剁椒金针菇', '川味', 'taste'
  UNION ALL SELECT '剁椒金针菇', '辣', 'taste'
  UNION ALL SELECT '剁椒金针菇', '蔬菜', 'health'
  UNION ALL SELECT '剁椒金针菇', '没胃口', 'mood'
  UNION ALL SELECT '剁椒金针菇', '午餐', 'meal'
  UNION ALL SELECT '剁椒金针菇', '晚餐', 'meal'
  UNION ALL SELECT '剁椒金针菇', '蒜', 'ingredient'
  UNION ALL SELECT '剁椒金针菇', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 227 剁椒蒸排骨：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '剁椒蒸排骨' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '剁椒蒸排骨', '家常菜', 'type'
  UNION ALL SELECT '剁椒蒸排骨', '川味', 'taste'
  UNION ALL SELECT '剁椒蒸排骨', '重口', 'taste'
  UNION ALL SELECT '剁椒蒸排骨', '辣', 'taste'
  UNION ALL SELECT '剁椒蒸排骨', '高蛋白', 'health'
  UNION ALL SELECT '剁椒蒸排骨', '开心', 'mood'
  UNION ALL SELECT '剁椒蒸排骨', '午餐', 'meal'
  UNION ALL SELECT '剁椒蒸排骨', '晚餐', 'meal'
  UNION ALL SELECT '剁椒蒸排骨', '猪肉', 'ingredient'
  UNION ALL SELECT '剁椒蒸排骨', '蒜', 'ingredient'
  UNION ALL SELECT '剁椒蒸排骨', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 228 小炒腊肉：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '小炒腊肉' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '小炒腊肉', '家常菜', 'type'
  UNION ALL SELECT '小炒腊肉', '川味', 'taste'
  UNION ALL SELECT '小炒腊肉', '重口', 'taste'
  UNION ALL SELECT '小炒腊肉', '高蛋白', 'health'
  UNION ALL SELECT '小炒腊肉', '想犒劳自己', 'mood'
  UNION ALL SELECT '小炒腊肉', '午餐', 'meal'
  UNION ALL SELECT '小炒腊肉', '晚餐', 'meal'
  UNION ALL SELECT '小炒腊肉', '猪肉', 'ingredient'
  UNION ALL SELECT '小炒腊肉', '青椒', 'ingredient'
  UNION ALL SELECT '小炒腊肉', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 229 腊味合蒸：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '腊味合蒸' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '腊味合蒸', '家常菜', 'type'
  UNION ALL SELECT '腊味合蒸', '川味', 'taste'
  UNION ALL SELECT '腊味合蒸', '重口', 'taste'
  UNION ALL SELECT '腊味合蒸', '鲜', 'taste'
  UNION ALL SELECT '腊味合蒸', '高蛋白', 'health'
  UNION ALL SELECT '腊味合蒸', '想犒劳自己', 'mood'
  UNION ALL SELECT '腊味合蒸', '午餐', 'meal'
  UNION ALL SELECT '腊味合蒸', '晚餐', 'meal'
  UNION ALL SELECT '腊味合蒸', '猪肉', 'ingredient'
  UNION ALL SELECT '腊味合蒸', '姜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 230 湘西腊肉：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '湘西腊肉' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '湘西腊肉', '家常菜', 'type'
  UNION ALL SELECT '湘西腊肉', '川味', 'taste'
  UNION ALL SELECT '湘西腊肉', '重口', 'taste'
  UNION ALL SELECT '湘西腊肉', '高蛋白', 'health'
  UNION ALL SELECT '湘西腊肉', '想犒劳自己', 'mood'
  UNION ALL SELECT '湘西腊肉', '午餐', 'meal'
  UNION ALL SELECT '湘西腊肉', '晚餐', 'meal'
  UNION ALL SELECT '湘西腊肉', '猪肉', 'ingredient'
  UNION ALL SELECT '湘西腊肉', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 231 小炒香干：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '小炒香干' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '小炒香干', '家常菜', 'type'
  UNION ALL SELECT '小炒香干', '川味', 'taste'
  UNION ALL SELECT '小炒香干', '辣', 'taste'
  UNION ALL SELECT '小炒香干', '高蛋白', 'health'
  UNION ALL SELECT '小炒香干', '开心', 'mood'
  UNION ALL SELECT '小炒香干', '没胃口', 'mood'
  UNION ALL SELECT '小炒香干', '午餐', 'meal'
  UNION ALL SELECT '小炒香干', '晚餐', 'meal'
  UNION ALL SELECT '小炒香干', '青椒', 'ingredient'
  UNION ALL SELECT '小炒香干', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 232 攸县香干：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '攸县香干' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '攸县香干', '家常菜', 'type'
  UNION ALL SELECT '攸县香干', '川味', 'taste'
  UNION ALL SELECT '攸县香干', '辣', 'taste'
  UNION ALL SELECT '攸县香干', '高蛋白', 'health'
  UNION ALL SELECT '攸县香干', '开心', 'mood'
  UNION ALL SELECT '攸县香干', '午餐', 'meal'
  UNION ALL SELECT '攸县香干', '晚餐', 'meal'
  UNION ALL SELECT '攸县香干', '青椒', 'ingredient'
  UNION ALL SELECT '攸县香干', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 233 永州血鸭：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '永州血鸭' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '永州血鸭', '家常菜', 'type'
  UNION ALL SELECT '永州血鸭', '川味', 'taste'
  UNION ALL SELECT '永州血鸭', '重口', 'taste'
  UNION ALL SELECT '永州血鸭', '辣', 'taste'
  UNION ALL SELECT '永州血鸭', '高蛋白', 'health'
  UNION ALL SELECT '永州血鸭', '想犒劳自己', 'mood'
  UNION ALL SELECT '永州血鸭', '午餐', 'meal'
  UNION ALL SELECT '永州血鸭', '晚餐', 'meal'
  UNION ALL SELECT '永州血鸭', '内脏', 'ingredient'
  UNION ALL SELECT '永州血鸭', '姜', 'ingredient'
  UNION ALL SELECT '永州血鸭', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 234 东安子鸡：13 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '东安子鸡' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '东安子鸡', '家常菜', 'type'
  UNION ALL SELECT '东安子鸡', '川味', 'taste'
  UNION ALL SELECT '东安子鸡', '酸甜', 'taste'
  UNION ALL SELECT '东安子鸡', '辣', 'taste'
  UNION ALL SELECT '东安子鸡', '高蛋白', 'health'
  UNION ALL SELECT '东安子鸡', '开心', 'mood'
  UNION ALL SELECT '东安子鸡', '没胃口', 'mood'
  UNION ALL SELECT '东安子鸡', '午餐', 'meal'
  UNION ALL SELECT '东安子鸡', '晚餐', 'meal'
  UNION ALL SELECT '东安子鸡', '葱', 'ingredient'
  UNION ALL SELECT '东安子鸡', '姜', 'ingredient'
  UNION ALL SELECT '东安子鸡', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 235 浏阳蒸菜：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '浏阳蒸菜' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '浏阳蒸菜', '家常菜', 'type'
  UNION ALL SELECT '浏阳蒸菜', '川味', 'taste'
  UNION ALL SELECT '浏阳蒸菜', '辣', 'taste'
  UNION ALL SELECT '浏阳蒸菜', '蔬菜', 'health'
  UNION ALL SELECT '浏阳蒸菜', '平静', 'mood'
  UNION ALL SELECT '浏阳蒸菜', '没胃口', 'mood'
  UNION ALL SELECT '浏阳蒸菜', '午餐', 'meal'
  UNION ALL SELECT '浏阳蒸菜', '晚餐', 'meal'
  UNION ALL SELECT '浏阳蒸菜', '青椒', 'ingredient'
  UNION ALL SELECT '浏阳蒸菜', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 236 剁椒芋头：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '剁椒芋头' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '剁椒芋头', '家常菜', 'type'
  UNION ALL SELECT '剁椒芋头', '川味', 'taste'
  UNION ALL SELECT '剁椒芋头', '辣', 'taste'
  UNION ALL SELECT '剁椒芋头', '蔬菜', 'health'
  UNION ALL SELECT '剁椒芋头', '没胃口', 'mood'
  UNION ALL SELECT '剁椒芋头', '午餐', 'meal'
  UNION ALL SELECT '剁椒芋头', '晚餐', 'meal'
  UNION ALL SELECT '剁椒芋头', '葱', 'ingredient'
  UNION ALL SELECT '剁椒芋头', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 237 口味虾：13 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '口味虾' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '口味虾', '家常菜', 'type'
  UNION ALL SELECT '口味虾', '川味', 'taste'
  UNION ALL SELECT '口味虾', '重口', 'taste'
  UNION ALL SELECT '口味虾', '辣', 'taste'
  UNION ALL SELECT '口味虾', '高蛋白', 'health'
  UNION ALL SELECT '口味虾', '想解压', 'mood'
  UNION ALL SELECT '口味虾', '开心', 'mood'
  UNION ALL SELECT '口味虾', '晚餐', 'meal'
  UNION ALL SELECT '口味虾', '夜宵', 'meal'
  UNION ALL SELECT '口味虾', '海鲜', 'ingredient'
  UNION ALL SELECT '口味虾', '蒜', 'ingredient'
  UNION ALL SELECT '口味虾', '青椒', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 238 糖油粑粑：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '糖油粑粑' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '糖油粑粑', '甜品', 'type'
  UNION ALL SELECT '糖油粑粑', '甜', 'taste'
  UNION ALL SELECT '糖油粑粑', '油炸', 'health'
  UNION ALL SELECT '糖油粑粑', '开心', 'mood'
  UNION ALL SELECT '糖油粑粑', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 239 姊妹团子：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '姊妹团子' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '姊妹团子', '小食', 'type'
  UNION ALL SELECT '姊妹团子', '甜', 'taste'
  UNION ALL SELECT '姊妹团子', '鲜', 'taste'
  UNION ALL SELECT '姊妹团子', '开心', 'mood'
  UNION ALL SELECT '姊妹团子', '早餐', 'meal'
  UNION ALL SELECT '姊妹团子', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 240 擂辣椒皮蛋：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '擂辣椒皮蛋' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '擂辣椒皮蛋', '凉菜', 'type'
  UNION ALL SELECT '擂辣椒皮蛋', '川味', 'taste'
  UNION ALL SELECT '擂辣椒皮蛋', '辣', 'taste'
  UNION ALL SELECT '擂辣椒皮蛋', '重口', 'taste'
  UNION ALL SELECT '擂辣椒皮蛋', '没胃口', 'mood'
  UNION ALL SELECT '擂辣椒皮蛋', '开心', 'mood'
  UNION ALL SELECT '擂辣椒皮蛋', '午餐', 'meal'
  UNION ALL SELECT '擂辣椒皮蛋', '晚餐', 'meal'
  UNION ALL SELECT '擂辣椒皮蛋', '青椒', 'ingredient'
  UNION ALL SELECT '擂辣椒皮蛋', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 241 擂辣椒茄子：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '擂辣椒茄子' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '擂辣椒茄子', '凉菜', 'type'
  UNION ALL SELECT '擂辣椒茄子', '川味', 'taste'
  UNION ALL SELECT '擂辣椒茄子', '辣', 'taste'
  UNION ALL SELECT '擂辣椒茄子', '蔬菜', 'health'
  UNION ALL SELECT '擂辣椒茄子', '没胃口', 'mood'
  UNION ALL SELECT '擂辣椒茄子', '午餐', 'meal'
  UNION ALL SELECT '擂辣椒茄子', '晚餐', 'meal'
  UNION ALL SELECT '擂辣椒茄子', '青椒', 'ingredient'
  UNION ALL SELECT '擂辣椒茄子', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 242 虎皮青椒：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '虎皮青椒' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '虎皮青椒', '家常菜', 'type'
  UNION ALL SELECT '虎皮青椒', '川味', 'taste'
  UNION ALL SELECT '虎皮青椒', '辣', 'taste'
  UNION ALL SELECT '虎皮青椒', '蔬菜', 'health'
  UNION ALL SELECT '虎皮青椒', '没胃口', 'mood'
  UNION ALL SELECT '虎皮青椒', '午餐', 'meal'
  UNION ALL SELECT '虎皮青椒', '晚餐', 'meal'
  UNION ALL SELECT '虎皮青椒', '青椒', 'ingredient'
  UNION ALL SELECT '虎皮青椒', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 243 烟笋炒腊肉：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '烟笋炒腊肉' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '烟笋炒腊肉', '家常菜', 'type'
  UNION ALL SELECT '烟笋炒腊肉', '川味', 'taste'
  UNION ALL SELECT '烟笋炒腊肉', '重口', 'taste'
  UNION ALL SELECT '烟笋炒腊肉', '高蛋白', 'health'
  UNION ALL SELECT '烟笋炒腊肉', '想犒劳自己', 'mood'
  UNION ALL SELECT '烟笋炒腊肉', '午餐', 'meal'
  UNION ALL SELECT '烟笋炒腊肉', '晚餐', 'meal'
  UNION ALL SELECT '烟笋炒腊肉', '猪肉', 'ingredient'
  UNION ALL SELECT '烟笋炒腊肉', '青椒', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 244 腊八豆炒蛋：13 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '腊八豆炒蛋' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '腊八豆炒蛋', '家常菜', 'type'
  UNION ALL SELECT '腊八豆炒蛋', '川味', 'taste'
  UNION ALL SELECT '腊八豆炒蛋', '重口', 'taste'
  UNION ALL SELECT '腊八豆炒蛋', '高蛋白', 'health'
  UNION ALL SELECT '腊八豆炒蛋', '开心', 'mood'
  UNION ALL SELECT '腊八豆炒蛋', '没胃口', 'mood'
  UNION ALL SELECT '腊八豆炒蛋', '早餐', 'meal'
  UNION ALL SELECT '腊八豆炒蛋', '午餐', 'meal'
  UNION ALL SELECT '腊八豆炒蛋', '晚餐', 'meal'
  UNION ALL SELECT '腊八豆炒蛋', '鸡蛋', 'ingredient'
  UNION ALL SELECT '腊八豆炒蛋', '青椒', 'ingredient'
  UNION ALL SELECT '腊八豆炒蛋', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 245 粉蒸排骨：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '粉蒸排骨' AS dish_name, '川湘' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '粉蒸排骨', '家常菜', 'type'
  UNION ALL SELECT '粉蒸排骨', '川味', 'taste'
  UNION ALL SELECT '粉蒸排骨', '重口', 'taste'
  UNION ALL SELECT '粉蒸排骨', '高蛋白', 'health'
  UNION ALL SELECT '粉蒸排骨', '开心', 'mood'
  UNION ALL SELECT '粉蒸排骨', '想犒劳自己', 'mood'
  UNION ALL SELECT '粉蒸排骨', '午餐', 'meal'
  UNION ALL SELECT '粉蒸排骨', '晚餐', 'meal'
  UNION ALL SELECT '粉蒸排骨', '猪肉', 'ingredient'
  UNION ALL SELECT '粉蒸排骨', '葱', 'ingredient'
  UNION ALL SELECT '粉蒸排骨', '姜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 246 脆皮烧肉：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '脆皮烧肉' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '脆皮烧肉', '家常菜', 'type'
  UNION ALL SELECT '脆皮烧肉', '鲜', 'taste'
  UNION ALL SELECT '脆皮烧肉', '重口', 'taste'
  UNION ALL SELECT '脆皮烧肉', '高蛋白', 'health'
  UNION ALL SELECT '脆皮烧肉', '想犒劳自己', 'mood'
  UNION ALL SELECT '脆皮烧肉', '午餐', 'meal'
  UNION ALL SELECT '脆皮烧肉', '晚餐', 'meal'
  UNION ALL SELECT '脆皮烧肉', '猪肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 247 叉烧炒蛋：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '叉烧炒蛋' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '叉烧炒蛋', '家常菜', 'type'
  UNION ALL SELECT '叉烧炒蛋', '鲜', 'taste'
  UNION ALL SELECT '叉烧炒蛋', '甜', 'taste'
  UNION ALL SELECT '叉烧炒蛋', '高蛋白', 'health'
  UNION ALL SELECT '叉烧炒蛋', '开心', 'mood'
  UNION ALL SELECT '叉烧炒蛋', '早餐', 'meal'
  UNION ALL SELECT '叉烧炒蛋', '午餐', 'meal'
  UNION ALL SELECT '叉烧炒蛋', '猪肉', 'ingredient'
  UNION ALL SELECT '叉烧炒蛋', '鸡蛋', 'ingredient'
  UNION ALL SELECT '叉烧炒蛋', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 248 豉油鸡：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '豉油鸡' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '豉油鸡', '家常菜', 'type'
  UNION ALL SELECT '豉油鸡', '鲜', 'taste'
  UNION ALL SELECT '豉油鸡', '重口', 'taste'
  UNION ALL SELECT '豉油鸡', '高蛋白', 'health'
  UNION ALL SELECT '豉油鸡', '开心', 'mood'
  UNION ALL SELECT '豉油鸡', '想犒劳自己', 'mood'
  UNION ALL SELECT '豉油鸡', '午餐', 'meal'
  UNION ALL SELECT '豉油鸡', '晚餐', 'meal'
  UNION ALL SELECT '豉油鸡', '姜', 'ingredient'
  UNION ALL SELECT '豉油鸡', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 249 葱油鸡：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '葱油鸡' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '葱油鸡', '家常菜', 'type'
  UNION ALL SELECT '葱油鸡', '鲜', 'taste'
  UNION ALL SELECT '葱油鸡', '清淡', 'taste'
  UNION ALL SELECT '葱油鸡', '高蛋白', 'health'
  UNION ALL SELECT '葱油鸡', '平静', 'mood'
  UNION ALL SELECT '葱油鸡', '开心', 'mood'
  UNION ALL SELECT '葱油鸡', '午餐', 'meal'
  UNION ALL SELECT '葱油鸡', '晚餐', 'meal'
  UNION ALL SELECT '葱油鸡', '葱', 'ingredient'
  UNION ALL SELECT '葱油鸡', '姜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 250 盐焗鸡：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '盐焗鸡' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '盐焗鸡', '家常菜', 'type'
  UNION ALL SELECT '盐焗鸡', '鲜', 'taste'
  UNION ALL SELECT '盐焗鸡', '重口', 'taste'
  UNION ALL SELECT '盐焗鸡', '高蛋白', 'health'
  UNION ALL SELECT '盐焗鸡', '开心', 'mood'
  UNION ALL SELECT '盐焗鸡', '午餐', 'meal'
  UNION ALL SELECT '盐焗鸡', '晚餐', 'meal'
  UNION ALL SELECT '盐焗鸡', '姜', 'ingredient'
  UNION ALL SELECT '盐焗鸡', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 251 手撕鸡：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '手撕鸡' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '手撕鸡', '凉菜', 'type'
  UNION ALL SELECT '手撕鸡', '鲜', 'taste'
  UNION ALL SELECT '手撕鸡', '重口', 'taste'
  UNION ALL SELECT '手撕鸡', '高蛋白', 'health'
  UNION ALL SELECT '手撕鸡', '开心', 'mood'
  UNION ALL SELECT '手撕鸡', '午餐', 'meal'
  UNION ALL SELECT '手撕鸡', '晚餐', 'meal'
  UNION ALL SELECT '手撕鸡', '夜宵', 'meal'
  UNION ALL SELECT '手撕鸡', '葱', 'ingredient'
  UNION ALL SELECT '手撕鸡', '姜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 252 豉油皇鸡脚：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '豉油皇鸡脚' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '豉油皇鸡脚', '小食', 'type'
  UNION ALL SELECT '豉油皇鸡脚', '鲜', 'taste'
  UNION ALL SELECT '豉油皇鸡脚', '重口', 'taste'
  UNION ALL SELECT '豉油皇鸡脚', '高蛋白', 'health'
  UNION ALL SELECT '豉油皇鸡脚', '开心', 'mood'
  UNION ALL SELECT '豉油皇鸡脚', '下午茶', 'meal'
  UNION ALL SELECT '豉油皇鸡脚', '夜宵', 'meal'
  UNION ALL SELECT '豉油皇鸡脚', '姜', 'ingredient'
  UNION ALL SELECT '豉油皇鸡脚', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 253 白云猪手：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '白云猪手' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '白云猪手', '凉菜', 'type'
  UNION ALL SELECT '白云猪手', '酸甜', 'taste'
  UNION ALL SELECT '白云猪手', '鲜', 'taste'
  UNION ALL SELECT '白云猪手', '高蛋白', 'health'
  UNION ALL SELECT '白云猪手', '开心', 'mood'
  UNION ALL SELECT '白云猪手', '没胃口', 'mood'
  UNION ALL SELECT '白云猪手', '午餐', 'meal'
  UNION ALL SELECT '白云猪手', '晚餐', 'meal'
  UNION ALL SELECT '白云猪手', '姜', 'ingredient'
  UNION ALL SELECT '白云猪手', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 254 柱侯牛腩：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '柱侯牛腩' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '柱侯牛腩', '家常菜', 'type'
  UNION ALL SELECT '柱侯牛腩', '鲜', 'taste'
  UNION ALL SELECT '柱侯牛腩', '重口', 'taste'
  UNION ALL SELECT '柱侯牛腩', '高蛋白', 'health'
  UNION ALL SELECT '柱侯牛腩', '想犒劳自己', 'mood'
  UNION ALL SELECT '柱侯牛腩', '午餐', 'meal'
  UNION ALL SELECT '柱侯牛腩', '晚餐', 'meal'
  UNION ALL SELECT '柱侯牛腩', '牛羊肉', 'ingredient'
  UNION ALL SELECT '柱侯牛腩', '姜', 'ingredient'
  UNION ALL SELECT '柱侯牛腩', '萝卜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 255 萝卜牛腩：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '萝卜牛腩' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '萝卜牛腩', '家常菜', 'type'
  UNION ALL SELECT '萝卜牛腩', '鲜', 'taste'
  UNION ALL SELECT '萝卜牛腩', '重口', 'taste'
  UNION ALL SELECT '萝卜牛腩', '高蛋白', 'health'
  UNION ALL SELECT '萝卜牛腩', '开心', 'mood'
  UNION ALL SELECT '萝卜牛腩', '午餐', 'meal'
  UNION ALL SELECT '萝卜牛腩', '晚餐', 'meal'
  UNION ALL SELECT '萝卜牛腩', '牛羊肉', 'ingredient'
  UNION ALL SELECT '萝卜牛腩', '萝卜', 'ingredient'
  UNION ALL SELECT '萝卜牛腩', '姜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 256 牛腩煲：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '牛腩煲' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '牛腩煲', '家常菜', 'type'
  UNION ALL SELECT '牛腩煲', '鲜', 'taste'
  UNION ALL SELECT '牛腩煲', '重口', 'taste'
  UNION ALL SELECT '牛腩煲', '高蛋白', 'health'
  UNION ALL SELECT '牛腩煲', '想犒劳自己', 'mood'
  UNION ALL SELECT '牛腩煲', '午餐', 'meal'
  UNION ALL SELECT '牛腩煲', '晚餐', 'meal'
  UNION ALL SELECT '牛腩煲', '牛羊肉', 'ingredient'
  UNION ALL SELECT '牛腩煲', '萝卜', 'ingredient'
  UNION ALL SELECT '牛腩煲', '姜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 257 清汤牛腩：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '清汤牛腩' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '清汤牛腩', '汤', 'type'
  UNION ALL SELECT '清汤牛腩', '清淡', 'taste'
  UNION ALL SELECT '清汤牛腩', '鲜', 'taste'
  UNION ALL SELECT '清汤牛腩', '高蛋白', 'health'
  UNION ALL SELECT '清汤牛腩', '平静', 'mood'
  UNION ALL SELECT '清汤牛腩', '午餐', 'meal'
  UNION ALL SELECT '清汤牛腩', '晚餐', 'meal'
  UNION ALL SELECT '清汤牛腩', '牛羊肉', 'ingredient'
  UNION ALL SELECT '清汤牛腩', '萝卜', 'ingredient'
  UNION ALL SELECT '清汤牛腩', '姜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 258 咖喱鱼蛋：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '咖喱鱼蛋' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '咖喱鱼蛋', '小食', 'type'
  UNION ALL SELECT '咖喱鱼蛋', '重口', 'taste'
  UNION ALL SELECT '咖喱鱼蛋', '鲜', 'taste'
  UNION ALL SELECT '咖喱鱼蛋', '开心', 'mood'
  UNION ALL SELECT '咖喱鱼蛋', '下午茶', 'meal'
  UNION ALL SELECT '咖喱鱼蛋', '夜宵', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 259 咖喱牛腩：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '咖喱牛腩' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '咖喱牛腩', '家常菜', 'type'
  UNION ALL SELECT '咖喱牛腩', '重口', 'taste'
  UNION ALL SELECT '咖喱牛腩', '鲜', 'taste'
  UNION ALL SELECT '咖喱牛腩', '高蛋白', 'health'
  UNION ALL SELECT '咖喱牛腩', '开心', 'mood'
  UNION ALL SELECT '咖喱牛腩', '午餐', 'meal'
  UNION ALL SELECT '咖喱牛腩', '晚餐', 'meal'
  UNION ALL SELECT '咖喱牛腩', '牛羊肉', 'ingredient'
  UNION ALL SELECT '咖喱牛腩', '洋葱', 'ingredient'
  UNION ALL SELECT '咖喱牛腩', '萝卜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 260 梅菜扣肉：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '梅菜扣肉' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '梅菜扣肉', '家常菜', 'type'
  UNION ALL SELECT '梅菜扣肉', '重口', 'taste'
  UNION ALL SELECT '梅菜扣肉', '鲜', 'taste'
  UNION ALL SELECT '梅菜扣肉', '高蛋白', 'health'
  UNION ALL SELECT '梅菜扣肉', '想犒劳自己', 'mood'
  UNION ALL SELECT '梅菜扣肉', '午餐', 'meal'
  UNION ALL SELECT '梅菜扣肉', '晚餐', 'meal'
  UNION ALL SELECT '梅菜扣肉', '猪肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 261 芋头扣肉：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '芋头扣肉' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '芋头扣肉', '家常菜', 'type'
  UNION ALL SELECT '芋头扣肉', '重口', 'taste'
  UNION ALL SELECT '芋头扣肉', '鲜', 'taste'
  UNION ALL SELECT '芋头扣肉', '高蛋白', 'health'
  UNION ALL SELECT '芋头扣肉', '想犒劳自己', 'mood'
  UNION ALL SELECT '芋头扣肉', '午餐', 'meal'
  UNION ALL SELECT '芋头扣肉', '晚餐', 'meal'
  UNION ALL SELECT '芋头扣肉', '猪肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 262 客家酿豆腐：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '客家酿豆腐' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '客家酿豆腐', '家常菜', 'type'
  UNION ALL SELECT '客家酿豆腐', '鲜', 'taste'
  UNION ALL SELECT '客家酿豆腐', '清淡', 'taste'
  UNION ALL SELECT '客家酿豆腐', '高蛋白', 'health'
  UNION ALL SELECT '客家酿豆腐', '开心', 'mood'
  UNION ALL SELECT '客家酿豆腐', '平静', 'mood'
  UNION ALL SELECT '客家酿豆腐', '午餐', 'meal'
  UNION ALL SELECT '客家酿豆腐', '晚餐', 'meal'
  UNION ALL SELECT '客家酿豆腐', '猪肉', 'ingredient'
  UNION ALL SELECT '客家酿豆腐', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 263 客家酿三宝：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '客家酿三宝' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '客家酿三宝', '家常菜', 'type'
  UNION ALL SELECT '客家酿三宝', '鲜', 'taste'
  UNION ALL SELECT '客家酿三宝', '高蛋白', 'health'
  UNION ALL SELECT '客家酿三宝', '开心', 'mood'
  UNION ALL SELECT '客家酿三宝', '午餐', 'meal'
  UNION ALL SELECT '客家酿三宝', '晚餐', 'meal'
  UNION ALL SELECT '客家酿三宝', '猪肉', 'ingredient'
  UNION ALL SELECT '客家酿三宝', '葱', 'ingredient'
  UNION ALL SELECT '客家酿三宝', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 264 梅菜蒸肉饼：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '梅菜蒸肉饼' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '梅菜蒸肉饼', '家常菜', 'type'
  UNION ALL SELECT '梅菜蒸肉饼', '鲜', 'taste'
  UNION ALL SELECT '梅菜蒸肉饼', '重口', 'taste'
  UNION ALL SELECT '梅菜蒸肉饼', '高蛋白', 'health'
  UNION ALL SELECT '梅菜蒸肉饼', '开心', 'mood'
  UNION ALL SELECT '梅菜蒸肉饼', '午餐', 'meal'
  UNION ALL SELECT '梅菜蒸肉饼', '晚餐', 'meal'
  UNION ALL SELECT '梅菜蒸肉饼', '猪肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 265 咸鱼肉饼：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '咸鱼肉饼' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '咸鱼肉饼', '家常菜', 'type'
  UNION ALL SELECT '咸鱼肉饼', '鲜', 'taste'
  UNION ALL SELECT '咸鱼肉饼', '重口', 'taste'
  UNION ALL SELECT '咸鱼肉饼', '高蛋白', 'health'
  UNION ALL SELECT '咸鱼肉饼', '没胃口', 'mood'
  UNION ALL SELECT '咸鱼肉饼', '午餐', 'meal'
  UNION ALL SELECT '咸鱼肉饼', '晚餐', 'meal'
  UNION ALL SELECT '咸鱼肉饼', '猪肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 266 蒸水蛋：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '蒸水蛋' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '蒸水蛋', '家常菜', 'type'
  UNION ALL SELECT '蒸水蛋', '清淡', 'taste'
  UNION ALL SELECT '蒸水蛋', '鲜', 'taste'
  UNION ALL SELECT '蒸水蛋', '高蛋白', 'health'
  UNION ALL SELECT '蒸水蛋', '没胃口', 'mood'
  UNION ALL SELECT '蒸水蛋', '平静', 'mood'
  UNION ALL SELECT '蒸水蛋', '早餐', 'meal'
  UNION ALL SELECT '蒸水蛋', '午餐', 'meal'
  UNION ALL SELECT '蒸水蛋', '晚餐', 'meal'
  UNION ALL SELECT '蒸水蛋', '鸡蛋', 'ingredient'
  UNION ALL SELECT '蒸水蛋', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 267 三色蒸蛋：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '三色蒸蛋' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '三色蒸蛋', '家常菜', 'type'
  UNION ALL SELECT '三色蒸蛋', '清淡', 'taste'
  UNION ALL SELECT '三色蒸蛋', '鲜', 'taste'
  UNION ALL SELECT '三色蒸蛋', '高蛋白', 'health'
  UNION ALL SELECT '三色蒸蛋', '开心', 'mood'
  UNION ALL SELECT '三色蒸蛋', '午餐', 'meal'
  UNION ALL SELECT '三色蒸蛋', '晚餐', 'meal'
  UNION ALL SELECT '三色蒸蛋', '鸡蛋', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 268 清蒸鲈鱼：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '清蒸鲈鱼' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '清蒸鲈鱼', '家常菜', 'type'
  UNION ALL SELECT '清蒸鲈鱼', '清淡', 'taste'
  UNION ALL SELECT '清蒸鲈鱼', '鲜', 'taste'
  UNION ALL SELECT '清蒸鲈鱼', '高蛋白', 'health'
  UNION ALL SELECT '清蒸鲈鱼', '平静', 'mood'
  UNION ALL SELECT '清蒸鲈鱼', '疲惫', 'mood'
  UNION ALL SELECT '清蒸鲈鱼', '午餐', 'meal'
  UNION ALL SELECT '清蒸鲈鱼', '晚餐', 'meal'
  UNION ALL SELECT '清蒸鲈鱼', '海鲜', 'ingredient'
  UNION ALL SELECT '清蒸鲈鱼', '姜', 'ingredient'
  UNION ALL SELECT '清蒸鲈鱼', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 269 豉汁蒸鱼：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '豉汁蒸鱼' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '豉汁蒸鱼', '家常菜', 'type'
  UNION ALL SELECT '豉汁蒸鱼', '鲜', 'taste'
  UNION ALL SELECT '豉汁蒸鱼', '清淡', 'taste'
  UNION ALL SELECT '豉汁蒸鱼', '高蛋白', 'health'
  UNION ALL SELECT '豉汁蒸鱼', '平静', 'mood'
  UNION ALL SELECT '豉汁蒸鱼', '午餐', 'meal'
  UNION ALL SELECT '豉汁蒸鱼', '晚餐', 'meal'
  UNION ALL SELECT '豉汁蒸鱼', '海鲜', 'ingredient'
  UNION ALL SELECT '豉汁蒸鱼', '姜', 'ingredient'
  UNION ALL SELECT '豉汁蒸鱼', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 270 香煎黄花鱼：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '香煎黄花鱼' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '香煎黄花鱼', '家常菜', 'type'
  UNION ALL SELECT '香煎黄花鱼', '鲜', 'taste'
  UNION ALL SELECT '香煎黄花鱼', '高蛋白', 'health'
  UNION ALL SELECT '香煎黄花鱼', '开心', 'mood'
  UNION ALL SELECT '香煎黄花鱼', '午餐', 'meal'
  UNION ALL SELECT '香煎黄花鱼', '晚餐', 'meal'
  UNION ALL SELECT '香煎黄花鱼', '海鲜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 271 蒜蓉蒸生蚝：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '蒜蓉蒸生蚝' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '蒜蓉蒸生蚝', '家常菜', 'type'
  UNION ALL SELECT '蒜蓉蒸生蚝', '鲜', 'taste'
  UNION ALL SELECT '蒜蓉蒸生蚝', '高蛋白', 'health'
  UNION ALL SELECT '蒜蓉蒸生蚝', '想犒劳自己', 'mood'
  UNION ALL SELECT '蒜蓉蒸生蚝', '晚餐', 'meal'
  UNION ALL SELECT '蒜蓉蒸生蚝', '夜宵', 'meal'
  UNION ALL SELECT '蒜蓉蒸生蚝', '海鲜', 'ingredient'
  UNION ALL SELECT '蒜蓉蒸生蚝', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 272 姜葱炒蟹：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '姜葱炒蟹' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '姜葱炒蟹', '家常菜', 'type'
  UNION ALL SELECT '姜葱炒蟹', '鲜', 'taste'
  UNION ALL SELECT '姜葱炒蟹', '高蛋白', 'health'
  UNION ALL SELECT '姜葱炒蟹', '开心', 'mood'
  UNION ALL SELECT '姜葱炒蟹', '想犒劳自己', 'mood'
  UNION ALL SELECT '姜葱炒蟹', '晚餐', 'meal'
  UNION ALL SELECT '姜葱炒蟹', '海鲜', 'ingredient'
  UNION ALL SELECT '姜葱炒蟹', '姜', 'ingredient'
  UNION ALL SELECT '姜葱炒蟹', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 273 避风塘炒虾：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '避风塘炒虾' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '避风塘炒虾', '家常菜', 'type'
  UNION ALL SELECT '避风塘炒虾', '鲜', 'taste'
  UNION ALL SELECT '避风塘炒虾', '重口', 'taste'
  UNION ALL SELECT '避风塘炒虾', '高蛋白', 'health'
  UNION ALL SELECT '避风塘炒虾', '开心', 'mood'
  UNION ALL SELECT '避风塘炒虾', '午餐', 'meal'
  UNION ALL SELECT '避风塘炒虾', '晚餐', 'meal'
  UNION ALL SELECT '避风塘炒虾', '海鲜', 'ingredient'
  UNION ALL SELECT '避风塘炒虾', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 274 椒盐濑尿虾：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '椒盐濑尿虾' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '椒盐濑尿虾', '家常菜', 'type'
  UNION ALL SELECT '椒盐濑尿虾', '鲜', 'taste'
  UNION ALL SELECT '椒盐濑尿虾', '重口', 'taste'
  UNION ALL SELECT '椒盐濑尿虾', '高蛋白', 'health'
  UNION ALL SELECT '椒盐濑尿虾', '开心', 'mood'
  UNION ALL SELECT '椒盐濑尿虾', '晚餐', 'meal'
  UNION ALL SELECT '椒盐濑尿虾', '夜宵', 'meal'
  UNION ALL SELECT '椒盐濑尿虾', '海鲜', 'ingredient'
  UNION ALL SELECT '椒盐濑尿虾', '蒜', 'ingredient'
  UNION ALL SELECT '椒盐濑尿虾', '青椒', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 275 豉汁炒蚬：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '豉汁炒蚬' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '豉汁炒蚬', '家常菜', 'type'
  UNION ALL SELECT '豉汁炒蚬', '鲜', 'taste'
  UNION ALL SELECT '豉汁炒蚬', '重口', 'taste'
  UNION ALL SELECT '豉汁炒蚬', '高蛋白', 'health'
  UNION ALL SELECT '豉汁炒蚬', '开心', 'mood'
  UNION ALL SELECT '豉汁炒蚬', '晚餐', 'meal'
  UNION ALL SELECT '豉汁炒蚬', '夜宵', 'meal'
  UNION ALL SELECT '豉汁炒蚬', '海鲜', 'ingredient'
  UNION ALL SELECT '豉汁炒蚬', '蒜', 'ingredient'
  UNION ALL SELECT '豉汁炒蚬', '青椒', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 276 豉油皇炒面：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '豉油皇炒面' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '豉油皇炒面', '面', 'type'
  UNION ALL SELECT '豉油皇炒面', '鲜', 'taste'
  UNION ALL SELECT '豉油皇炒面', '重口', 'taste'
  UNION ALL SELECT '豉油皇炒面', '开心', 'mood'
  UNION ALL SELECT '豉油皇炒面', '午餐', 'meal'
  UNION ALL SELECT '豉油皇炒面', '晚餐', 'meal'
  UNION ALL SELECT '豉油皇炒面', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 277 星洲炒米粉：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '星洲炒米粉' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '星洲炒米粉', '粉', 'type'
  UNION ALL SELECT '星洲炒米粉', '鲜', 'taste'
  UNION ALL SELECT '星洲炒米粉', '辣', 'taste'
  UNION ALL SELECT '星洲炒米粉', '开心', 'mood'
  UNION ALL SELECT '星洲炒米粉', '午餐', 'meal'
  UNION ALL SELECT '星洲炒米粉', '晚餐', 'meal'
  UNION ALL SELECT '星洲炒米粉', '海鲜', 'ingredient'
  UNION ALL SELECT '星洲炒米粉', '鸡蛋', 'ingredient'
  UNION ALL SELECT '星洲炒米粉', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 278 湿炒牛河：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '湿炒牛河' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '湿炒牛河', '粉', 'type'
  UNION ALL SELECT '湿炒牛河', '鲜', 'taste'
  UNION ALL SELECT '湿炒牛河', '重口', 'taste'
  UNION ALL SELECT '湿炒牛河', '高蛋白', 'health'
  UNION ALL SELECT '湿炒牛河', '开心', 'mood'
  UNION ALL SELECT '湿炒牛河', '午餐', 'meal'
  UNION ALL SELECT '湿炒牛河', '晚餐', 'meal'
  UNION ALL SELECT '湿炒牛河', '牛羊肉', 'ingredient'
  UNION ALL SELECT '湿炒牛河', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 279 炒贵刁：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '炒贵刁' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '炒贵刁', '面', 'type'
  UNION ALL SELECT '炒贵刁', '酸甜', 'taste'
  UNION ALL SELECT '炒贵刁', '鲜', 'taste'
  UNION ALL SELECT '炒贵刁', '开心', 'mood'
  UNION ALL SELECT '炒贵刁', '午餐', 'meal'
  UNION ALL SELECT '炒贵刁', '晚餐', 'meal'
  UNION ALL SELECT '炒贵刁', '海鲜', 'ingredient'
  UNION ALL SELECT '炒贵刁', '鸡蛋', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 280 广式炒饭：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '广式炒饭' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '广式炒饭', '饭', 'type'
  UNION ALL SELECT '广式炒饭', '鲜', 'taste'
  UNION ALL SELECT '广式炒饭', '开心', 'mood'
  UNION ALL SELECT '广式炒饭', '午餐', 'meal'
  UNION ALL SELECT '广式炒饭', '晚餐', 'meal'
  UNION ALL SELECT '广式炒饭', '鸡蛋', 'ingredient'
  UNION ALL SELECT '广式炒饭', '猪肉', 'ingredient'
  UNION ALL SELECT '广式炒饭', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 281 福建炒饭：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '福建炒饭' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '福建炒饭', '饭', 'type'
  UNION ALL SELECT '福建炒饭', '鲜', 'taste'
  UNION ALL SELECT '福建炒饭', '重口', 'taste'
  UNION ALL SELECT '福建炒饭', '高蛋白', 'health'
  UNION ALL SELECT '福建炒饭', '开心', 'mood'
  UNION ALL SELECT '福建炒饭', '午餐', 'meal'
  UNION ALL SELECT '福建炒饭', '晚餐', 'meal'
  UNION ALL SELECT '福建炒饭', '海鲜', 'ingredient'
  UNION ALL SELECT '福建炒饭', '鸡蛋', 'ingredient'
  UNION ALL SELECT '福建炒饭', '猪肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 282 腊味煲仔饭：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '腊味煲仔饭' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '腊味煲仔饭', '饭', 'type'
  UNION ALL SELECT '腊味煲仔饭', '鲜', 'taste'
  UNION ALL SELECT '腊味煲仔饭', '重口', 'taste'
  UNION ALL SELECT '腊味煲仔饭', '高蛋白', 'health'
  UNION ALL SELECT '腊味煲仔饭', '想犒劳自己', 'mood'
  UNION ALL SELECT '腊味煲仔饭', '午餐', 'meal'
  UNION ALL SELECT '腊味煲仔饭', '晚餐', 'meal'
  UNION ALL SELECT '腊味煲仔饭', '猪肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 283 窝蛋牛肉饭：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '窝蛋牛肉饭' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '窝蛋牛肉饭', '饭', 'type'
  UNION ALL SELECT '窝蛋牛肉饭', '鲜', 'taste'
  UNION ALL SELECT '窝蛋牛肉饭', '高蛋白', 'health'
  UNION ALL SELECT '窝蛋牛肉饭', '开心', 'mood'
  UNION ALL SELECT '窝蛋牛肉饭', '午餐', 'meal'
  UNION ALL SELECT '窝蛋牛肉饭', '晚餐', 'meal'
  UNION ALL SELECT '窝蛋牛肉饭', '牛羊肉', 'ingredient'
  UNION ALL SELECT '窝蛋牛肉饭', '鸡蛋', 'ingredient'
  UNION ALL SELECT '窝蛋牛肉饭', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 284 滑蛋虾仁饭：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '滑蛋虾仁饭' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '滑蛋虾仁饭', '饭', 'type'
  UNION ALL SELECT '滑蛋虾仁饭', '鲜', 'taste'
  UNION ALL SELECT '滑蛋虾仁饭', '高蛋白', 'health'
  UNION ALL SELECT '滑蛋虾仁饭', '开心', 'mood'
  UNION ALL SELECT '滑蛋虾仁饭', '没胃口', 'mood'
  UNION ALL SELECT '滑蛋虾仁饭', '午餐', 'meal'
  UNION ALL SELECT '滑蛋虾仁饭', '晚餐', 'meal'
  UNION ALL SELECT '滑蛋虾仁饭', '海鲜', 'ingredient'
  UNION ALL SELECT '滑蛋虾仁饭', '鸡蛋', 'ingredient'
  UNION ALL SELECT '滑蛋虾仁饭', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 285 葡国鸡饭：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '葡国鸡饭' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '葡国鸡饭', '饭', 'type'
  UNION ALL SELECT '葡国鸡饭', '鲜', 'taste'
  UNION ALL SELECT '葡国鸡饭', '重口', 'taste'
  UNION ALL SELECT '葡国鸡饭', '高蛋白', 'health'
  UNION ALL SELECT '葡国鸡饭', '开心', 'mood'
  UNION ALL SELECT '葡国鸡饭', '午餐', 'meal'
  UNION ALL SELECT '葡国鸡饭', '晚餐', 'meal'
  UNION ALL SELECT '葡国鸡饭', '葱', 'ingredient'
  UNION ALL SELECT '葡国鸡饭', '姜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 286 咸鱼鸡粒炒饭：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '咸鱼鸡粒炒饭' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '咸鱼鸡粒炒饭', '饭', 'type'
  UNION ALL SELECT '咸鱼鸡粒炒饭', '鲜', 'taste'
  UNION ALL SELECT '咸鱼鸡粒炒饭', '重口', 'taste'
  UNION ALL SELECT '咸鱼鸡粒炒饭', '高蛋白', 'health'
  UNION ALL SELECT '咸鱼鸡粒炒饭', '开心', 'mood'
  UNION ALL SELECT '咸鱼鸡粒炒饭', '午餐', 'meal'
  UNION ALL SELECT '咸鱼鸡粒炒饭', '晚餐', 'meal'
  UNION ALL SELECT '咸鱼鸡粒炒饭', '鸡蛋', 'ingredient'
  UNION ALL SELECT '咸鱼鸡粒炒饭', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 287 生滚牛肉粥：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '生滚牛肉粥' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '生滚牛肉粥', '粥', 'type'
  UNION ALL SELECT '生滚牛肉粥', '清淡', 'taste'
  UNION ALL SELECT '生滚牛肉粥', '鲜', 'taste'
  UNION ALL SELECT '生滚牛肉粥', '高蛋白', 'health'
  UNION ALL SELECT '生滚牛肉粥', '平静', 'mood'
  UNION ALL SELECT '生滚牛肉粥', '疲惫', 'mood'
  UNION ALL SELECT '生滚牛肉粥', '早餐', 'meal'
  UNION ALL SELECT '生滚牛肉粥', '夜宵', 'meal'
  UNION ALL SELECT '生滚牛肉粥', '牛羊肉', 'ingredient'
  UNION ALL SELECT '生滚牛肉粥', '姜', 'ingredient'
  UNION ALL SELECT '生滚牛肉粥', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 288 鱼片粥：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '鱼片粥' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '鱼片粥', '粥', 'type'
  UNION ALL SELECT '鱼片粥', '清淡', 'taste'
  UNION ALL SELECT '鱼片粥', '鲜', 'taste'
  UNION ALL SELECT '鱼片粥', '高蛋白', 'health'
  UNION ALL SELECT '鱼片粥', '平静', 'mood'
  UNION ALL SELECT '鱼片粥', '没胃口', 'mood'
  UNION ALL SELECT '鱼片粥', '早餐', 'meal'
  UNION ALL SELECT '鱼片粥', '夜宵', 'meal'
  UNION ALL SELECT '鱼片粥', '海鲜', 'ingredient'
  UNION ALL SELECT '鱼片粥', '姜', 'ingredient'
  UNION ALL SELECT '鱼片粥', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 289 滑鸡粥：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '滑鸡粥' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '滑鸡粥', '粥', 'type'
  UNION ALL SELECT '滑鸡粥', '清淡', 'taste'
  UNION ALL SELECT '滑鸡粥', '鲜', 'taste'
  UNION ALL SELECT '滑鸡粥', '高蛋白', 'health'
  UNION ALL SELECT '滑鸡粥', '平静', 'mood'
  UNION ALL SELECT '滑鸡粥', '疲惫', 'mood'
  UNION ALL SELECT '滑鸡粥', '早餐', 'meal'
  UNION ALL SELECT '滑鸡粥', '夜宵', 'meal'
  UNION ALL SELECT '滑鸡粥', '葱', 'ingredient'
  UNION ALL SELECT '滑鸡粥', '姜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 290 猪杂粥：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '猪杂粥' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '猪杂粥', '粥', 'type'
  UNION ALL SELECT '猪杂粥', '鲜', 'taste'
  UNION ALL SELECT '猪杂粥', '清淡', 'taste'
  UNION ALL SELECT '猪杂粥', '高蛋白', 'health'
  UNION ALL SELECT '猪杂粥', '开心', 'mood'
  UNION ALL SELECT '猪杂粥', '早餐', 'meal'
  UNION ALL SELECT '猪杂粥', '夜宵', 'meal'
  UNION ALL SELECT '猪杂粥', '内脏', 'ingredient'
  UNION ALL SELECT '猪杂粥', '姜', 'ingredient'
  UNION ALL SELECT '猪杂粥', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 291 砂锅粥：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '砂锅粥' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '砂锅粥', '粥', 'type'
  UNION ALL SELECT '砂锅粥', '鲜', 'taste'
  UNION ALL SELECT '砂锅粥', '清淡', 'taste'
  UNION ALL SELECT '砂锅粥', '高蛋白', 'health'
  UNION ALL SELECT '砂锅粥', '想犒劳自己', 'mood'
  UNION ALL SELECT '砂锅粥', '晚餐', 'meal'
  UNION ALL SELECT '砂锅粥', '夜宵', 'meal'
  UNION ALL SELECT '砂锅粥', '海鲜', 'ingredient'
  UNION ALL SELECT '砂锅粥', '姜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 292 例汤：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '例汤' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '例汤', '汤', 'type'
  UNION ALL SELECT '例汤', '清淡', 'taste'
  UNION ALL SELECT '例汤', '鲜', 'taste'
  UNION ALL SELECT '例汤', '低脂', 'health'
  UNION ALL SELECT '例汤', '平静', 'mood'
  UNION ALL SELECT '例汤', '午餐', 'meal'
  UNION ALL SELECT '例汤', '晚餐', 'meal'
  UNION ALL SELECT '例汤', '猪肉', 'ingredient'
  UNION ALL SELECT '例汤', '萝卜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 293 老火靓汤：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '老火靓汤' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '老火靓汤', '汤', 'type'
  UNION ALL SELECT '老火靓汤', '清淡', 'taste'
  UNION ALL SELECT '老火靓汤', '鲜', 'taste'
  UNION ALL SELECT '老火靓汤', '高蛋白', 'health'
  UNION ALL SELECT '老火靓汤', '平静', 'mood'
  UNION ALL SELECT '老火靓汤', '疲惫', 'mood'
  UNION ALL SELECT '老火靓汤', '午餐', 'meal'
  UNION ALL SELECT '老火靓汤', '晚餐', 'meal'
  UNION ALL SELECT '老火靓汤', '猪肉', 'ingredient'
  UNION ALL SELECT '老火靓汤', '姜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 294 冬瓜排骨汤：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '冬瓜排骨汤' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '冬瓜排骨汤', '汤', 'type'
  UNION ALL SELECT '冬瓜排骨汤', '清淡', 'taste'
  UNION ALL SELECT '冬瓜排骨汤', '鲜', 'taste'
  UNION ALL SELECT '冬瓜排骨汤', '高蛋白', 'health'
  UNION ALL SELECT '冬瓜排骨汤', '平静', 'mood'
  UNION ALL SELECT '冬瓜排骨汤', '疲惫', 'mood'
  UNION ALL SELECT '冬瓜排骨汤', '午餐', 'meal'
  UNION ALL SELECT '冬瓜排骨汤', '晚餐', 'meal'
  UNION ALL SELECT '冬瓜排骨汤', '猪肉', 'ingredient'
  UNION ALL SELECT '冬瓜排骨汤', '姜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 295 霸王花排骨汤：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '霸王花排骨汤' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '霸王花排骨汤', '汤', 'type'
  UNION ALL SELECT '霸王花排骨汤', '清淡', 'taste'
  UNION ALL SELECT '霸王花排骨汤', '鲜', 'taste'
  UNION ALL SELECT '霸王花排骨汤', '高蛋白', 'health'
  UNION ALL SELECT '霸王花排骨汤', '平静', 'mood'
  UNION ALL SELECT '霸王花排骨汤', '午餐', 'meal'
  UNION ALL SELECT '霸王花排骨汤', '晚餐', 'meal'
  UNION ALL SELECT '霸王花排骨汤', '猪肉', 'ingredient'
  UNION ALL SELECT '霸王花排骨汤', '姜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 296 豉汁凤爪：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '豉汁凤爪' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '豉汁凤爪', '小食', 'type'
  UNION ALL SELECT '豉汁凤爪', '鲜', 'taste'
  UNION ALL SELECT '豉汁凤爪', '重口', 'taste'
  UNION ALL SELECT '豉汁凤爪', '高蛋白', 'health'
  UNION ALL SELECT '豉汁凤爪', '开心', 'mood'
  UNION ALL SELECT '豉汁凤爪', '早餐', 'meal'
  UNION ALL SELECT '豉汁凤爪', '午餐', 'meal'
  UNION ALL SELECT '豉汁凤爪', '姜', 'ingredient'
  UNION ALL SELECT '豉汁凤爪', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 297 金钱肚：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '金钱肚' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '金钱肚', '小食', 'type'
  UNION ALL SELECT '金钱肚', '鲜', 'taste'
  UNION ALL SELECT '金钱肚', '重口', 'taste'
  UNION ALL SELECT '金钱肚', '高蛋白', 'health'
  UNION ALL SELECT '金钱肚', '开心', 'mood'
  UNION ALL SELECT '金钱肚', '早餐', 'meal'
  UNION ALL SELECT '金钱肚', '午餐', 'meal'
  UNION ALL SELECT '金钱肚', '姜', 'ingredient'
  UNION ALL SELECT '金钱肚', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 298 糯米鸡：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '糯米鸡' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '糯米鸡', '小食', 'type'
  UNION ALL SELECT '糯米鸡', '鲜', 'taste'
  UNION ALL SELECT '糯米鸡', '高蛋白', 'health'
  UNION ALL SELECT '糯米鸡', '开心', 'mood'
  UNION ALL SELECT '糯米鸡', '想犒劳自己', 'mood'
  UNION ALL SELECT '糯米鸡', '早餐', 'meal'
  UNION ALL SELECT '糯米鸡', '午餐', 'meal'
  UNION ALL SELECT '糯米鸡', '猪肉', 'ingredient'
  UNION ALL SELECT '糯米鸡', '香菇', 'ingredient'
  UNION ALL SELECT '糯米鸡', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 299 萝卜糕：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '萝卜糕' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '萝卜糕', '小食', 'type'
  UNION ALL SELECT '萝卜糕', '鲜', 'taste'
  UNION ALL SELECT '萝卜糕', '开心', 'mood'
  UNION ALL SELECT '萝卜糕', '早餐', 'meal'
  UNION ALL SELECT '萝卜糕', '下午茶', 'meal'
  UNION ALL SELECT '萝卜糕', '猪肉', 'ingredient'
  UNION ALL SELECT '萝卜糕', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 300 芋头糕：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '芋头糕' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '芋头糕', '小食', 'type'
  UNION ALL SELECT '芋头糕', '鲜', 'taste'
  UNION ALL SELECT '芋头糕', '开心', 'mood'
  UNION ALL SELECT '芋头糕', '早餐', 'meal'
  UNION ALL SELECT '芋头糕', '下午茶', 'meal'
  UNION ALL SELECT '芋头糕', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 301 萝卜牛杂：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '萝卜牛杂' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '萝卜牛杂', '小食', 'type'
  UNION ALL SELECT '萝卜牛杂', '鲜', 'taste'
  UNION ALL SELECT '萝卜牛杂', '重口', 'taste'
  UNION ALL SELECT '萝卜牛杂', '高蛋白', 'health'
  UNION ALL SELECT '萝卜牛杂', '开心', 'mood'
  UNION ALL SELECT '萝卜牛杂', '想解压', 'mood'
  UNION ALL SELECT '萝卜牛杂', '午餐', 'meal'
  UNION ALL SELECT '萝卜牛杂', '下午茶', 'meal'
  UNION ALL SELECT '萝卜牛杂', '夜宵', 'meal'
  UNION ALL SELECT '萝卜牛杂', '内脏', 'ingredient'
  UNION ALL SELECT '萝卜牛杂', '萝卜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 302 牛杂煲：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '牛杂煲' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '牛杂煲', '家常菜', 'type'
  UNION ALL SELECT '牛杂煲', '鲜', 'taste'
  UNION ALL SELECT '牛杂煲', '重口', 'taste'
  UNION ALL SELECT '牛杂煲', '高蛋白', 'health'
  UNION ALL SELECT '牛杂煲', '想犒劳自己', 'mood'
  UNION ALL SELECT '牛杂煲', '晚餐', 'meal'
  UNION ALL SELECT '牛杂煲', '夜宵', 'meal'
  UNION ALL SELECT '牛杂煲', '内脏', 'ingredient'
  UNION ALL SELECT '牛杂煲', '萝卜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 303 鱼蛋粉：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '鱼蛋粉' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '鱼蛋粉', '粉', 'type'
  UNION ALL SELECT '鱼蛋粉', '鲜', 'taste'
  UNION ALL SELECT '鱼蛋粉', '开心', 'mood'
  UNION ALL SELECT '鱼蛋粉', '午餐', 'meal'
  UNION ALL SELECT '鱼蛋粉', '晚餐', 'meal'
  UNION ALL SELECT '鱼蛋粉', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 304 牛腩云吞面：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '牛腩云吞面' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '牛腩云吞面', '面', 'type'
  UNION ALL SELECT '牛腩云吞面', '鲜', 'taste'
  UNION ALL SELECT '牛腩云吞面', '高蛋白', 'health'
  UNION ALL SELECT '牛腩云吞面', '开心', 'mood'
  UNION ALL SELECT '牛腩云吞面', '午餐', 'meal'
  UNION ALL SELECT '牛腩云吞面', '晚餐', 'meal'
  UNION ALL SELECT '牛腩云吞面', '牛羊肉', 'ingredient'
  UNION ALL SELECT '牛腩云吞面', '猪肉', 'ingredient'
  UNION ALL SELECT '牛腩云吞面', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 305 炸两肠粉：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '炸两肠粉' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '炸两肠粉', '粉', 'type'
  UNION ALL SELECT '炸两肠粉', '鲜', 'taste'
  UNION ALL SELECT '炸两肠粉', '重口', 'taste'
  UNION ALL SELECT '炸两肠粉', '油炸', 'health'
  UNION ALL SELECT '炸两肠粉', '开心', 'mood'
  UNION ALL SELECT '炸两肠粉', '早餐', 'meal'
  UNION ALL SELECT '炸两肠粉', '午餐', 'meal'
  UNION ALL SELECT '炸两肠粉', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 306 牛肉肠粉：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '牛肉肠粉' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '牛肉肠粉', '粉', 'type'
  UNION ALL SELECT '牛肉肠粉', '鲜', 'taste'
  UNION ALL SELECT '牛肉肠粉', '高蛋白', 'health'
  UNION ALL SELECT '牛肉肠粉', '开心', 'mood'
  UNION ALL SELECT '牛肉肠粉', '早餐', 'meal'
  UNION ALL SELECT '牛肉肠粉', '午餐', 'meal'
  UNION ALL SELECT '牛肉肠粉', '牛羊肉', 'ingredient'
  UNION ALL SELECT '牛肉肠粉', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 307 叉烧肠粉：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '叉烧肠粉' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '叉烧肠粉', '粉', 'type'
  UNION ALL SELECT '叉烧肠粉', '鲜', 'taste'
  UNION ALL SELECT '叉烧肠粉', '甜', 'taste'
  UNION ALL SELECT '叉烧肠粉', '高蛋白', 'health'
  UNION ALL SELECT '叉烧肠粉', '开心', 'mood'
  UNION ALL SELECT '叉烧肠粉', '早餐', 'meal'
  UNION ALL SELECT '叉烧肠粉', '午餐', 'meal'
  UNION ALL SELECT '叉烧肠粉', '猪肉', 'ingredient'
  UNION ALL SELECT '叉烧肠粉', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 308 炸鲜奶：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '炸鲜奶' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '炸鲜奶', '甜品', 'type'
  UNION ALL SELECT '炸鲜奶', '甜', 'taste'
  UNION ALL SELECT '炸鲜奶', '油炸', 'health'
  UNION ALL SELECT '炸鲜奶', '开心', 'mood'
  UNION ALL SELECT '炸鲜奶', '下午茶', 'meal'
  UNION ALL SELECT '炸鲜奶', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 309 双皮奶：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '双皮奶' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '双皮奶', '甜品', 'type'
  UNION ALL SELECT '双皮奶', '甜', 'taste'
  UNION ALL SELECT '双皮奶', '开心', 'mood'
  UNION ALL SELECT '双皮奶', '平静', 'mood'
  UNION ALL SELECT '双皮奶', '下午茶', 'meal'
  UNION ALL SELECT '双皮奶', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 310 姜撞奶：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '姜撞奶' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '姜撞奶', '甜品', 'type'
  UNION ALL SELECT '姜撞奶', '甜', 'taste'
  UNION ALL SELECT '姜撞奶', '鲜', 'taste'
  UNION ALL SELECT '姜撞奶', '开心', 'mood'
  UNION ALL SELECT '姜撞奶', '下午茶', 'meal'
  UNION ALL SELECT '姜撞奶', '牛奶', 'ingredient'
  UNION ALL SELECT '姜撞奶', '姜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 311 芒果班戟：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '芒果班戟' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '芒果班戟', '甜品', 'type'
  UNION ALL SELECT '芒果班戟', '甜', 'taste'
  UNION ALL SELECT '芒果班戟', '开心', 'mood'
  UNION ALL SELECT '芒果班戟', '下午茶', 'meal'
  UNION ALL SELECT '芒果班戟', '牛奶', 'ingredient'
  UNION ALL SELECT '芒果班戟', '鸡蛋', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 312 杨枝甘露：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '杨枝甘露' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '杨枝甘露', '甜品', 'type'
  UNION ALL SELECT '杨枝甘露', '甜', 'taste'
  UNION ALL SELECT '杨枝甘露', '开心', 'mood'
  UNION ALL SELECT '杨枝甘露', '下午茶', 'meal'
  UNION ALL SELECT '杨枝甘露', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 313 红豆沙：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '红豆沙' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '红豆沙', '甜品', 'type'
  UNION ALL SELECT '红豆沙', '甜', 'taste'
  UNION ALL SELECT '红豆沙', '开心', 'mood'
  UNION ALL SELECT '红豆沙', '疲惫', 'mood'
  UNION ALL SELECT '红豆沙', '下午茶', 'meal'
  UNION ALL SELECT '红豆沙', '夜宵', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 314 绿豆沙：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '绿豆沙' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '绿豆沙', '甜品', 'type'
  UNION ALL SELECT '绿豆沙', '甜', 'taste'
  UNION ALL SELECT '绿豆沙', '开心', 'mood'
  UNION ALL SELECT '绿豆沙', '平静', 'mood'
  UNION ALL SELECT '绿豆沙', '下午茶', 'meal'
  UNION ALL SELECT '绿豆沙', '夜宵', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 315 芝麻糊：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '芝麻糊' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '芝麻糊', '甜品', 'type'
  UNION ALL SELECT '芝麻糊', '甜', 'taste'
  UNION ALL SELECT '芝麻糊', '开心', 'mood'
  UNION ALL SELECT '芝麻糊', '早餐', 'meal'
  UNION ALL SELECT '芝麻糊', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 316 杏仁豆腐：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '杏仁豆腐' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '杏仁豆腐', '甜品', 'type'
  UNION ALL SELECT '杏仁豆腐', '清淡', 'taste'
  UNION ALL SELECT '杏仁豆腐', '甜', 'taste'
  UNION ALL SELECT '杏仁豆腐', '开心', 'mood'
  UNION ALL SELECT '杏仁豆腐', '下午茶', 'meal'
  UNION ALL SELECT '杏仁豆腐', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 317 龟苓膏：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '龟苓膏' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '龟苓膏', '甜品', 'type'
  UNION ALL SELECT '龟苓膏', '甜', 'taste'
  UNION ALL SELECT '龟苓膏', '开心', 'mood'
  UNION ALL SELECT '龟苓膏', '平静', 'mood'
  UNION ALL SELECT '龟苓膏', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 318 马蹄糕：5 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '马蹄糕' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '马蹄糕', '甜品', 'type'
  UNION ALL SELECT '马蹄糕', '甜', 'taste'
  UNION ALL SELECT '马蹄糕', '开心', 'mood'
  UNION ALL SELECT '马蹄糕', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 319 菠萝包：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '菠萝包' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '菠萝包', '饼', 'type'
  UNION ALL SELECT '菠萝包', '甜', 'taste'
  UNION ALL SELECT '菠萝包', '开心', 'mood'
  UNION ALL SELECT '菠萝包', '早餐', 'meal'
  UNION ALL SELECT '菠萝包', '下午茶', 'meal'
  UNION ALL SELECT '菠萝包', '鸡蛋', 'ingredient'
  UNION ALL SELECT '菠萝包', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 320 鸡尾包：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '鸡尾包' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '鸡尾包', '饼', 'type'
  UNION ALL SELECT '鸡尾包', '甜', 'taste'
  UNION ALL SELECT '鸡尾包', '开心', 'mood'
  UNION ALL SELECT '鸡尾包', '早餐', 'meal'
  UNION ALL SELECT '鸡尾包', '下午茶', 'meal'
  UNION ALL SELECT '鸡尾包', '牛奶', 'ingredient'
  UNION ALL SELECT '鸡尾包', '鸡蛋', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 321 叉烧酥：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '叉烧酥' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '叉烧酥', '甜品', 'type'
  UNION ALL SELECT '叉烧酥', '甜', 'taste'
  UNION ALL SELECT '叉烧酥', '鲜', 'taste'
  UNION ALL SELECT '叉烧酥', '开心', 'mood'
  UNION ALL SELECT '叉烧酥', '下午茶', 'meal'
  UNION ALL SELECT '叉烧酥', '猪肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 322 榴莲酥：5 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '榴莲酥' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '榴莲酥', '甜品', 'type'
  UNION ALL SELECT '榴莲酥', '甜', 'taste'
  UNION ALL SELECT '榴莲酥', '开心', 'mood'
  UNION ALL SELECT '榴莲酥', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 323 流沙包：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '流沙包' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '流沙包', '小食', 'type'
  UNION ALL SELECT '流沙包', '甜', 'taste'
  UNION ALL SELECT '流沙包', '开心', 'mood'
  UNION ALL SELECT '流沙包', '早餐', 'meal'
  UNION ALL SELECT '流沙包', '下午茶', 'meal'
  UNION ALL SELECT '流沙包', '鸡蛋', 'ingredient'
  UNION ALL SELECT '流沙包', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 324 奶黄包：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '奶黄包' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '奶黄包', '小食', 'type'
  UNION ALL SELECT '奶黄包', '甜', 'taste'
  UNION ALL SELECT '奶黄包', '开心', 'mood'
  UNION ALL SELECT '奶黄包', '早餐', 'meal'
  UNION ALL SELECT '奶黄包', '下午茶', 'meal'
  UNION ALL SELECT '奶黄包', '鸡蛋', 'ingredient'
  UNION ALL SELECT '奶黄包', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 325 莲蓉包：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '莲蓉包' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '莲蓉包', '小食', 'type'
  UNION ALL SELECT '莲蓉包', '甜', 'taste'
  UNION ALL SELECT '莲蓉包', '开心', 'mood'
  UNION ALL SELECT '莲蓉包', '早餐', 'meal'
  UNION ALL SELECT '莲蓉包', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 326 咸水角：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '咸水角' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '咸水角', '小食', 'type'
  UNION ALL SELECT '咸水角', '鲜', 'taste'
  UNION ALL SELECT '咸水角', '油炸', 'health'
  UNION ALL SELECT '咸水角', '开心', 'mood'
  UNION ALL SELECT '咸水角', '下午茶', 'meal'
  UNION ALL SELECT '咸水角', '猪肉', 'ingredient'
  UNION ALL SELECT '咸水角', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 327 广式春卷：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '广式春卷' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '广式春卷', '小食', 'type'
  UNION ALL SELECT '广式春卷', '鲜', 'taste'
  UNION ALL SELECT '广式春卷', '油炸', 'health'
  UNION ALL SELECT '广式春卷', '开心', 'mood'
  UNION ALL SELECT '广式春卷', '早餐', 'meal'
  UNION ALL SELECT '广式春卷', '下午茶', 'meal'
  UNION ALL SELECT '广式春卷', '猪肉', 'ingredient'
  UNION ALL SELECT '广式春卷', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 328 炸云吞：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '炸云吞' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '炸云吞', '小食', 'type'
  UNION ALL SELECT '炸云吞', '鲜', 'taste'
  UNION ALL SELECT '炸云吞', '油炸', 'health'
  UNION ALL SELECT '炸云吞', '开心', 'mood'
  UNION ALL SELECT '炸云吞', '下午茶', 'meal'
  UNION ALL SELECT '炸云吞', '夜宵', 'meal'
  UNION ALL SELECT '炸云吞', '猪肉', 'ingredient'
  UNION ALL SELECT '炸云吞', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 329 蛋散：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '蛋散' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '蛋散', '甜品', 'type'
  UNION ALL SELECT '蛋散', '甜', 'taste'
  UNION ALL SELECT '蛋散', '油炸', 'health'
  UNION ALL SELECT '蛋散', '开心', 'mood'
  UNION ALL SELECT '蛋散', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 330 鸳鸯奶茶：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '鸳鸯奶茶' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '鸳鸯奶茶', '饮品', 'type'
  UNION ALL SELECT '鸳鸯奶茶', '甜', 'taste'
  UNION ALL SELECT '鸳鸯奶茶', '开心', 'mood'
  UNION ALL SELECT '鸳鸯奶茶', '下午茶', 'meal'
  UNION ALL SELECT '鸳鸯奶茶', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 331 冻柠茶：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '冻柠茶' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '冻柠茶', '饮品', 'type'
  UNION ALL SELECT '冻柠茶', '酸甜', 'taste'
  UNION ALL SELECT '冻柠茶', '甜', 'taste'
  UNION ALL SELECT '冻柠茶', '开心', 'mood'
  UNION ALL SELECT '冻柠茶', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 332 港式奶茶：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '港式奶茶' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '港式奶茶', '饮品', 'type'
  UNION ALL SELECT '港式奶茶', '甜', 'taste'
  UNION ALL SELECT '港式奶茶', '开心', 'mood'
  UNION ALL SELECT '港式奶茶', '平静', 'mood'
  UNION ALL SELECT '港式奶茶', '早餐', 'meal'
  UNION ALL SELECT '港式奶茶', '下午茶', 'meal'
  UNION ALL SELECT '港式奶茶', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 333 咸柠七：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '咸柠七' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '咸柠七', '饮品', 'type'
  UNION ALL SELECT '咸柠七', '酸甜', 'taste'
  UNION ALL SELECT '咸柠七', '甜', 'taste'
  UNION ALL SELECT '咸柠七', '开心', 'mood'
  UNION ALL SELECT '咸柠七', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 334 红豆冰：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '红豆冰' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '红豆冰', '饮品', 'type'
  UNION ALL SELECT '红豆冰', '甜', 'taste'
  UNION ALL SELECT '红豆冰', '开心', 'mood'
  UNION ALL SELECT '红豆冰', '下午茶', 'meal'
  UNION ALL SELECT '红豆冰', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 335 菠萝油：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '菠萝油' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '菠萝油', '小食', 'type'
  UNION ALL SELECT '菠萝油', '甜', 'taste'
  UNION ALL SELECT '菠萝油', '开心', 'mood'
  UNION ALL SELECT '菠萝油', '早餐', 'meal'
  UNION ALL SELECT '菠萝油', '下午茶', 'meal'
  UNION ALL SELECT '菠萝油', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 336 碗仔翅：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '碗仔翅' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '碗仔翅', '汤', 'type'
  UNION ALL SELECT '碗仔翅', '鲜', 'taste'
  UNION ALL SELECT '碗仔翅', '重口', 'taste'
  UNION ALL SELECT '碗仔翅', '开心', 'mood'
  UNION ALL SELECT '碗仔翅', '想解压', 'mood'
  UNION ALL SELECT '碗仔翅', '下午茶', 'meal'
  UNION ALL SELECT '碗仔翅', '夜宵', 'meal'
  UNION ALL SELECT '碗仔翅', '鸡蛋', 'ingredient'
  UNION ALL SELECT '碗仔翅', '香菇', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 337 鸡蛋仔：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '鸡蛋仔' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '鸡蛋仔', '小食', 'type'
  UNION ALL SELECT '鸡蛋仔', '甜', 'taste'
  UNION ALL SELECT '鸡蛋仔', '开心', 'mood'
  UNION ALL SELECT '鸡蛋仔', '下午茶', 'meal'
  UNION ALL SELECT '鸡蛋仔', '鸡蛋', 'ingredient'
  UNION ALL SELECT '鸡蛋仔', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 338 格仔饼：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '格仔饼' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '格仔饼', '小食', 'type'
  UNION ALL SELECT '格仔饼', '甜', 'taste'
  UNION ALL SELECT '格仔饼', '开心', 'mood'
  UNION ALL SELECT '格仔饼', '下午茶', 'meal'
  UNION ALL SELECT '格仔饼', '鸡蛋', 'ingredient'
  UNION ALL SELECT '格仔饼', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 339 鱼蛋：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '鱼蛋' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '鱼蛋', '小食', 'type'
  UNION ALL SELECT '鱼蛋', '鲜', 'taste'
  UNION ALL SELECT '鱼蛋', '开心', 'mood'
  UNION ALL SELECT '鱼蛋', '下午茶', 'meal'
  UNION ALL SELECT '鱼蛋', '夜宵', 'meal'
  UNION ALL SELECT '鱼蛋', '海鲜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 340 干蒸烧卖：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '干蒸烧卖' AS dish_name, '粤式' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '干蒸烧卖', '小食', 'type'
  UNION ALL SELECT '干蒸烧卖', '鲜', 'taste'
  UNION ALL SELECT '干蒸烧卖', '高蛋白', 'health'
  UNION ALL SELECT '干蒸烧卖', '开心', 'mood'
  UNION ALL SELECT '干蒸烧卖', '早餐', 'meal'
  UNION ALL SELECT '干蒸烧卖', '午餐', 'meal'
  UNION ALL SELECT '干蒸烧卖', '猪肉', 'ingredient'
  UNION ALL SELECT '干蒸烧卖', '海鲜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 341 油焖春笋：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '油焖春笋' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '油焖春笋', '家常菜', 'type'
  UNION ALL SELECT '油焖春笋', '鲜', 'taste'
  UNION ALL SELECT '油焖春笋', '甜', 'taste'
  UNION ALL SELECT '油焖春笋', '蔬菜', 'health'
  UNION ALL SELECT '油焖春笋', '平静', 'mood'
  UNION ALL SELECT '油焖春笋', '午餐', 'meal'
  UNION ALL SELECT '油焖春笋', '晚餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 342 油焖大虾：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '油焖大虾' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '油焖大虾', '家常菜', 'type'
  UNION ALL SELECT '油焖大虾', '鲜', 'taste'
  UNION ALL SELECT '油焖大虾', '甜', 'taste'
  UNION ALL SELECT '油焖大虾', '高蛋白', 'health'
  UNION ALL SELECT '油焖大虾', '开心', 'mood'
  UNION ALL SELECT '油焖大虾', '想犒劳自己', 'mood'
  UNION ALL SELECT '油焖大虾', '午餐', 'meal'
  UNION ALL SELECT '油焖大虾', '晚餐', 'meal'
  UNION ALL SELECT '油焖大虾', '海鲜', 'ingredient'
  UNION ALL SELECT '油焖大虾', '葱', 'ingredient'
  UNION ALL SELECT '油焖大虾', '姜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 343 响油鳝糊：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '响油鳝糊' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '响油鳝糊', '家常菜', 'type'
  UNION ALL SELECT '响油鳝糊', '鲜', 'taste'
  UNION ALL SELECT '响油鳝糊', '重口', 'taste'
  UNION ALL SELECT '响油鳝糊', '高蛋白', 'health'
  UNION ALL SELECT '响油鳝糊', '想犒劳自己', 'mood'
  UNION ALL SELECT '响油鳝糊', '午餐', 'meal'
  UNION ALL SELECT '响油鳝糊', '晚餐', 'meal'
  UNION ALL SELECT '响油鳝糊', '海鲜', 'ingredient'
  UNION ALL SELECT '响油鳝糊', '蒜', 'ingredient'
  UNION ALL SELECT '响油鳝糊', '姜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 344 清炒虾仁：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '清炒虾仁' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '清炒虾仁', '家常菜', 'type'
  UNION ALL SELECT '清炒虾仁', '清淡', 'taste'
  UNION ALL SELECT '清炒虾仁', '鲜', 'taste'
  UNION ALL SELECT '清炒虾仁', '高蛋白', 'health'
  UNION ALL SELECT '清炒虾仁', '平静', 'mood'
  UNION ALL SELECT '清炒虾仁', '没胃口', 'mood'
  UNION ALL SELECT '清炒虾仁', '午餐', 'meal'
  UNION ALL SELECT '清炒虾仁', '晚餐', 'meal'
  UNION ALL SELECT '清炒虾仁', '海鲜', 'ingredient'
  UNION ALL SELECT '清炒虾仁', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 345 虾仁豆腐：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '虾仁豆腐' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '虾仁豆腐', '家常菜', 'type'
  UNION ALL SELECT '虾仁豆腐', '清淡', 'taste'
  UNION ALL SELECT '虾仁豆腐', '鲜', 'taste'
  UNION ALL SELECT '虾仁豆腐', '高蛋白', 'health'
  UNION ALL SELECT '虾仁豆腐', '平静', 'mood'
  UNION ALL SELECT '虾仁豆腐', '午餐', 'meal'
  UNION ALL SELECT '虾仁豆腐', '晚餐', 'meal'
  UNION ALL SELECT '虾仁豆腐', '海鲜', 'ingredient'
  UNION ALL SELECT '虾仁豆腐', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 346 蟹黄豆腐：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '蟹黄豆腐' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '蟹黄豆腐', '家常菜', 'type'
  UNION ALL SELECT '蟹黄豆腐', '鲜', 'taste'
  UNION ALL SELECT '蟹黄豆腐', '高蛋白', 'health'
  UNION ALL SELECT '蟹黄豆腐', '想犒劳自己', 'mood'
  UNION ALL SELECT '蟹黄豆腐', '午餐', 'meal'
  UNION ALL SELECT '蟹黄豆腐', '晚餐', 'meal'
  UNION ALL SELECT '蟹黄豆腐', '海鲜', 'ingredient'
  UNION ALL SELECT '蟹黄豆腐', '葱', 'ingredient'
  UNION ALL SELECT '蟹黄豆腐', '姜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 347 砂锅鱼头：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '砂锅鱼头' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '砂锅鱼头', '家常菜', 'type'
  UNION ALL SELECT '砂锅鱼头', '鲜', 'taste'
  UNION ALL SELECT '砂锅鱼头', '清淡', 'taste'
  UNION ALL SELECT '砂锅鱼头', '高蛋白', 'health'
  UNION ALL SELECT '砂锅鱼头', '想犒劳自己', 'mood'
  UNION ALL SELECT '砂锅鱼头', '午餐', 'meal'
  UNION ALL SELECT '砂锅鱼头', '晚餐', 'meal'
  UNION ALL SELECT '砂锅鱼头', '海鲜', 'ingredient'
  UNION ALL SELECT '砂锅鱼头', '姜', 'ingredient'
  UNION ALL SELECT '砂锅鱼头', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 348 红烧甩水：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '红烧甩水' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '红烧甩水', '家常菜', 'type'
  UNION ALL SELECT '红烧甩水', '鲜', 'taste'
  UNION ALL SELECT '红烧甩水', '重口', 'taste'
  UNION ALL SELECT '红烧甩水', '高蛋白', 'health'
  UNION ALL SELECT '红烧甩水', '开心', 'mood'
  UNION ALL SELECT '红烧甩水', '午餐', 'meal'
  UNION ALL SELECT '红烧甩水', '晚餐', 'meal'
  UNION ALL SELECT '红烧甩水', '海鲜', 'ingredient'
  UNION ALL SELECT '红烧甩水', '姜', 'ingredient'
  UNION ALL SELECT '红烧甩水', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 349 红烧肚档：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '红烧肚档' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '红烧肚档', '家常菜', 'type'
  UNION ALL SELECT '红烧肚档', '鲜', 'taste'
  UNION ALL SELECT '红烧肚档', '重口', 'taste'
  UNION ALL SELECT '红烧肚档', '高蛋白', 'health'
  UNION ALL SELECT '红烧肚档', '开心', 'mood'
  UNION ALL SELECT '红烧肚档', '午餐', 'meal'
  UNION ALL SELECT '红烧肚档', '晚餐', 'meal'
  UNION ALL SELECT '红烧肚档', '海鲜', 'ingredient'
  UNION ALL SELECT '红烧肚档', '姜', 'ingredient'
  UNION ALL SELECT '红烧肚档', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 350 腌笃鲜：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '腌笃鲜' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '腌笃鲜', '汤', 'type'
  UNION ALL SELECT '腌笃鲜', '清淡', 'taste'
  UNION ALL SELECT '腌笃鲜', '鲜', 'taste'
  UNION ALL SELECT '腌笃鲜', '高蛋白', 'health'
  UNION ALL SELECT '腌笃鲜', '想犒劳自己', 'mood'
  UNION ALL SELECT '腌笃鲜', '午餐', 'meal'
  UNION ALL SELECT '腌笃鲜', '晚餐', 'meal'
  UNION ALL SELECT '腌笃鲜', '猪肉', 'ingredient'
  UNION ALL SELECT '腌笃鲜', '萝卜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 351 笋干老鸭煲：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '笋干老鸭煲' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '笋干老鸭煲', '汤', 'type'
  UNION ALL SELECT '笋干老鸭煲', '清淡', 'taste'
  UNION ALL SELECT '笋干老鸭煲', '鲜', 'taste'
  UNION ALL SELECT '笋干老鸭煲', '高蛋白', 'health'
  UNION ALL SELECT '笋干老鸭煲', '想犒劳自己', 'mood'
  UNION ALL SELECT '笋干老鸭煲', '疲惫', 'mood'
  UNION ALL SELECT '笋干老鸭煲', '午餐', 'meal'
  UNION ALL SELECT '笋干老鸭煲', '晚餐', 'meal'
  UNION ALL SELECT '笋干老鸭煲', '姜', 'ingredient'
  UNION ALL SELECT '笋干老鸭煲', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 352 清炖鸡汤：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '清炖鸡汤' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '清炖鸡汤', '汤', 'type'
  UNION ALL SELECT '清炖鸡汤', '清淡', 'taste'
  UNION ALL SELECT '清炖鸡汤', '鲜', 'taste'
  UNION ALL SELECT '清炖鸡汤', '高蛋白', 'health'
  UNION ALL SELECT '清炖鸡汤', '平静', 'mood'
  UNION ALL SELECT '清炖鸡汤', '疲惫', 'mood'
  UNION ALL SELECT '清炖鸡汤', '午餐', 'meal'
  UNION ALL SELECT '清炖鸡汤', '晚餐', 'meal'
  UNION ALL SELECT '清炖鸡汤', '姜', 'ingredient'
  UNION ALL SELECT '清炖鸡汤', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 353 东坡肘子：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '东坡肘子' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '东坡肘子', '家常菜', 'type'
  UNION ALL SELECT '东坡肘子', '重口', 'taste'
  UNION ALL SELECT '东坡肘子', '鲜', 'taste'
  UNION ALL SELECT '东坡肘子', '高蛋白', 'health'
  UNION ALL SELECT '东坡肘子', '想犒劳自己', 'mood'
  UNION ALL SELECT '东坡肘子', '午餐', 'meal'
  UNION ALL SELECT '东坡肘子', '晚餐', 'meal'
  UNION ALL SELECT '东坡肘子', '猪肉', 'ingredient'
  UNION ALL SELECT '东坡肘子', '姜', 'ingredient'
  UNION ALL SELECT '东坡肘子', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 354 无锡排骨：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '无锡排骨' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '无锡排骨', '家常菜', 'type'
  UNION ALL SELECT '无锡排骨', '甜', 'taste'
  UNION ALL SELECT '无锡排骨', '重口', 'taste'
  UNION ALL SELECT '无锡排骨', '高蛋白', 'health'
  UNION ALL SELECT '无锡排骨', '开心', 'mood'
  UNION ALL SELECT '无锡排骨', '想犒劳自己', 'mood'
  UNION ALL SELECT '无锡排骨', '午餐', 'meal'
  UNION ALL SELECT '无锡排骨', '晚餐', 'meal'
  UNION ALL SELECT '无锡排骨', '猪肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 355 酱排骨：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '酱排骨' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '酱排骨', '家常菜', 'type'
  UNION ALL SELECT '酱排骨', '甜', 'taste'
  UNION ALL SELECT '酱排骨', '重口', 'taste'
  UNION ALL SELECT '酱排骨', '高蛋白', 'health'
  UNION ALL SELECT '酱排骨', '开心', 'mood'
  UNION ALL SELECT '酱排骨', '午餐', 'meal'
  UNION ALL SELECT '酱排骨', '晚餐', 'meal'
  UNION ALL SELECT '酱排骨', '猪肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 356 糖醋小排：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '糖醋小排' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '糖醋小排', '家常菜', 'type'
  UNION ALL SELECT '糖醋小排', '酸甜', 'taste'
  UNION ALL SELECT '糖醋小排', '鲜', 'taste'
  UNION ALL SELECT '糖醋小排', '高蛋白', 'health'
  UNION ALL SELECT '糖醋小排', '油炸', 'health'
  UNION ALL SELECT '糖醋小排', '开心', 'mood'
  UNION ALL SELECT '糖醋小排', '午餐', 'meal'
  UNION ALL SELECT '糖醋小排', '晚餐', 'meal'
  UNION ALL SELECT '糖醋小排', '猪肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 357 糖醋里脊：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '糖醋里脊' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '糖醋里脊', '家常菜', 'type'
  UNION ALL SELECT '糖醋里脊', '酸甜', 'taste'
  UNION ALL SELECT '糖醋里脊', '鲜', 'taste'
  UNION ALL SELECT '糖醋里脊', '高蛋白', 'health'
  UNION ALL SELECT '糖醋里脊', '油炸', 'health'
  UNION ALL SELECT '糖醋里脊', '开心', 'mood'
  UNION ALL SELECT '糖醋里脊', '没胃口', 'mood'
  UNION ALL SELECT '糖醋里脊', '午餐', 'meal'
  UNION ALL SELECT '糖醋里脊', '晚餐', 'meal'
  UNION ALL SELECT '糖醋里脊', '猪肉', 'ingredient'
  UNION ALL SELECT '糖醋里脊', '鸡蛋', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 358 苏式焖肉：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '苏式焖肉' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '苏式焖肉', '家常菜', 'type'
  UNION ALL SELECT '苏式焖肉', '鲜', 'taste'
  UNION ALL SELECT '苏式焖肉', '重口', 'taste'
  UNION ALL SELECT '苏式焖肉', '高蛋白', 'health'
  UNION ALL SELECT '苏式焖肉', '开心', 'mood'
  UNION ALL SELECT '苏式焖肉', '午餐', 'meal'
  UNION ALL SELECT '苏式焖肉', '晚餐', 'meal'
  UNION ALL SELECT '苏式焖肉', '猪肉', 'ingredient'
  UNION ALL SELECT '苏式焖肉', '姜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 359 酒香草头：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '酒香草头' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '酒香草头', '家常菜', 'type'
  UNION ALL SELECT '酒香草头', '清淡', 'taste'
  UNION ALL SELECT '酒香草头', '鲜', 'taste'
  UNION ALL SELECT '酒香草头', '蔬菜', 'health'
  UNION ALL SELECT '酒香草头', '平静', 'mood'
  UNION ALL SELECT '酒香草头', '午餐', 'meal'
  UNION ALL SELECT '酒香草头', '晚餐', 'meal'
  UNION ALL SELECT '酒香草头', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 360 莼菜银鱼羹：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '莼菜银鱼羹' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '莼菜银鱼羹', '汤', 'type'
  UNION ALL SELECT '莼菜银鱼羹', '清淡', 'taste'
  UNION ALL SELECT '莼菜银鱼羹', '鲜', 'taste'
  UNION ALL SELECT '莼菜银鱼羹', '高蛋白', 'health'
  UNION ALL SELECT '莼菜银鱼羹', '平静', 'mood'
  UNION ALL SELECT '莼菜银鱼羹', '没胃口', 'mood'
  UNION ALL SELECT '莼菜银鱼羹', '午餐', 'meal'
  UNION ALL SELECT '莼菜银鱼羹', '晚餐', 'meal'
  UNION ALL SELECT '莼菜银鱼羹', '海鲜', 'ingredient'
  UNION ALL SELECT '莼菜银鱼羹', '鸡蛋', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 361 荷叶粉蒸肉：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '荷叶粉蒸肉' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '荷叶粉蒸肉', '家常菜', 'type'
  UNION ALL SELECT '荷叶粉蒸肉', '重口', 'taste'
  UNION ALL SELECT '荷叶粉蒸肉', '鲜', 'taste'
  UNION ALL SELECT '荷叶粉蒸肉', '高蛋白', 'health'
  UNION ALL SELECT '荷叶粉蒸肉', '开心', 'mood'
  UNION ALL SELECT '荷叶粉蒸肉', '想犒劳自己', 'mood'
  UNION ALL SELECT '荷叶粉蒸肉', '午餐', 'meal'
  UNION ALL SELECT '荷叶粉蒸肉', '晚餐', 'meal'
  UNION ALL SELECT '荷叶粉蒸肉', '猪肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 362 霉干菜烧肉：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '霉干菜烧肉' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '霉干菜烧肉', '家常菜', 'type'
  UNION ALL SELECT '霉干菜烧肉', '重口', 'taste'
  UNION ALL SELECT '霉干菜烧肉', '鲜', 'taste'
  UNION ALL SELECT '霉干菜烧肉', '高蛋白', 'health'
  UNION ALL SELECT '霉干菜烧肉', '想犒劳自己', 'mood'
  UNION ALL SELECT '霉干菜烧肉', '午餐', 'meal'
  UNION ALL SELECT '霉干菜烧肉', '晚餐', 'meal'
  UNION ALL SELECT '霉干菜烧肉', '猪肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 363 茭白炒肉丝：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '茭白炒肉丝' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '茭白炒肉丝', '家常菜', 'type'
  UNION ALL SELECT '茭白炒肉丝', '清淡', 'taste'
  UNION ALL SELECT '茭白炒肉丝', '鲜', 'taste'
  UNION ALL SELECT '茭白炒肉丝', '开心', 'mood'
  UNION ALL SELECT '茭白炒肉丝', '午餐', 'meal'
  UNION ALL SELECT '茭白炒肉丝', '晚餐', 'meal'
  UNION ALL SELECT '茭白炒肉丝', '猪肉', 'ingredient'
  UNION ALL SELECT '茭白炒肉丝', '青椒', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 364 油面筋塞肉：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '油面筋塞肉' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '油面筋塞肉', '家常菜', 'type'
  UNION ALL SELECT '油面筋塞肉', '鲜', 'taste'
  UNION ALL SELECT '油面筋塞肉', '重口', 'taste'
  UNION ALL SELECT '油面筋塞肉', '高蛋白', 'health'
  UNION ALL SELECT '油面筋塞肉', '开心', 'mood'
  UNION ALL SELECT '油面筋塞肉', '午餐', 'meal'
  UNION ALL SELECT '油面筋塞肉', '晚餐', 'meal'
  UNION ALL SELECT '油面筋塞肉', '猪肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 365 百叶包肉：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '百叶包肉' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '百叶包肉', '家常菜', 'type'
  UNION ALL SELECT '百叶包肉', '鲜', 'taste'
  UNION ALL SELECT '百叶包肉', '高蛋白', 'health'
  UNION ALL SELECT '百叶包肉', '开心', 'mood'
  UNION ALL SELECT '百叶包肉', '午餐', 'meal'
  UNION ALL SELECT '百叶包肉', '晚餐', 'meal'
  UNION ALL SELECT '百叶包肉', '猪肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 366 油豆腐烧肉：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '油豆腐烧肉' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '油豆腐烧肉', '家常菜', 'type'
  UNION ALL SELECT '油豆腐烧肉', '鲜', 'taste'
  UNION ALL SELECT '油豆腐烧肉', '重口', 'taste'
  UNION ALL SELECT '油豆腐烧肉', '高蛋白', 'health'
  UNION ALL SELECT '油豆腐烧肉', '开心', 'mood'
  UNION ALL SELECT '油豆腐烧肉', '午餐', 'meal'
  UNION ALL SELECT '油豆腐烧肉', '晚餐', 'meal'
  UNION ALL SELECT '油豆腐烧肉', '猪肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 367 素鸡：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '素鸡' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '素鸡', '凉菜', 'type'
  UNION ALL SELECT '素鸡', '鲜', 'taste'
  UNION ALL SELECT '素鸡', '甜', 'taste'
  UNION ALL SELECT '素鸡', '高蛋白', 'health'
  UNION ALL SELECT '素鸡', '开心', 'mood'
  UNION ALL SELECT '素鸡', '午餐', 'meal'
  UNION ALL SELECT '素鸡', '晚餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 368 四喜烤麸：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '四喜烤麸' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '四喜烤麸', '凉菜', 'type'
  UNION ALL SELECT '四喜烤麸', '甜', 'taste'
  UNION ALL SELECT '四喜烤麸', '鲜', 'taste'
  UNION ALL SELECT '四喜烤麸', '高蛋白', 'health'
  UNION ALL SELECT '四喜烤麸', '开心', 'mood'
  UNION ALL SELECT '四喜烤麸', '午餐', 'meal'
  UNION ALL SELECT '四喜烤麸', '晚餐', 'meal'
  UNION ALL SELECT '四喜烤麸', '花生', 'ingredient'
  UNION ALL SELECT '四喜烤麸', '香菇', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 369 醉鸡：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '醉鸡' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '醉鸡', '凉菜', 'type'
  UNION ALL SELECT '醉鸡', '鲜', 'taste'
  UNION ALL SELECT '醉鸡', '清淡', 'taste'
  UNION ALL SELECT '醉鸡', '高蛋白', 'health'
  UNION ALL SELECT '醉鸡', '开心', 'mood'
  UNION ALL SELECT '醉鸡', '午餐', 'meal'
  UNION ALL SELECT '醉鸡', '晚餐', 'meal'
  UNION ALL SELECT '醉鸡', '姜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 370 醉蟹：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '醉蟹' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '醉蟹', '凉菜', 'type'
  UNION ALL SELECT '醉蟹', '鲜', 'taste'
  UNION ALL SELECT '醉蟹', '高蛋白', 'health'
  UNION ALL SELECT '醉蟹', '开心', 'mood'
  UNION ALL SELECT '醉蟹', '午餐', 'meal'
  UNION ALL SELECT '醉蟹', '晚餐', 'meal'
  UNION ALL SELECT '醉蟹', '海鲜', 'ingredient'
  UNION ALL SELECT '醉蟹', '姜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 371 酱鸭：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '酱鸭' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '酱鸭', '凉菜', 'type'
  UNION ALL SELECT '酱鸭', '甜', 'taste'
  UNION ALL SELECT '酱鸭', '重口', 'taste'
  UNION ALL SELECT '酱鸭', '高蛋白', 'health'
  UNION ALL SELECT '酱鸭', '开心', 'mood'
  UNION ALL SELECT '酱鸭', '午餐', 'meal'
  UNION ALL SELECT '酱鸭', '晚餐', 'meal'
  UNION ALL SELECT '酱鸭', '姜', 'ingredient'
  UNION ALL SELECT '酱鸭', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 372 糟卤毛豆：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '糟卤毛豆' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '糟卤毛豆', '凉菜', 'type'
  UNION ALL SELECT '糟卤毛豆', '清淡', 'taste'
  UNION ALL SELECT '糟卤毛豆', '鲜', 'taste'
  UNION ALL SELECT '糟卤毛豆', '蔬菜', 'health'
  UNION ALL SELECT '糟卤毛豆', '开心', 'mood'
  UNION ALL SELECT '糟卤毛豆', '下午茶', 'meal'
  UNION ALL SELECT '糟卤毛豆', '夜宵', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 373 西湖牛肉羹：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '西湖牛肉羹' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '西湖牛肉羹', '汤', 'type'
  UNION ALL SELECT '西湖牛肉羹', '清淡', 'taste'
  UNION ALL SELECT '西湖牛肉羹', '鲜', 'taste'
  UNION ALL SELECT '西湖牛肉羹', '高蛋白', 'health'
  UNION ALL SELECT '西湖牛肉羹', '平静', 'mood'
  UNION ALL SELECT '西湖牛肉羹', '疲惫', 'mood'
  UNION ALL SELECT '西湖牛肉羹', '午餐', 'meal'
  UNION ALL SELECT '西湖牛肉羹', '晚餐', 'meal'
  UNION ALL SELECT '西湖牛肉羹', '牛羊肉', 'ingredient'
  UNION ALL SELECT '西湖牛肉羹', '鸡蛋', 'ingredient'
  UNION ALL SELECT '西湖牛肉羹', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 374 宋嫂鱼羹：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '宋嫂鱼羹' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '宋嫂鱼羹', '汤', 'type'
  UNION ALL SELECT '宋嫂鱼羹', '酸甜', 'taste'
  UNION ALL SELECT '宋嫂鱼羹', '鲜', 'taste'
  UNION ALL SELECT '宋嫂鱼羹', '高蛋白', 'health'
  UNION ALL SELECT '宋嫂鱼羹', '开心', 'mood'
  UNION ALL SELECT '宋嫂鱼羹', '疲惫', 'mood'
  UNION ALL SELECT '宋嫂鱼羹', '午餐', 'meal'
  UNION ALL SELECT '宋嫂鱼羹', '晚餐', 'meal'
  UNION ALL SELECT '宋嫂鱼羹', '海鲜', 'ingredient'
  UNION ALL SELECT '宋嫂鱼羹', '鸡蛋', 'ingredient'
  UNION ALL SELECT '宋嫂鱼羹', '姜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 375 荠菜豆腐羹：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '荠菜豆腐羹' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '荠菜豆腐羹', '汤', 'type'
  UNION ALL SELECT '荠菜豆腐羹', '清淡', 'taste'
  UNION ALL SELECT '荠菜豆腐羹', '鲜', 'taste'
  UNION ALL SELECT '荠菜豆腐羹', '蔬菜', 'health'
  UNION ALL SELECT '荠菜豆腐羹', '平静', 'mood'
  UNION ALL SELECT '荠菜豆腐羹', '没胃口', 'mood'
  UNION ALL SELECT '荠菜豆腐羹', '午餐', 'meal'
  UNION ALL SELECT '荠菜豆腐羹', '晚餐', 'meal'
  UNION ALL SELECT '荠菜豆腐羹', '香菇', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 376 苏式汤面：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '苏式汤面' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '苏式汤面', '面', 'type'
  UNION ALL SELECT '苏式汤面', '清淡', 'taste'
  UNION ALL SELECT '苏式汤面', '鲜', 'taste'
  UNION ALL SELECT '苏式汤面', '高蛋白', 'health'
  UNION ALL SELECT '苏式汤面', '平静', 'mood'
  UNION ALL SELECT '苏式汤面', '早餐', 'meal'
  UNION ALL SELECT '苏式汤面', '午餐', 'meal'
  UNION ALL SELECT '苏式汤面', '猪肉', 'ingredient'
  UNION ALL SELECT '苏式汤面', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 377 焖肉面：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '焖肉面' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '焖肉面', '面', 'type'
  UNION ALL SELECT '焖肉面', '鲜', 'taste'
  UNION ALL SELECT '焖肉面', '重口', 'taste'
  UNION ALL SELECT '焖肉面', '高蛋白', 'health'
  UNION ALL SELECT '焖肉面', '开心', 'mood'
  UNION ALL SELECT '焖肉面', '早餐', 'meal'
  UNION ALL SELECT '焖肉面', '午餐', 'meal'
  UNION ALL SELECT '焖肉面', '猪肉', 'ingredient'
  UNION ALL SELECT '焖肉面', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 378 爆鱼面：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '爆鱼面' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '爆鱼面', '面', 'type'
  UNION ALL SELECT '爆鱼面', '鲜', 'taste'
  UNION ALL SELECT '爆鱼面', '甜', 'taste'
  UNION ALL SELECT '爆鱼面', '高蛋白', 'health'
  UNION ALL SELECT '爆鱼面', '开心', 'mood'
  UNION ALL SELECT '爆鱼面', '早餐', 'meal'
  UNION ALL SELECT '爆鱼面', '午餐', 'meal'
  UNION ALL SELECT '爆鱼面', '海鲜', 'ingredient'
  UNION ALL SELECT '爆鱼面', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 379 大排面：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '大排面' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '大排面', '面', 'type'
  UNION ALL SELECT '大排面', '鲜', 'taste'
  UNION ALL SELECT '大排面', '重口', 'taste'
  UNION ALL SELECT '大排面', '高蛋白', 'health'
  UNION ALL SELECT '大排面', '开心', 'mood'
  UNION ALL SELECT '大排面', '早餐', 'meal'
  UNION ALL SELECT '大排面', '午餐', 'meal'
  UNION ALL SELECT '大排面', '猪肉', 'ingredient'
  UNION ALL SELECT '大排面', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 380 虾爆鳝面：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '虾爆鳝面' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '虾爆鳝面', '面', 'type'
  UNION ALL SELECT '虾爆鳝面', '鲜', 'taste'
  UNION ALL SELECT '虾爆鳝面', '重口', 'taste'
  UNION ALL SELECT '虾爆鳝面', '高蛋白', 'health'
  UNION ALL SELECT '虾爆鳝面', '想犒劳自己', 'mood'
  UNION ALL SELECT '虾爆鳝面', '午餐', 'meal'
  UNION ALL SELECT '虾爆鳝面', '晚餐', 'meal'
  UNION ALL SELECT '虾爆鳝面', '海鲜', 'ingredient'
  UNION ALL SELECT '虾爆鳝面', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 381 腰花面：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '腰花面' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '腰花面', '面', 'type'
  UNION ALL SELECT '腰花面', '鲜', 'taste'
  UNION ALL SELECT '腰花面', '重口', 'taste'
  UNION ALL SELECT '腰花面', '高蛋白', 'health'
  UNION ALL SELECT '腰花面', '开心', 'mood'
  UNION ALL SELECT '腰花面', '早餐', 'meal'
  UNION ALL SELECT '腰花面', '午餐', 'meal'
  UNION ALL SELECT '腰花面', '内脏', 'ingredient'
  UNION ALL SELECT '腰花面', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 382 小馄饨：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '小馄饨' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '小馄饨', '小食', 'type'
  UNION ALL SELECT '小馄饨', '清淡', 'taste'
  UNION ALL SELECT '小馄饨', '鲜', 'taste'
  UNION ALL SELECT '小馄饨', '高蛋白', 'health'
  UNION ALL SELECT '小馄饨', '平静', 'mood'
  UNION ALL SELECT '小馄饨', '早餐', 'meal'
  UNION ALL SELECT '小馄饨', '午餐', 'meal'
  UNION ALL SELECT '小馄饨', '夜宵', 'meal'
  UNION ALL SELECT '小馄饨', '猪肉', 'ingredient'
  UNION ALL SELECT '小馄饨', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 383 菜肉大馄饨：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '菜肉大馄饨' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '菜肉大馄饨', '小食', 'type'
  UNION ALL SELECT '菜肉大馄饨', '清淡', 'taste'
  UNION ALL SELECT '菜肉大馄饨', '鲜', 'taste'
  UNION ALL SELECT '菜肉大馄饨', '高蛋白', 'health'
  UNION ALL SELECT '菜肉大馄饨', '平静', 'mood'
  UNION ALL SELECT '菜肉大馄饨', '早餐', 'meal'
  UNION ALL SELECT '菜肉大馄饨', '午餐', 'meal'
  UNION ALL SELECT '菜肉大馄饨', '猪肉', 'ingredient'
  UNION ALL SELECT '菜肉大馄饨', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 384 蟹粉拌面：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '蟹粉拌面' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '蟹粉拌面', '面', 'type'
  UNION ALL SELECT '蟹粉拌面', '鲜', 'taste'
  UNION ALL SELECT '蟹粉拌面', '高蛋白', 'health'
  UNION ALL SELECT '蟹粉拌面', '想犒劳自己', 'mood'
  UNION ALL SELECT '蟹粉拌面', '午餐', 'meal'
  UNION ALL SELECT '蟹粉拌面', '晚餐', 'meal'
  UNION ALL SELECT '蟹粉拌面', '海鲜', 'ingredient'
  UNION ALL SELECT '蟹粉拌面', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 385 三虾面：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '三虾面' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '三虾面', '面', 'type'
  UNION ALL SELECT '三虾面', '鲜', 'taste'
  UNION ALL SELECT '三虾面', '高蛋白', 'health'
  UNION ALL SELECT '三虾面', '想犒劳自己', 'mood'
  UNION ALL SELECT '三虾面', '午餐', 'meal'
  UNION ALL SELECT '三虾面', '晚餐', 'meal'
  UNION ALL SELECT '三虾面', '海鲜', 'ingredient'
  UNION ALL SELECT '三虾面', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 386 奥灶面：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '奥灶面' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '奥灶面', '面', 'type'
  UNION ALL SELECT '奥灶面', '鲜', 'taste'
  UNION ALL SELECT '奥灶面', '清淡', 'taste'
  UNION ALL SELECT '奥灶面', '高蛋白', 'health'
  UNION ALL SELECT '奥灶面', '开心', 'mood'
  UNION ALL SELECT '奥灶面', '早餐', 'meal'
  UNION ALL SELECT '奥灶面', '午餐', 'meal'
  UNION ALL SELECT '奥灶面', '猪肉', 'ingredient'
  UNION ALL SELECT '奥灶面', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 387 无锡小笼包：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '无锡小笼包' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '无锡小笼包', '小食', 'type'
  UNION ALL SELECT '无锡小笼包', '甜', 'taste'
  UNION ALL SELECT '无锡小笼包', '鲜', 'taste'
  UNION ALL SELECT '无锡小笼包', '高蛋白', 'health'
  UNION ALL SELECT '无锡小笼包', '开心', 'mood'
  UNION ALL SELECT '无锡小笼包', '早餐', 'meal'
  UNION ALL SELECT '无锡小笼包', '午餐', 'meal'
  UNION ALL SELECT '无锡小笼包', '猪肉', 'ingredient'
  UNION ALL SELECT '无锡小笼包', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 388 蟹黄汤包：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '蟹黄汤包' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '蟹黄汤包', '小食', 'type'
  UNION ALL SELECT '蟹黄汤包', '鲜', 'taste'
  UNION ALL SELECT '蟹黄汤包', '高蛋白', 'health'
  UNION ALL SELECT '蟹黄汤包', '想犒劳自己', 'mood'
  UNION ALL SELECT '蟹黄汤包', '早餐', 'meal'
  UNION ALL SELECT '蟹黄汤包', '午餐', 'meal'
  UNION ALL SELECT '蟹黄汤包', '海鲜', 'ingredient'
  UNION ALL SELECT '蟹黄汤包', '猪肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 389 灌汤包：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '灌汤包' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '灌汤包', '小食', 'type'
  UNION ALL SELECT '灌汤包', '鲜', 'taste'
  UNION ALL SELECT '灌汤包', '高蛋白', 'health'
  UNION ALL SELECT '灌汤包', '开心', 'mood'
  UNION ALL SELECT '灌汤包', '早餐', 'meal'
  UNION ALL SELECT '灌汤包', '午餐', 'meal'
  UNION ALL SELECT '灌汤包', '猪肉', 'ingredient'
  UNION ALL SELECT '灌汤包', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 390 苏式绿豆汤：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '苏式绿豆汤' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '苏式绿豆汤', '饮品', 'type'
  UNION ALL SELECT '苏式绿豆汤', '甜', 'taste'
  UNION ALL SELECT '苏式绿豆汤', '清淡', 'taste'
  UNION ALL SELECT '苏式绿豆汤', '开心', 'mood'
  UNION ALL SELECT '苏式绿豆汤', '平静', 'mood'
  UNION ALL SELECT '苏式绿豆汤', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 391 桂花糖藕：5 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '桂花糖藕' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '桂花糖藕', '甜品', 'type'
  UNION ALL SELECT '桂花糖藕', '甜', 'taste'
  UNION ALL SELECT '桂花糖藕', '开心', 'mood'
  UNION ALL SELECT '桂花糖藕', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 392 桂花糖芋苗：5 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '桂花糖芋苗' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '桂花糖芋苗', '甜品', 'type'
  UNION ALL SELECT '桂花糖芋苗', '甜', 'taste'
  UNION ALL SELECT '桂花糖芋苗', '开心', 'mood'
  UNION ALL SELECT '桂花糖芋苗', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 393 赤豆元宵：5 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '赤豆元宵' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '赤豆元宵', '甜品', 'type'
  UNION ALL SELECT '赤豆元宵', '甜', 'taste'
  UNION ALL SELECT '赤豆元宵', '开心', 'mood'
  UNION ALL SELECT '赤豆元宵', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 394 酒酿饼：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '酒酿饼' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '酒酿饼', '饼', 'type'
  UNION ALL SELECT '酒酿饼', '甜', 'taste'
  UNION ALL SELECT '酒酿饼', '开心', 'mood'
  UNION ALL SELECT '酒酿饼', '早餐', 'meal'
  UNION ALL SELECT '酒酿饼', '下午茶', 'meal'
  UNION ALL SELECT '酒酿饼', '鸡蛋', 'ingredient'
  UNION ALL SELECT '酒酿饼', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 395 梅花糕：5 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '梅花糕' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '梅花糕', '甜品', 'type'
  UNION ALL SELECT '梅花糕', '甜', 'taste'
  UNION ALL SELECT '梅花糕', '开心', 'mood'
  UNION ALL SELECT '梅花糕', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 396 海棠糕：5 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '海棠糕' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '海棠糕', '甜品', 'type'
  UNION ALL SELECT '海棠糕', '甜', 'taste'
  UNION ALL SELECT '海棠糕', '开心', 'mood'
  UNION ALL SELECT '海棠糕', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 397 定胜糕：5 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '定胜糕' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '定胜糕', '甜品', 'type'
  UNION ALL SELECT '定胜糕', '甜', 'taste'
  UNION ALL SELECT '定胜糕', '开心', 'mood'
  UNION ALL SELECT '定胜糕', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 398 青团：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '青团' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '青团', '甜品', 'type'
  UNION ALL SELECT '青团', '甜', 'taste'
  UNION ALL SELECT '青团', '开心', 'mood'
  UNION ALL SELECT '青团', '早餐', 'meal'
  UNION ALL SELECT '青团', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 399 条头糕：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '条头糕' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '条头糕', '甜品', 'type'
  UNION ALL SELECT '条头糕', '甜', 'taste'
  UNION ALL SELECT '条头糕', '开心', 'mood'
  UNION ALL SELECT '条头糕', '早餐', 'meal'
  UNION ALL SELECT '条头糕', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 400 蟹壳黄：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '蟹壳黄' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '蟹壳黄', '饼', 'type'
  UNION ALL SELECT '蟹壳黄', '鲜', 'taste'
  UNION ALL SELECT '蟹壳黄', '甜', 'taste'
  UNION ALL SELECT '蟹壳黄', '开心', 'mood'
  UNION ALL SELECT '蟹壳黄', '早餐', 'meal'
  UNION ALL SELECT '蟹壳黄', '下午茶', 'meal'
  UNION ALL SELECT '蟹壳黄', '猪肉', 'ingredient'
  UNION ALL SELECT '蟹壳黄', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 401 葱油饼：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '葱油饼' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '葱油饼', '饼', 'type'
  UNION ALL SELECT '葱油饼', '鲜', 'taste'
  UNION ALL SELECT '葱油饼', '开心', 'mood'
  UNION ALL SELECT '葱油饼', '早餐', 'meal'
  UNION ALL SELECT '葱油饼', '下午茶', 'meal'
  UNION ALL SELECT '葱油饼', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 402 萝卜丝饼：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '萝卜丝饼' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '萝卜丝饼', '饼', 'type'
  UNION ALL SELECT '萝卜丝饼', '鲜', 'taste'
  UNION ALL SELECT '萝卜丝饼', '开心', 'mood'
  UNION ALL SELECT '萝卜丝饼', '早餐', 'meal'
  UNION ALL SELECT '萝卜丝饼', '下午茶', 'meal'
  UNION ALL SELECT '萝卜丝饼', '萝卜', 'ingredient'
  UNION ALL SELECT '萝卜丝饼', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 403 苏式月饼：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '苏式月饼' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '苏式月饼', '饼', 'type'
  UNION ALL SELECT '苏式月饼', '甜', 'taste'
  UNION ALL SELECT '苏式月饼', '开心', 'mood'
  UNION ALL SELECT '苏式月饼', '下午茶', 'meal'
  UNION ALL SELECT '苏式月饼', '花生', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 404 白粥：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '白粥' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '白粥', '粥', 'type'
  UNION ALL SELECT '白粥', '清淡', 'taste'
  UNION ALL SELECT '白粥', '低脂', 'health'
  UNION ALL SELECT '白粥', '平静', 'mood'
  UNION ALL SELECT '白粥', '疲惫', 'mood'
  UNION ALL SELECT '白粥', '早餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 405 鸭血粉丝汤：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '鸭血粉丝汤' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '鸭血粉丝汤', '汤', 'type'
  UNION ALL SELECT '鸭血粉丝汤', '鲜', 'taste'
  UNION ALL SELECT '鸭血粉丝汤', '清淡', 'taste'
  UNION ALL SELECT '鸭血粉丝汤', '高蛋白', 'health'
  UNION ALL SELECT '鸭血粉丝汤', '开心', 'mood'
  UNION ALL SELECT '鸭血粉丝汤', '疲惫', 'mood'
  UNION ALL SELECT '鸭血粉丝汤', '午餐', 'meal'
  UNION ALL SELECT '鸭血粉丝汤', '晚餐', 'meal'
  UNION ALL SELECT '鸭血粉丝汤', '夜宵', 'meal'
  UNION ALL SELECT '鸭血粉丝汤', '内脏', 'ingredient'
  UNION ALL SELECT '鸭血粉丝汤', '香菜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 406 南京皮肚面：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '南京皮肚面' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '南京皮肚面', '面', 'type'
  UNION ALL SELECT '南京皮肚面', '鲜', 'taste'
  UNION ALL SELECT '南京皮肚面', '重口', 'taste'
  UNION ALL SELECT '南京皮肚面', '开心', 'mood'
  UNION ALL SELECT '南京皮肚面', '午餐', 'meal'
  UNION ALL SELECT '南京皮肚面', '晚餐', 'meal'
  UNION ALL SELECT '南京皮肚面', '猪肉', 'ingredient'
  UNION ALL SELECT '南京皮肚面', '内脏', 'ingredient'
  UNION ALL SELECT '南京皮肚面', '青椒', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 407 牛肉锅贴：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '牛肉锅贴' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '牛肉锅贴', '小食', 'type'
  UNION ALL SELECT '牛肉锅贴', '鲜', 'taste'
  UNION ALL SELECT '牛肉锅贴', '重口', 'taste'
  UNION ALL SELECT '牛肉锅贴', '高蛋白', 'health'
  UNION ALL SELECT '牛肉锅贴', '开心', 'mood'
  UNION ALL SELECT '牛肉锅贴', '午餐', 'meal'
  UNION ALL SELECT '牛肉锅贴', '晚餐', 'meal'
  UNION ALL SELECT '牛肉锅贴', '牛羊肉', 'ingredient'
  UNION ALL SELECT '牛肉锅贴', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 408 糖粥：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '糖粥' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '糖粥', '粥', 'type'
  UNION ALL SELECT '糖粥', '甜', 'taste'
  UNION ALL SELECT '糖粥', '平静', 'mood'
  UNION ALL SELECT '糖粥', '开心', 'mood'
  UNION ALL SELECT '糖粥', '早餐', 'meal'
  UNION ALL SELECT '糖粥', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 409 咸豆浆：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '咸豆浆' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '咸豆浆', '饮品', 'type'
  UNION ALL SELECT '咸豆浆', '鲜', 'taste'
  UNION ALL SELECT '咸豆浆', '重口', 'taste'
  UNION ALL SELECT '咸豆浆', '高蛋白', 'health'
  UNION ALL SELECT '咸豆浆', '开心', 'mood'
  UNION ALL SELECT '咸豆浆', '疲惫', 'mood'
  UNION ALL SELECT '咸豆浆', '早餐', 'meal'
  UNION ALL SELECT '咸豆浆', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 410 甜豆浆：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '甜豆浆' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '甜豆浆', '饮品', 'type'
  UNION ALL SELECT '甜豆浆', '甜', 'taste'
  UNION ALL SELECT '甜豆浆', '高蛋白', 'health'
  UNION ALL SELECT '甜豆浆', '开心', 'mood'
  UNION ALL SELECT '甜豆浆', '平静', 'mood'
  UNION ALL SELECT '甜豆浆', '早餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 411 核桃酪：5 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '核桃酪' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '核桃酪', '甜品', 'type'
  UNION ALL SELECT '核桃酪', '甜', 'taste'
  UNION ALL SELECT '核桃酪', '开心', 'mood'
  UNION ALL SELECT '核桃酪', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 412 桂花酒酿：5 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '桂花酒酿' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '桂花酒酿', '甜品', 'type'
  UNION ALL SELECT '桂花酒酿', '甜', 'taste'
  UNION ALL SELECT '桂花酒酿', '开心', 'mood'
  UNION ALL SELECT '桂花酒酿', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 413 桂花糕：5 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '桂花糕' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '桂花糕', '甜品', 'type'
  UNION ALL SELECT '桂花糕', '甜', 'taste'
  UNION ALL SELECT '桂花糕', '开心', 'mood'
  UNION ALL SELECT '桂花糕', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 414 茯苓糕：5 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '茯苓糕' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '茯苓糕', '甜品', 'type'
  UNION ALL SELECT '茯苓糕', '甜', 'taste'
  UNION ALL SELECT '茯苓糕', '开心', 'mood'
  UNION ALL SELECT '茯苓糕', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 415 芡实糕：5 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '芡实糕' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '芡实糕', '甜品', 'type'
  UNION ALL SELECT '芡实糕', '甜', 'taste'
  UNION ALL SELECT '芡实糕', '开心', 'mood'
  UNION ALL SELECT '芡实糕', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 416 麻酥糖：5 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '麻酥糖' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '麻酥糖', '甜品', 'type'
  UNION ALL SELECT '麻酥糖', '甜', 'taste'
  UNION ALL SELECT '麻酥糖', '开心', 'mood'
  UNION ALL SELECT '麻酥糖', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 417 五香茶叶蛋：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '五香茶叶蛋' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '五香茶叶蛋', '小食', 'type'
  UNION ALL SELECT '五香茶叶蛋', '鲜', 'taste'
  UNION ALL SELECT '五香茶叶蛋', '重口', 'taste'
  UNION ALL SELECT '五香茶叶蛋', '高蛋白', 'health'
  UNION ALL SELECT '五香茶叶蛋', '开心', 'mood'
  UNION ALL SELECT '五香茶叶蛋', '早餐', 'meal'
  UNION ALL SELECT '五香茶叶蛋', '下午茶', 'meal'
  UNION ALL SELECT '五香茶叶蛋', '鸡蛋', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 418 五香豆：5 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '五香豆' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '五香豆', '小食', 'type'
  UNION ALL SELECT '五香豆', '鲜', 'taste'
  UNION ALL SELECT '五香豆', '开心', 'mood'
  UNION ALL SELECT '五香豆', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 419 卤汁豆腐干：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '卤汁豆腐干' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '卤汁豆腐干', '小食', 'type'
  UNION ALL SELECT '卤汁豆腐干', '鲜', 'taste'
  UNION ALL SELECT '卤汁豆腐干', '甜', 'taste'
  UNION ALL SELECT '卤汁豆腐干', '高蛋白', 'health'
  UNION ALL SELECT '卤汁豆腐干', '开心', 'mood'
  UNION ALL SELECT '卤汁豆腐干', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 420 蟹粉捞饭：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '蟹粉捞饭' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '蟹粉捞饭', '饭', 'type'
  UNION ALL SELECT '蟹粉捞饭', '鲜', 'taste'
  UNION ALL SELECT '蟹粉捞饭', '高蛋白', 'health'
  UNION ALL SELECT '蟹粉捞饭', '想犒劳自己', 'mood'
  UNION ALL SELECT '蟹粉捞饭', '午餐', 'meal'
  UNION ALL SELECT '蟹粉捞饭', '晚餐', 'meal'
  UNION ALL SELECT '蟹粉捞饭', '海鲜', 'ingredient'
  UNION ALL SELECT '蟹粉捞饭', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 421 秃黄油拌饭：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '秃黄油拌饭' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '秃黄油拌饭', '饭', 'type'
  UNION ALL SELECT '秃黄油拌饭', '鲜', 'taste'
  UNION ALL SELECT '秃黄油拌饭', '高蛋白', 'health'
  UNION ALL SELECT '秃黄油拌饭', '想犒劳自己', 'mood'
  UNION ALL SELECT '秃黄油拌饭', '午餐', 'meal'
  UNION ALL SELECT '秃黄油拌饭', '晚餐', 'meal'
  UNION ALL SELECT '秃黄油拌饭', '海鲜', 'ingredient'
  UNION ALL SELECT '秃黄油拌饭', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 422 猪油拌饭：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '猪油拌饭' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '猪油拌饭', '饭', 'type'
  UNION ALL SELECT '猪油拌饭', '鲜', 'taste'
  UNION ALL SELECT '猪油拌饭', '重口', 'taste'
  UNION ALL SELECT '猪油拌饭', '开心', 'mood'
  UNION ALL SELECT '猪油拌饭', '午餐', 'meal'
  UNION ALL SELECT '猪油拌饭', '晚餐', 'meal'
  UNION ALL SELECT '猪油拌饭', '猪肉', 'ingredient'
  UNION ALL SELECT '猪油拌饭', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 423 菜饭：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '菜饭' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '菜饭', '饭', 'type'
  UNION ALL SELECT '菜饭', '鲜', 'taste'
  UNION ALL SELECT '菜饭', '开心', 'mood'
  UNION ALL SELECT '菜饭', '午餐', 'meal'
  UNION ALL SELECT '菜饭', '晚餐', 'meal'
  UNION ALL SELECT '菜饭', '猪肉', 'ingredient'
  UNION ALL SELECT '菜饭', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 424 咸肉菜饭：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '咸肉菜饭' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '咸肉菜饭', '饭', 'type'
  UNION ALL SELECT '咸肉菜饭', '鲜', 'taste'
  UNION ALL SELECT '咸肉菜饭', '开心', 'mood'
  UNION ALL SELECT '咸肉菜饭', '午餐', 'meal'
  UNION ALL SELECT '咸肉菜饭', '晚餐', 'meal'
  UNION ALL SELECT '咸肉菜饭', '猪肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 425 虾籽拌面：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '虾籽拌面' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '虾籽拌面', '面', 'type'
  UNION ALL SELECT '虾籽拌面', '鲜', 'taste'
  UNION ALL SELECT '虾籽拌面', '高蛋白', 'health'
  UNION ALL SELECT '虾籽拌面', '开心', 'mood'
  UNION ALL SELECT '虾籽拌面', '午餐', 'meal'
  UNION ALL SELECT '虾籽拌面', '晚餐', 'meal'
  UNION ALL SELECT '虾籽拌面', '海鲜', 'ingredient'
  UNION ALL SELECT '虾籽拌面', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 426 雪菜肉丝面：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '雪菜肉丝面' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '雪菜肉丝面', '面', 'type'
  UNION ALL SELECT '雪菜肉丝面', '鲜', 'taste'
  UNION ALL SELECT '雪菜肉丝面', '清淡', 'taste'
  UNION ALL SELECT '雪菜肉丝面', '高蛋白', 'health'
  UNION ALL SELECT '雪菜肉丝面', '开心', 'mood'
  UNION ALL SELECT '雪菜肉丝面', '早餐', 'meal'
  UNION ALL SELECT '雪菜肉丝面', '午餐', 'meal'
  UNION ALL SELECT '雪菜肉丝面', '猪肉', 'ingredient'
  UNION ALL SELECT '雪菜肉丝面', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 427 八宝辣酱：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '八宝辣酱' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '八宝辣酱', '家常菜', 'type'
  UNION ALL SELECT '八宝辣酱', '甜', 'taste'
  UNION ALL SELECT '八宝辣酱', '辣', 'taste'
  UNION ALL SELECT '八宝辣酱', '重口', 'taste'
  UNION ALL SELECT '八宝辣酱', '高蛋白', 'health'
  UNION ALL SELECT '八宝辣酱', '开心', 'mood'
  UNION ALL SELECT '八宝辣酱', '午餐', 'meal'
  UNION ALL SELECT '八宝辣酱', '晚餐', 'meal'
  UNION ALL SELECT '八宝辣酱', '花生', 'ingredient'
  UNION ALL SELECT '八宝辣酱', '猪肉', 'ingredient'
  UNION ALL SELECT '八宝辣酱', '鸡蛋', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 428 糟溜鱼片：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '糟溜鱼片' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '糟溜鱼片', '家常菜', 'type'
  UNION ALL SELECT '糟溜鱼片', '清淡', 'taste'
  UNION ALL SELECT '糟溜鱼片', '鲜', 'taste'
  UNION ALL SELECT '糟溜鱼片', '高蛋白', 'health'
  UNION ALL SELECT '糟溜鱼片', '平静', 'mood'
  UNION ALL SELECT '糟溜鱼片', '午餐', 'meal'
  UNION ALL SELECT '糟溜鱼片', '晚餐', 'meal'
  UNION ALL SELECT '糟溜鱼片', '海鲜', 'ingredient'
  UNION ALL SELECT '糟溜鱼片', '姜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 429 烩三鲜：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '烩三鲜' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '烩三鲜', '家常菜', 'type'
  UNION ALL SELECT '烩三鲜', '鲜', 'taste'
  UNION ALL SELECT '烩三鲜', '清淡', 'taste'
  UNION ALL SELECT '烩三鲜', '高蛋白', 'health'
  UNION ALL SELECT '烩三鲜', '开心', 'mood'
  UNION ALL SELECT '烩三鲜', '午餐', 'meal'
  UNION ALL SELECT '烩三鲜', '晚餐', 'meal'
  UNION ALL SELECT '烩三鲜', '海鲜', 'ingredient'
  UNION ALL SELECT '烩三鲜', '猪肉', 'ingredient'
  UNION ALL SELECT '烩三鲜', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 430 全家福：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '全家福' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '全家福', '汤', 'type'
  UNION ALL SELECT '全家福', '鲜', 'taste'
  UNION ALL SELECT '全家福', '清淡', 'taste'
  UNION ALL SELECT '全家福', '高蛋白', 'health'
  UNION ALL SELECT '全家福', '开心', 'mood'
  UNION ALL SELECT '全家福', '想犒劳自己', 'mood'
  UNION ALL SELECT '全家福', '午餐', 'meal'
  UNION ALL SELECT '全家福', '晚餐', 'meal'
  UNION ALL SELECT '全家福', '海鲜', 'ingredient'
  UNION ALL SELECT '全家福', '猪肉', 'ingredient'
  UNION ALL SELECT '全家福', '鸡蛋', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 431 香酥鸭：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '香酥鸭' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '香酥鸭', '家常菜', 'type'
  UNION ALL SELECT '香酥鸭', '鲜', 'taste'
  UNION ALL SELECT '香酥鸭', '重口', 'taste'
  UNION ALL SELECT '香酥鸭', '高蛋白', 'health'
  UNION ALL SELECT '香酥鸭', '油炸', 'health'
  UNION ALL SELECT '香酥鸭', '想犒劳自己', 'mood'
  UNION ALL SELECT '香酥鸭', '午餐', 'meal'
  UNION ALL SELECT '香酥鸭', '晚餐', 'meal'
  UNION ALL SELECT '香酥鸭', '姜', 'ingredient'
  UNION ALL SELECT '香酥鸭', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 432 糟卤鸡翅：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '糟卤鸡翅' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '糟卤鸡翅', '凉菜', 'type'
  UNION ALL SELECT '糟卤鸡翅', '鲜', 'taste'
  UNION ALL SELECT '糟卤鸡翅', '清淡', 'taste'
  UNION ALL SELECT '糟卤鸡翅', '高蛋白', 'health'
  UNION ALL SELECT '糟卤鸡翅', '开心', 'mood'
  UNION ALL SELECT '糟卤鸡翅', '午餐', 'meal'
  UNION ALL SELECT '糟卤鸡翅', '晚餐', 'meal'
  UNION ALL SELECT '糟卤鸡翅', '姜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 433 盐水毛豆：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '盐水毛豆' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '盐水毛豆', '凉菜', 'type'
  UNION ALL SELECT '盐水毛豆', '清淡', 'taste'
  UNION ALL SELECT '盐水毛豆', '鲜', 'taste'
  UNION ALL SELECT '盐水毛豆', '蔬菜', 'health'
  UNION ALL SELECT '盐水毛豆', '开心', 'mood'
  UNION ALL SELECT '盐水毛豆', '下午茶', 'meal'
  UNION ALL SELECT '盐水毛豆', '夜宵', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 434 凉拌马兰头：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '凉拌马兰头' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '凉拌马兰头', '凉菜', 'type'
  UNION ALL SELECT '凉拌马兰头', '清淡', 'taste'
  UNION ALL SELECT '凉拌马兰头', '鲜', 'taste'
  UNION ALL SELECT '凉拌马兰头', '蔬菜', 'health'
  UNION ALL SELECT '凉拌马兰头', '平静', 'mood'
  UNION ALL SELECT '凉拌马兰头', '没胃口', 'mood'
  UNION ALL SELECT '凉拌马兰头', '午餐', 'meal'
  UNION ALL SELECT '凉拌马兰头', '晚餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 435 酱萝卜：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '酱萝卜' AS dish_name, '江浙' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '酱萝卜', '凉菜', 'type'
  UNION ALL SELECT '酱萝卜', '鲜', 'taste'
  UNION ALL SELECT '酱萝卜', '甜', 'taste'
  UNION ALL SELECT '酱萝卜', '蔬菜', 'health'
  UNION ALL SELECT '酱萝卜', '没胃口', 'mood'
  UNION ALL SELECT '酱萝卜', '早餐', 'meal'
  UNION ALL SELECT '酱萝卜', '午餐', 'meal'
  UNION ALL SELECT '酱萝卜', '萝卜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 436 北京烤鸭：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '北京烤鸭' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '北京烤鸭', '家常菜', 'type'
  UNION ALL SELECT '北京烤鸭', '鲜', 'taste'
  UNION ALL SELECT '北京烤鸭', '重口', 'taste'
  UNION ALL SELECT '北京烤鸭', '高蛋白', 'health'
  UNION ALL SELECT '北京烤鸭', '想犒劳自己', 'mood'
  UNION ALL SELECT '北京烤鸭', '午餐', 'meal'
  UNION ALL SELECT '北京烤鸭', '晚餐', 'meal'
  UNION ALL SELECT '北京烤鸭', '葱', 'ingredient'
  UNION ALL SELECT '北京烤鸭', '姜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 437 京酱肉丝：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '京酱肉丝' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '京酱肉丝', '家常菜', 'type'
  UNION ALL SELECT '京酱肉丝', '甜', 'taste'
  UNION ALL SELECT '京酱肉丝', '重口', 'taste'
  UNION ALL SELECT '京酱肉丝', '高蛋白', 'health'
  UNION ALL SELECT '京酱肉丝', '开心', 'mood'
  UNION ALL SELECT '京酱肉丝', '午餐', 'meal'
  UNION ALL SELECT '京酱肉丝', '晚餐', 'meal'
  UNION ALL SELECT '京酱肉丝', '猪肉', 'ingredient'
  UNION ALL SELECT '京酱肉丝', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 438 爆肚：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '爆肚' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '爆肚', '小食', 'type'
  UNION ALL SELECT '爆肚', '鲜', 'taste'
  UNION ALL SELECT '爆肚', '重口', 'taste'
  UNION ALL SELECT '爆肚', '高蛋白', 'health'
  UNION ALL SELECT '爆肚', '开心', 'mood'
  UNION ALL SELECT '爆肚', '午餐', 'meal'
  UNION ALL SELECT '爆肚', '晚餐', 'meal'
  UNION ALL SELECT '爆肚', '夜宵', 'meal'
  UNION ALL SELECT '爆肚', '内脏', 'ingredient'
  UNION ALL SELECT '爆肚', '香菜', 'ingredient'
  UNION ALL SELECT '爆肚', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 439 卤煮火烧：14 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '卤煮火烧' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '卤煮火烧', '汤', 'type'
  UNION ALL SELECT '卤煮火烧', '重口', 'taste'
  UNION ALL SELECT '卤煮火烧', '鲜', 'taste'
  UNION ALL SELECT '卤煮火烧', '高蛋白', 'health'
  UNION ALL SELECT '卤煮火烧', '开心', 'mood'
  UNION ALL SELECT '卤煮火烧', '想解压', 'mood'
  UNION ALL SELECT '卤煮火烧', '午餐', 'meal'
  UNION ALL SELECT '卤煮火烧', '晚餐', 'meal'
  UNION ALL SELECT '卤煮火烧', '夜宵', 'meal'
  UNION ALL SELECT '卤煮火烧', '内脏', 'ingredient'
  UNION ALL SELECT '卤煮火烧', '猪肉', 'ingredient'
  UNION ALL SELECT '卤煮火烧', '蒜', 'ingredient'
  UNION ALL SELECT '卤煮火烧', '香菜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 440 炒肝：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '炒肝' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '炒肝', '小食', 'type'
  UNION ALL SELECT '炒肝', '重口', 'taste'
  UNION ALL SELECT '炒肝', '鲜', 'taste'
  UNION ALL SELECT '炒肝', '高蛋白', 'health'
  UNION ALL SELECT '炒肝', '开心', 'mood'
  UNION ALL SELECT '炒肝', '早餐', 'meal'
  UNION ALL SELECT '炒肝', '午餐', 'meal'
  UNION ALL SELECT '炒肝', '内脏', 'ingredient'
  UNION ALL SELECT '炒肝', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 441 豆汁：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '豆汁' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '豆汁', '饮品', 'type'
  UNION ALL SELECT '豆汁', '酸甜', 'taste'
  UNION ALL SELECT '豆汁', '重口', 'taste'
  UNION ALL SELECT '豆汁', '没胃口', 'mood'
  UNION ALL SELECT '豆汁', '早餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 442 焦圈：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '焦圈' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '焦圈', '小食', 'type'
  UNION ALL SELECT '焦圈', '甜', 'taste'
  UNION ALL SELECT '焦圈', '油炸', 'health'
  UNION ALL SELECT '焦圈', '开心', 'mood'
  UNION ALL SELECT '焦圈', '早餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 443 驴打滚：5 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '驴打滚' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '驴打滚', '甜品', 'type'
  UNION ALL SELECT '驴打滚', '甜', 'taste'
  UNION ALL SELECT '驴打滚', '开心', 'mood'
  UNION ALL SELECT '驴打滚', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 444 豌豆黄：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '豌豆黄' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '豌豆黄', '甜品', 'type'
  UNION ALL SELECT '豌豆黄', '甜', 'taste'
  UNION ALL SELECT '豌豆黄', '开心', 'mood'
  UNION ALL SELECT '豌豆黄', '平静', 'mood'
  UNION ALL SELECT '豌豆黄', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 445 艾窝窝：5 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '艾窝窝' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '艾窝窝', '甜品', 'type'
  UNION ALL SELECT '艾窝窝', '甜', 'taste'
  UNION ALL SELECT '艾窝窝', '开心', 'mood'
  UNION ALL SELECT '艾窝窝', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 446 糖火烧：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '糖火烧' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '糖火烧', '饼', 'type'
  UNION ALL SELECT '糖火烧', '甜', 'taste'
  UNION ALL SELECT '糖火烧', '开心', 'mood'
  UNION ALL SELECT '糖火烧', '早餐', 'meal'
  UNION ALL SELECT '糖火烧', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 447 门钉肉饼：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '门钉肉饼' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '门钉肉饼', '饼', 'type'
  UNION ALL SELECT '门钉肉饼', '鲜', 'taste'
  UNION ALL SELECT '门钉肉饼', '重口', 'taste'
  UNION ALL SELECT '门钉肉饼', '高蛋白', 'health'
  UNION ALL SELECT '门钉肉饼', '开心', 'mood'
  UNION ALL SELECT '门钉肉饼', '午餐', 'meal'
  UNION ALL SELECT '门钉肉饼', '晚餐', 'meal'
  UNION ALL SELECT '门钉肉饼', '牛羊肉', 'ingredient'
  UNION ALL SELECT '门钉肉饼', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 448 褡裢火烧：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '褡裢火烧' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '褡裢火烧', '饼', 'type'
  UNION ALL SELECT '褡裢火烧', '鲜', 'taste'
  UNION ALL SELECT '褡裢火烧', '高蛋白', 'health'
  UNION ALL SELECT '褡裢火烧', '开心', 'mood'
  UNION ALL SELECT '褡裢火烧', '午餐', 'meal'
  UNION ALL SELECT '褡裢火烧', '晚餐', 'meal'
  UNION ALL SELECT '褡裢火烧', '猪肉', 'ingredient'
  UNION ALL SELECT '褡裢火烧', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 449 炸咯吱盒：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '炸咯吱盒' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '炸咯吱盒', '小食', 'type'
  UNION ALL SELECT '炸咯吱盒', '甜', 'taste'
  UNION ALL SELECT '炸咯吱盒', '油炸', 'health'
  UNION ALL SELECT '炸咯吱盒', '开心', 'mood'
  UNION ALL SELECT '炸咯吱盒', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 450 北京涮羊肉：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '北京涮羊肉' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '北京涮羊肉', '火锅', 'type'
  UNION ALL SELECT '北京涮羊肉', '鲜', 'taste'
  UNION ALL SELECT '北京涮羊肉', '清淡', 'taste'
  UNION ALL SELECT '北京涮羊肉', '高蛋白', 'health'
  UNION ALL SELECT '北京涮羊肉', '想犒劳自己', 'mood'
  UNION ALL SELECT '北京涮羊肉', '开心', 'mood'
  UNION ALL SELECT '北京涮羊肉', '晚餐', 'meal'
  UNION ALL SELECT '北京涮羊肉', '牛羊肉', 'ingredient'
  UNION ALL SELECT '北京涮羊肉', '葱', 'ingredient'
  UNION ALL SELECT '北京涮羊肉', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 451 爆羊肉：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '爆羊肉' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '爆羊肉', '家常菜', 'type'
  UNION ALL SELECT '爆羊肉', '鲜', 'taste'
  UNION ALL SELECT '爆羊肉', '重口', 'taste'
  UNION ALL SELECT '爆羊肉', '高蛋白', 'health'
  UNION ALL SELECT '爆羊肉', '开心', 'mood'
  UNION ALL SELECT '爆羊肉', '午餐', 'meal'
  UNION ALL SELECT '爆羊肉', '晚餐', 'meal'
  UNION ALL SELECT '爆羊肉', '牛羊肉', 'ingredient'
  UNION ALL SELECT '爆羊肉', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 452 葱爆羊肉：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '葱爆羊肉' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '葱爆羊肉', '家常菜', 'type'
  UNION ALL SELECT '葱爆羊肉', '鲜', 'taste'
  UNION ALL SELECT '葱爆羊肉', '重口', 'taste'
  UNION ALL SELECT '葱爆羊肉', '高蛋白', 'health'
  UNION ALL SELECT '葱爆羊肉', '开心', 'mood'
  UNION ALL SELECT '葱爆羊肉', '午餐', 'meal'
  UNION ALL SELECT '葱爆羊肉', '晚餐', 'meal'
  UNION ALL SELECT '葱爆羊肉', '牛羊肉', 'ingredient'
  UNION ALL SELECT '葱爆羊肉', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 453 京味烤肉：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '京味烤肉' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '京味烤肉', '烧烤', 'type'
  UNION ALL SELECT '京味烤肉', '鲜', 'taste'
  UNION ALL SELECT '京味烤肉', '重口', 'taste'
  UNION ALL SELECT '京味烤肉', '高蛋白', 'health'
  UNION ALL SELECT '京味烤肉', '开心', 'mood'
  UNION ALL SELECT '京味烤肉', '想犒劳自己', 'mood'
  UNION ALL SELECT '京味烤肉', '午餐', 'meal'
  UNION ALL SELECT '京味烤肉', '晚餐', 'meal'
  UNION ALL SELECT '京味烤肉', '牛羊肉', 'ingredient'
  UNION ALL SELECT '京味烤肉', '葱', 'ingredient'
  UNION ALL SELECT '京味烤肉', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 454 麻豆腐：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '麻豆腐' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '麻豆腐', '家常菜', 'type'
  UNION ALL SELECT '麻豆腐', '重口', 'taste'
  UNION ALL SELECT '麻豆腐', '没胃口', 'mood'
  UNION ALL SELECT '麻豆腐', '午餐', 'meal'
  UNION ALL SELECT '麻豆腐', '晚餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 455 乾隆白菜：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '乾隆白菜' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '乾隆白菜', '凉菜', 'type'
  UNION ALL SELECT '乾隆白菜', '甜', 'taste'
  UNION ALL SELECT '乾隆白菜', '重口', 'taste'
  UNION ALL SELECT '乾隆白菜', '蔬菜', 'health'
  UNION ALL SELECT '乾隆白菜', '开心', 'mood'
  UNION ALL SELECT '乾隆白菜', '没胃口', 'mood'
  UNION ALL SELECT '乾隆白菜', '午餐', 'meal'
  UNION ALL SELECT '乾隆白菜', '晚餐', 'meal'
  UNION ALL SELECT '乾隆白菜', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 456 老北京芥末墩：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '老北京芥末墩' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '老北京芥末墩', '凉菜', 'type'
  UNION ALL SELECT '老北京芥末墩', '辣', 'taste'
  UNION ALL SELECT '老北京芥末墩', '酸甜', 'taste'
  UNION ALL SELECT '老北京芥末墩', '蔬菜', 'health'
  UNION ALL SELECT '老北京芥末墩', '没胃口', 'mood'
  UNION ALL SELECT '老北京芥末墩', '午餐', 'meal'
  UNION ALL SELECT '老北京芥末墩', '晚餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 457 炒饼：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '炒饼' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '炒饼', '面', 'type'
  UNION ALL SELECT '炒饼', '鲜', 'taste'
  UNION ALL SELECT '炒饼', '重口', 'taste'
  UNION ALL SELECT '炒饼', '开心', 'mood'
  UNION ALL SELECT '炒饼', '午餐', 'meal'
  UNION ALL SELECT '炒饼', '晚餐', 'meal'
  UNION ALL SELECT '炒饼', '猪肉', 'ingredient'
  UNION ALL SELECT '炒饼', '青椒', 'ingredient'
  UNION ALL SELECT '炒饼', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 458 糊塌子：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '糊塌子' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '糊塌子', '饼', 'type'
  UNION ALL SELECT '糊塌子', '鲜', 'taste'
  UNION ALL SELECT '糊塌子', '蔬菜', 'health'
  UNION ALL SELECT '糊塌子', '开心', 'mood'
  UNION ALL SELECT '糊塌子', '早餐', 'meal'
  UNION ALL SELECT '糊塌子', '下午茶', 'meal'
  UNION ALL SELECT '糊塌子', '鸡蛋', 'ingredient'
  UNION ALL SELECT '糊塌子', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 459 炸灌肠：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '炸灌肠' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '炸灌肠', '小食', 'type'
  UNION ALL SELECT '炸灌肠', '重口', 'taste'
  UNION ALL SELECT '炸灌肠', '油炸', 'health'
  UNION ALL SELECT '炸灌肠', '开心', 'mood'
  UNION ALL SELECT '炸灌肠', '下午茶', 'meal'
  UNION ALL SELECT '炸灌肠', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 460 茯苓夹饼：5 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '茯苓夹饼' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '茯苓夹饼', '甜品', 'type'
  UNION ALL SELECT '茯苓夹饼', '甜', 'taste'
  UNION ALL SELECT '茯苓夹饼', '开心', 'mood'
  UNION ALL SELECT '茯苓夹饼', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 461 锅巴菜：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '锅巴菜' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '锅巴菜', '小食', 'type'
  UNION ALL SELECT '锅巴菜', '重口', 'taste'
  UNION ALL SELECT '锅巴菜', '鲜', 'taste'
  UNION ALL SELECT '锅巴菜', '开心', 'mood'
  UNION ALL SELECT '锅巴菜', '早餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 462 天津麻花：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '天津麻花' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '天津麻花', '小食', 'type'
  UNION ALL SELECT '天津麻花', '甜', 'taste'
  UNION ALL SELECT '天津麻花', '油炸', 'health'
  UNION ALL SELECT '天津麻花', '开心', 'mood'
  UNION ALL SELECT '天津麻花', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 463 耳朵眼炸糕：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '耳朵眼炸糕' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '耳朵眼炸糕', '小食', 'type'
  UNION ALL SELECT '耳朵眼炸糕', '甜', 'taste'
  UNION ALL SELECT '耳朵眼炸糕', '油炸', 'health'
  UNION ALL SELECT '耳朵眼炸糕', '开心', 'mood'
  UNION ALL SELECT '耳朵眼炸糕', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 464 津味包子：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '津味包子' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '津味包子', '小食', 'type'
  UNION ALL SELECT '津味包子', '鲜', 'taste'
  UNION ALL SELECT '津味包子', '高蛋白', 'health'
  UNION ALL SELECT '津味包子', '开心', 'mood'
  UNION ALL SELECT '津味包子', '早餐', 'meal'
  UNION ALL SELECT '津味包子', '猪肉', 'ingredient'
  UNION ALL SELECT '津味包子', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 465 独面筋：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '独面筋' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '独面筋', '家常菜', 'type'
  UNION ALL SELECT '独面筋', '鲜', 'taste'
  UNION ALL SELECT '独面筋', '甜', 'taste'
  UNION ALL SELECT '独面筋', '高蛋白', 'health'
  UNION ALL SELECT '独面筋', '开心', 'mood'
  UNION ALL SELECT '独面筋', '午餐', 'meal'
  UNION ALL SELECT '独面筋', '晚餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 466 八珍豆腐：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '八珍豆腐' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '八珍豆腐', '家常菜', 'type'
  UNION ALL SELECT '八珍豆腐', '鲜', 'taste'
  UNION ALL SELECT '八珍豆腐', '高蛋白', 'health'
  UNION ALL SELECT '八珍豆腐', '开心', 'mood'
  UNION ALL SELECT '八珍豆腐', '午餐', 'meal'
  UNION ALL SELECT '八珍豆腐', '晚餐', 'meal'
  UNION ALL SELECT '八珍豆腐', '海鲜', 'ingredient'
  UNION ALL SELECT '八珍豆腐', '猪肉', 'ingredient'
  UNION ALL SELECT '八珍豆腐', '香菇', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 467 罾蹦鲤鱼：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '罾蹦鲤鱼' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '罾蹦鲤鱼', '家常菜', 'type'
  UNION ALL SELECT '罾蹦鲤鱼', '酸甜', 'taste'
  UNION ALL SELECT '罾蹦鲤鱼', '鲜', 'taste'
  UNION ALL SELECT '罾蹦鲤鱼', '高蛋白', 'health'
  UNION ALL SELECT '罾蹦鲤鱼', '开心', 'mood'
  UNION ALL SELECT '罾蹦鲤鱼', '没胃口', 'mood'
  UNION ALL SELECT '罾蹦鲤鱼', '午餐', 'meal'
  UNION ALL SELECT '罾蹦鲤鱼', '晚餐', 'meal'
  UNION ALL SELECT '罾蹦鲤鱼', '海鲜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 468 老爆三：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '老爆三' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '老爆三', '家常菜', 'type'
  UNION ALL SELECT '老爆三', '鲜', 'taste'
  UNION ALL SELECT '老爆三', '重口', 'taste'
  UNION ALL SELECT '老爆三', '高蛋白', 'health'
  UNION ALL SELECT '老爆三', '开心', 'mood'
  UNION ALL SELECT '老爆三', '午餐', 'meal'
  UNION ALL SELECT '老爆三', '晚餐', 'meal'
  UNION ALL SELECT '老爆三', '猪肉', 'ingredient'
  UNION ALL SELECT '老爆三', '内脏', 'ingredient'
  UNION ALL SELECT '老爆三', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 469 潍坊肉火烧：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '潍坊肉火烧' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '潍坊肉火烧', '饼', 'type'
  UNION ALL SELECT '潍坊肉火烧', '鲜', 'taste'
  UNION ALL SELECT '潍坊肉火烧', '重口', 'taste'
  UNION ALL SELECT '潍坊肉火烧', '高蛋白', 'health'
  UNION ALL SELECT '潍坊肉火烧', '开心', 'mood'
  UNION ALL SELECT '潍坊肉火烧', '早餐', 'meal'
  UNION ALL SELECT '潍坊肉火烧', '午餐', 'meal'
  UNION ALL SELECT '潍坊肉火烧', '猪肉', 'ingredient'
  UNION ALL SELECT '潍坊肉火烧', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 470 济南把子肉：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '济南把子肉' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '济南把子肉', '家常菜', 'type'
  UNION ALL SELECT '济南把子肉', '重口', 'taste'
  UNION ALL SELECT '济南把子肉', '鲜', 'taste'
  UNION ALL SELECT '济南把子肉', '高蛋白', 'health'
  UNION ALL SELECT '济南把子肉', '开心', 'mood'
  UNION ALL SELECT '济南把子肉', '想犒劳自己', 'mood'
  UNION ALL SELECT '济南把子肉', '午餐', 'meal'
  UNION ALL SELECT '济南把子肉', '晚餐', 'meal'
  UNION ALL SELECT '济南把子肉', '猪肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 471 糖醋鲤鱼：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '糖醋鲤鱼' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '糖醋鲤鱼', '家常菜', 'type'
  UNION ALL SELECT '糖醋鲤鱼', '酸甜', 'taste'
  UNION ALL SELECT '糖醋鲤鱼', '鲜', 'taste'
  UNION ALL SELECT '糖醋鲤鱼', '高蛋白', 'health'
  UNION ALL SELECT '糖醋鲤鱼', '油炸', 'health'
  UNION ALL SELECT '糖醋鲤鱼', '开心', 'mood'
  UNION ALL SELECT '糖醋鲤鱼', '午餐', 'meal'
  UNION ALL SELECT '糖醋鲤鱼', '晚餐', 'meal'
  UNION ALL SELECT '糖醋鲤鱼', '海鲜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 472 九转大肠：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '九转大肠' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '九转大肠', '家常菜', 'type'
  UNION ALL SELECT '九转大肠', '酸甜', 'taste'
  UNION ALL SELECT '九转大肠', '重口', 'taste'
  UNION ALL SELECT '九转大肠', '高蛋白', 'health'
  UNION ALL SELECT '九转大肠', '想犒劳自己', 'mood'
  UNION ALL SELECT '九转大肠', '午餐', 'meal'
  UNION ALL SELECT '九转大肠', '晚餐', 'meal'
  UNION ALL SELECT '九转大肠', '内脏', 'ingredient'
  UNION ALL SELECT '九转大肠', '蒜', 'ingredient'
  UNION ALL SELECT '九转大肠', '姜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 473 葱烧海参：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '葱烧海参' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '葱烧海参', '家常菜', 'type'
  UNION ALL SELECT '葱烧海参', '鲜', 'taste'
  UNION ALL SELECT '葱烧海参', '高蛋白', 'health'
  UNION ALL SELECT '葱烧海参', '想犒劳自己', 'mood'
  UNION ALL SELECT '葱烧海参', '午餐', 'meal'
  UNION ALL SELECT '葱烧海参', '晚餐', 'meal'
  UNION ALL SELECT '葱烧海参', '海鲜', 'ingredient'
  UNION ALL SELECT '葱烧海参', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 474 四喜丸子：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '四喜丸子' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '四喜丸子', '家常菜', 'type'
  UNION ALL SELECT '四喜丸子', '鲜', 'taste'
  UNION ALL SELECT '四喜丸子', '重口', 'taste'
  UNION ALL SELECT '四喜丸子', '高蛋白', 'health'
  UNION ALL SELECT '四喜丸子', '开心', 'mood'
  UNION ALL SELECT '四喜丸子', '想犒劳自己', 'mood'
  UNION ALL SELECT '四喜丸子', '午餐', 'meal'
  UNION ALL SELECT '四喜丸子', '晚餐', 'meal'
  UNION ALL SELECT '四喜丸子', '猪肉', 'ingredient'
  UNION ALL SELECT '四喜丸子', '鸡蛋', 'ingredient'
  UNION ALL SELECT '四喜丸子', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 475 临沂炒鸡：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '临沂炒鸡' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '临沂炒鸡', '家常菜', 'type'
  UNION ALL SELECT '临沂炒鸡', '鲜', 'taste'
  UNION ALL SELECT '临沂炒鸡', '重口', 'taste'
  UNION ALL SELECT '临沂炒鸡', '高蛋白', 'health'
  UNION ALL SELECT '临沂炒鸡', '开心', 'mood'
  UNION ALL SELECT '临沂炒鸡', '午餐', 'meal'
  UNION ALL SELECT '临沂炒鸡', '晚餐', 'meal'
  UNION ALL SELECT '临沂炒鸡', '姜', 'ingredient'
  UNION ALL SELECT '临沂炒鸡', '葱', 'ingredient'
  UNION ALL SELECT '临沂炒鸡', '青椒', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 476 枣庄辣子鸡：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '枣庄辣子鸡' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '枣庄辣子鸡', '家常菜', 'type'
  UNION ALL SELECT '枣庄辣子鸡', '辣', 'taste'
  UNION ALL SELECT '枣庄辣子鸡', '重口', 'taste'
  UNION ALL SELECT '枣庄辣子鸡', '高蛋白', 'health'
  UNION ALL SELECT '枣庄辣子鸡', '想解压', 'mood'
  UNION ALL SELECT '枣庄辣子鸡', '午餐', 'meal'
  UNION ALL SELECT '枣庄辣子鸡', '晚餐', 'meal'
  UNION ALL SELECT '枣庄辣子鸡', '青椒', 'ingredient'
  UNION ALL SELECT '枣庄辣子鸡', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 477 山东煎饼：5 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '山东煎饼' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '山东煎饼', '饼', 'type'
  UNION ALL SELECT '山东煎饼', '鲜', 'taste'
  UNION ALL SELECT '山东煎饼', '开心', 'mood'
  UNION ALL SELECT '山东煎饼', '早餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 478 周村烧饼：5 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '周村烧饼' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '周村烧饼', '饼', 'type'
  UNION ALL SELECT '周村烧饼', '甜', 'taste'
  UNION ALL SELECT '周村烧饼', '开心', 'mood'
  UNION ALL SELECT '周村烧饼', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 479 杠子头火烧：5 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '杠子头火烧' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '杠子头火烧', '饼', 'type'
  UNION ALL SELECT '杠子头火烧', '鲜', 'taste'
  UNION ALL SELECT '杠子头火烧', '开心', 'mood'
  UNION ALL SELECT '杠子头火烧', '早餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 480 烩面：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '烩面' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '烩面', '面', 'type'
  UNION ALL SELECT '烩面', '鲜', 'taste'
  UNION ALL SELECT '烩面', '清淡', 'taste'
  UNION ALL SELECT '烩面', '高蛋白', 'health'
  UNION ALL SELECT '烩面', '开心', 'mood'
  UNION ALL SELECT '烩面', '疲惫', 'mood'
  UNION ALL SELECT '烩面', '午餐', 'meal'
  UNION ALL SELECT '烩面', '晚餐', 'meal'
  UNION ALL SELECT '烩面', '牛羊肉', 'ingredient'
  UNION ALL SELECT '烩面', '香菜', 'ingredient'
  UNION ALL SELECT '烩面', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 481 羊肉烩面：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '羊肉烩面' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '羊肉烩面', '面', 'type'
  UNION ALL SELECT '羊肉烩面', '鲜', 'taste'
  UNION ALL SELECT '羊肉烩面', '高蛋白', 'health'
  UNION ALL SELECT '羊肉烩面', '开心', 'mood'
  UNION ALL SELECT '羊肉烩面', '疲惫', 'mood'
  UNION ALL SELECT '羊肉烩面', '午餐', 'meal'
  UNION ALL SELECT '羊肉烩面', '晚餐', 'meal'
  UNION ALL SELECT '羊肉烩面', '牛羊肉', 'ingredient'
  UNION ALL SELECT '羊肉烩面', '香菜', 'ingredient'
  UNION ALL SELECT '羊肉烩面', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 482 河南卤面：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '河南卤面' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '河南卤面', '面', 'type'
  UNION ALL SELECT '河南卤面', '鲜', 'taste'
  UNION ALL SELECT '河南卤面', '重口', 'taste'
  UNION ALL SELECT '河南卤面', '开心', 'mood'
  UNION ALL SELECT '河南卤面', '午餐', 'meal'
  UNION ALL SELECT '河南卤面', '晚餐', 'meal'
  UNION ALL SELECT '河南卤面', '猪肉', 'ingredient'
  UNION ALL SELECT '河南卤面', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 483 道口烧鸡：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '道口烧鸡' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '道口烧鸡', '家常菜', 'type'
  UNION ALL SELECT '道口烧鸡', '鲜', 'taste'
  UNION ALL SELECT '道口烧鸡', '重口', 'taste'
  UNION ALL SELECT '道口烧鸡', '高蛋白', 'health'
  UNION ALL SELECT '道口烧鸡', '开心', 'mood'
  UNION ALL SELECT '道口烧鸡', '想犒劳自己', 'mood'
  UNION ALL SELECT '道口烧鸡', '午餐', 'meal'
  UNION ALL SELECT '道口烧鸡', '晚餐', 'meal'
  UNION ALL SELECT '道口烧鸡', '姜', 'ingredient'
  UNION ALL SELECT '道口烧鸡', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 484 浆面条：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '浆面条' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '浆面条', '面', 'type'
  UNION ALL SELECT '浆面条', '酸甜', 'taste'
  UNION ALL SELECT '浆面条', '清淡', 'taste'
  UNION ALL SELECT '浆面条', '没胃口', 'mood'
  UNION ALL SELECT '浆面条', '午餐', 'meal'
  UNION ALL SELECT '浆面条', '晚餐', 'meal'
  UNION ALL SELECT '浆面条', '芹菜', 'ingredient'
  UNION ALL SELECT '浆面条', '花生', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 485 羊肉炕馍：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '羊肉炕馍' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '羊肉炕馍', '饼', 'type'
  UNION ALL SELECT '羊肉炕馍', '鲜', 'taste'
  UNION ALL SELECT '羊肉炕馍', '重口', 'taste'
  UNION ALL SELECT '羊肉炕馍', '高蛋白', 'health'
  UNION ALL SELECT '羊肉炕馍', '开心', 'mood'
  UNION ALL SELECT '羊肉炕馍', '午餐', 'meal'
  UNION ALL SELECT '羊肉炕馍', '晚餐', 'meal'
  UNION ALL SELECT '羊肉炕馍', '牛羊肉', 'ingredient'
  UNION ALL SELECT '羊肉炕馍', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 486 剔尖：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '剔尖' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '剔尖', '面', 'type'
  UNION ALL SELECT '剔尖', '鲜', 'taste'
  UNION ALL SELECT '剔尖', '重口', 'taste'
  UNION ALL SELECT '剔尖', '开心', 'mood'
  UNION ALL SELECT '剔尖', '午餐', 'meal'
  UNION ALL SELECT '剔尖', '晚餐', 'meal'
  UNION ALL SELECT '剔尖', '猪肉', 'ingredient'
  UNION ALL SELECT '剔尖', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 487 猫耳朵：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '猫耳朵' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '猫耳朵', '面', 'type'
  UNION ALL SELECT '猫耳朵', '鲜', 'taste'
  UNION ALL SELECT '猫耳朵', '重口', 'taste'
  UNION ALL SELECT '猫耳朵', '开心', 'mood'
  UNION ALL SELECT '猫耳朵', '午餐', 'meal'
  UNION ALL SELECT '猫耳朵', '晚餐', 'meal'
  UNION ALL SELECT '猫耳朵', '猪肉', 'ingredient'
  UNION ALL SELECT '猫耳朵', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 488 莜面栲栳栳：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '莜面栲栳栳' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '莜面栲栳栳', '面', 'type'
  UNION ALL SELECT '莜面栲栳栳', '鲜', 'taste'
  UNION ALL SELECT '莜面栲栳栳', '清淡', 'taste'
  UNION ALL SELECT '莜面栲栳栳', '开心', 'mood'
  UNION ALL SELECT '莜面栲栳栳', '午餐', 'meal'
  UNION ALL SELECT '莜面栲栳栳', '晚餐', 'meal'
  UNION ALL SELECT '莜面栲栳栳', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 489 平遥牛肉：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '平遥牛肉' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '平遥牛肉', '凉菜', 'type'
  UNION ALL SELECT '平遥牛肉', '鲜', 'taste'
  UNION ALL SELECT '平遥牛肉', '重口', 'taste'
  UNION ALL SELECT '平遥牛肉', '高蛋白', 'health'
  UNION ALL SELECT '平遥牛肉', '开心', 'mood'
  UNION ALL SELECT '平遥牛肉', '想犒劳自己', 'mood'
  UNION ALL SELECT '平遥牛肉', '午餐', 'meal'
  UNION ALL SELECT '平遥牛肉', '晚餐', 'meal'
  UNION ALL SELECT '平遥牛肉', '下午茶', 'meal'
  UNION ALL SELECT '平遥牛肉', '牛羊肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 490 山西过油肉：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '山西过油肉' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '山西过油肉', '家常菜', 'type'
  UNION ALL SELECT '山西过油肉', '鲜', 'taste'
  UNION ALL SELECT '山西过油肉', '重口', 'taste'
  UNION ALL SELECT '山西过油肉', '高蛋白', 'health'
  UNION ALL SELECT '山西过油肉', '开心', 'mood'
  UNION ALL SELECT '山西过油肉', '午餐', 'meal'
  UNION ALL SELECT '山西过油肉', '晚餐', 'meal'
  UNION ALL SELECT '山西过油肉', '猪肉', 'ingredient'
  UNION ALL SELECT '山西过油肉', '蒜', 'ingredient'
  UNION ALL SELECT '山西过油肉', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 491 糖醋丸子：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '糖醋丸子' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '糖醋丸子', '家常菜', 'type'
  UNION ALL SELECT '糖醋丸子', '酸甜', 'taste'
  UNION ALL SELECT '糖醋丸子', '重口', 'taste'
  UNION ALL SELECT '糖醋丸子', '高蛋白', 'health'
  UNION ALL SELECT '糖醋丸子', '油炸', 'health'
  UNION ALL SELECT '糖醋丸子', '开心', 'mood'
  UNION ALL SELECT '糖醋丸子', '午餐', 'meal'
  UNION ALL SELECT '糖醋丸子', '晚餐', 'meal'
  UNION ALL SELECT '糖醋丸子', '猪肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 492 烤羊排：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '烤羊排' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '烤羊排', '烧烤', 'type'
  UNION ALL SELECT '烤羊排', '鲜', 'taste'
  UNION ALL SELECT '烤羊排', '重口', 'taste'
  UNION ALL SELECT '烤羊排', '高蛋白', 'health'
  UNION ALL SELECT '烤羊排', '想犒劳自己', 'mood'
  UNION ALL SELECT '烤羊排', '晚餐', 'meal'
  UNION ALL SELECT '烤羊排', '牛羊肉', 'ingredient'
  UNION ALL SELECT '烤羊排', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 493 烤羊腿：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '烤羊腿' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '烤羊腿', '烧烤', 'type'
  UNION ALL SELECT '烤羊腿', '鲜', 'taste'
  UNION ALL SELECT '烤羊腿', '重口', 'taste'
  UNION ALL SELECT '烤羊腿', '高蛋白', 'health'
  UNION ALL SELECT '烤羊腿', '想犒劳自己', 'mood'
  UNION ALL SELECT '烤羊腿', '晚餐', 'meal'
  UNION ALL SELECT '烤羊腿', '牛羊肉', 'ingredient'
  UNION ALL SELECT '烤羊腿', '蒜', 'ingredient'
  UNION ALL SELECT '烤羊腿', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 494 馕坑肉：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '馕坑肉' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '馕坑肉', '烧烤', 'type'
  UNION ALL SELECT '馕坑肉', '鲜', 'taste'
  UNION ALL SELECT '馕坑肉', '重口', 'taste'
  UNION ALL SELECT '馕坑肉', '高蛋白', 'health'
  UNION ALL SELECT '馕坑肉', '开心', 'mood'
  UNION ALL SELECT '馕坑肉', '晚餐', 'meal'
  UNION ALL SELECT '馕坑肉', '牛羊肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 495 驴肉火烧：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '驴肉火烧' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '驴肉火烧', '饼', 'type'
  UNION ALL SELECT '驴肉火烧', '鲜', 'taste'
  UNION ALL SELECT '驴肉火烧', '重口', 'taste'
  UNION ALL SELECT '驴肉火烧', '高蛋白', 'health'
  UNION ALL SELECT '驴肉火烧', '开心', 'mood'
  UNION ALL SELECT '驴肉火烧', '早餐', 'meal'
  UNION ALL SELECT '驴肉火烧', '午餐', 'meal'
  UNION ALL SELECT '驴肉火烧', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 496 缸炉烧饼：5 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '缸炉烧饼' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '缸炉烧饼', '饼', 'type'
  UNION ALL SELECT '缸炉烧饼', '鲜', 'taste'
  UNION ALL SELECT '缸炉烧饼', '开心', 'mood'
  UNION ALL SELECT '缸炉烧饼', '早餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 497 水煎包：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '水煎包' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '水煎包', '小食', 'type'
  UNION ALL SELECT '水煎包', '鲜', 'taste'
  UNION ALL SELECT '水煎包', '重口', 'taste'
  UNION ALL SELECT '水煎包', '高蛋白', 'health'
  UNION ALL SELECT '水煎包', '开心', 'mood'
  UNION ALL SELECT '水煎包', '早餐', 'meal'
  UNION ALL SELECT '水煎包', '午餐', 'meal'
  UNION ALL SELECT '水煎包', '猪肉', 'ingredient'
  UNION ALL SELECT '水煎包', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 498 内蒙奶茶：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '内蒙奶茶' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '内蒙奶茶', '饮品', 'type'
  UNION ALL SELECT '内蒙奶茶', '甜', 'taste'
  UNION ALL SELECT '内蒙奶茶', '重口', 'taste'
  UNION ALL SELECT '内蒙奶茶', '高蛋白', 'health'
  UNION ALL SELECT '内蒙奶茶', '开心', 'mood'
  UNION ALL SELECT '内蒙奶茶', '疲惫', 'mood'
  UNION ALL SELECT '内蒙奶茶', '早餐', 'meal'
  UNION ALL SELECT '内蒙奶茶', '下午茶', 'meal'
  UNION ALL SELECT '内蒙奶茶', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 499 奶豆腐：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '奶豆腐' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '奶豆腐', '小食', 'type'
  UNION ALL SELECT '奶豆腐', '甜', 'taste'
  UNION ALL SELECT '奶豆腐', '高蛋白', 'health'
  UNION ALL SELECT '奶豆腐', '开心', 'mood'
  UNION ALL SELECT '奶豆腐', '下午茶', 'meal'
  UNION ALL SELECT '奶豆腐', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 500 奶皮子：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '奶皮子' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '奶皮子', '小食', 'type'
  UNION ALL SELECT '奶皮子', '甜', 'taste'
  UNION ALL SELECT '奶皮子', '高蛋白', 'health'
  UNION ALL SELECT '奶皮子', '开心', 'mood'
  UNION ALL SELECT '奶皮子', '早餐', 'meal'
  UNION ALL SELECT '奶皮子', '下午茶', 'meal'
  UNION ALL SELECT '奶皮子', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 501 炒疙瘩：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '炒疙瘩' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '炒疙瘩', '面', 'type'
  UNION ALL SELECT '炒疙瘩', '鲜', 'taste'
  UNION ALL SELECT '炒疙瘩', '开心', 'mood'
  UNION ALL SELECT '炒疙瘩', '午餐', 'meal'
  UNION ALL SELECT '炒疙瘩', '晚餐', 'meal'
  UNION ALL SELECT '炒疙瘩', '猪肉', 'ingredient'
  UNION ALL SELECT '炒疙瘩', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 502 麻酱烧饼：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '麻酱烧饼' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '麻酱烧饼', '饼', 'type'
  UNION ALL SELECT '麻酱烧饼', '甜', 'taste'
  UNION ALL SELECT '麻酱烧饼', '重口', 'taste'
  UNION ALL SELECT '麻酱烧饼', '开心', 'mood'
  UNION ALL SELECT '麻酱烧饼', '早餐', 'meal'
  UNION ALL SELECT '麻酱烧饼', '下午茶', 'meal'
  UNION ALL SELECT '麻酱烧饼', '花生', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 503 糖耳朵：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '糖耳朵' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '糖耳朵', '小食', 'type'
  UNION ALL SELECT '糖耳朵', '甜', 'taste'
  UNION ALL SELECT '糖耳朵', '油炸', 'health'
  UNION ALL SELECT '糖耳朵', '开心', 'mood'
  UNION ALL SELECT '糖耳朵', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 504 螺丝转：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '螺丝转' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '螺丝转', '饼', 'type'
  UNION ALL SELECT '螺丝转', '甜', 'taste'
  UNION ALL SELECT '螺丝转', '开心', 'mood'
  UNION ALL SELECT '螺丝转', '早餐', 'meal'
  UNION ALL SELECT '螺丝转', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 505 芝麻烧饼：5 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '芝麻烧饼' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '芝麻烧饼', '饼', 'type'
  UNION ALL SELECT '芝麻烧饼', '鲜', 'taste'
  UNION ALL SELECT '芝麻烧饼', '开心', 'mood'
  UNION ALL SELECT '芝麻烧饼', '早餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 506 老北京酸奶：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '老北京酸奶' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '老北京酸奶', '饮品', 'type'
  UNION ALL SELECT '老北京酸奶', '甜', 'taste'
  UNION ALL SELECT '老北京酸奶', '酸甜', 'taste'
  UNION ALL SELECT '老北京酸奶', '高蛋白', 'health'
  UNION ALL SELECT '老北京酸奶', '开心', 'mood'
  UNION ALL SELECT '老北京酸奶', '早餐', 'meal'
  UNION ALL SELECT '老北京酸奶', '下午茶', 'meal'
  UNION ALL SELECT '老北京酸奶', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 507 橙汁汽水：5 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '橙汁汽水' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '橙汁汽水', '饮品', 'type'
  UNION ALL SELECT '橙汁汽水', '甜', 'taste'
  UNION ALL SELECT '橙汁汽水', '开心', 'mood'
  UNION ALL SELECT '橙汁汽水', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 508 糖炒栗子：5 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '糖炒栗子' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '糖炒栗子', '小食', 'type'
  UNION ALL SELECT '糖炒栗子', '甜', 'taste'
  UNION ALL SELECT '糖炒栗子', '开心', 'mood'
  UNION ALL SELECT '糖炒栗子', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 509 鸭架汤：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '鸭架汤' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '鸭架汤', '汤', 'type'
  UNION ALL SELECT '鸭架汤', '鲜', 'taste'
  UNION ALL SELECT '鸭架汤', '清淡', 'taste'
  UNION ALL SELECT '鸭架汤', '开心', 'mood'
  UNION ALL SELECT '鸭架汤', '午餐', 'meal'
  UNION ALL SELECT '鸭架汤', '晚餐', 'meal'
  UNION ALL SELECT '鸭架汤', '姜', 'ingredient'
  UNION ALL SELECT '鸭架汤', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 510 炒红果：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '炒红果' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '炒红果', '甜品', 'type'
  UNION ALL SELECT '炒红果', '酸甜', 'taste'
  UNION ALL SELECT '炒红果', '甜', 'taste'
  UNION ALL SELECT '炒红果', '开心', 'mood'
  UNION ALL SELECT '炒红果', '没胃口', 'mood'
  UNION ALL SELECT '炒红果', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 511 拌三丝：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '拌三丝' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '拌三丝', '凉菜', 'type'
  UNION ALL SELECT '拌三丝', '清淡', 'taste'
  UNION ALL SELECT '拌三丝', '酸甜', 'taste'
  UNION ALL SELECT '拌三丝', '蔬菜', 'health'
  UNION ALL SELECT '拌三丝', '开心', 'mood'
  UNION ALL SELECT '拌三丝', '没胃口', 'mood'
  UNION ALL SELECT '拌三丝', '午餐', 'meal'
  UNION ALL SELECT '拌三丝', '晚餐', 'meal'
  UNION ALL SELECT '拌三丝', '萝卜', 'ingredient'
  UNION ALL SELECT '拌三丝', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 512 河南蒸菜：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '河南蒸菜' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '河南蒸菜', '家常菜', 'type'
  UNION ALL SELECT '河南蒸菜', '清淡', 'taste'
  UNION ALL SELECT '河南蒸菜', '鲜', 'taste'
  UNION ALL SELECT '河南蒸菜', '蔬菜', 'health'
  UNION ALL SELECT '河南蒸菜', '平静', 'mood'
  UNION ALL SELECT '河南蒸菜', '午餐', 'meal'
  UNION ALL SELECT '河南蒸菜', '晚餐', 'meal'
  UNION ALL SELECT '河南蒸菜', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 513 槐花麦饭：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '槐花麦饭' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '槐花麦饭', '家常菜', 'type'
  UNION ALL SELECT '槐花麦饭', '清淡', 'taste'
  UNION ALL SELECT '槐花麦饭', '鲜', 'taste'
  UNION ALL SELECT '槐花麦饭', '蔬菜', 'health'
  UNION ALL SELECT '槐花麦饭', '平静', 'mood'
  UNION ALL SELECT '槐花麦饭', '午餐', 'meal'
  UNION ALL SELECT '槐花麦饭', '晚餐', 'meal'
  UNION ALL SELECT '槐花麦饭', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 514 榆钱窝窝头：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '榆钱窝窝头' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '榆钱窝窝头', '小食', 'type'
  UNION ALL SELECT '榆钱窝窝头', '清淡', 'taste'
  UNION ALL SELECT '榆钱窝窝头', '蔬菜', 'health'
  UNION ALL SELECT '榆钱窝窝头', '平静', 'mood'
  UNION ALL SELECT '榆钱窝窝头', '没胃口', 'mood'
  UNION ALL SELECT '榆钱窝窝头', '早餐', 'meal'
  UNION ALL SELECT '榆钱窝窝头', '午餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 515 菜蟒：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '菜蟒' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '菜蟒', '饼', 'type'
  UNION ALL SELECT '菜蟒', '鲜', 'taste'
  UNION ALL SELECT '菜蟒', '蔬菜', 'health'
  UNION ALL SELECT '菜蟒', '开心', 'mood'
  UNION ALL SELECT '菜蟒', '午餐', 'meal'
  UNION ALL SELECT '菜蟒', '晚餐', 'meal'
  UNION ALL SELECT '菜蟒', '鸡蛋', 'ingredient'
  UNION ALL SELECT '菜蟒', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 516 煎饼卷大葱：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '煎饼卷大葱' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '煎饼卷大葱', '饼', 'type'
  UNION ALL SELECT '煎饼卷大葱', '鲜', 'taste'
  UNION ALL SELECT '煎饼卷大葱', '重口', 'taste'
  UNION ALL SELECT '煎饼卷大葱', '蔬菜', 'health'
  UNION ALL SELECT '煎饼卷大葱', '开心', 'mood'
  UNION ALL SELECT '煎饼卷大葱', '早餐', 'meal'
  UNION ALL SELECT '煎饼卷大葱', '午餐', 'meal'
  UNION ALL SELECT '煎饼卷大葱', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 517 胶东大包子：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '胶东大包子' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '胶东大包子', '小食', 'type'
  UNION ALL SELECT '胶东大包子', '鲜', 'taste'
  UNION ALL SELECT '胶东大包子', '高蛋白', 'health'
  UNION ALL SELECT '胶东大包子', '开心', 'mood'
  UNION ALL SELECT '胶东大包子', '早餐', 'meal'
  UNION ALL SELECT '胶东大包子', '午餐', 'meal'
  UNION ALL SELECT '胶东大包子', '猪肉', 'ingredient'
  UNION ALL SELECT '胶东大包子', '萝卜', 'ingredient'
  UNION ALL SELECT '胶东大包子', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 518 鲅鱼水饺：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '鲅鱼水饺' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '鲅鱼水饺', '小食', 'type'
  UNION ALL SELECT '鲅鱼水饺', '鲜', 'taste'
  UNION ALL SELECT '鲅鱼水饺', '高蛋白', 'health'
  UNION ALL SELECT '鲅鱼水饺', '开心', 'mood'
  UNION ALL SELECT '鲅鱼水饺', '午餐', 'meal'
  UNION ALL SELECT '鲅鱼水饺', '晚餐', 'meal'
  UNION ALL SELECT '鲅鱼水饺', '海鲜', 'ingredient'
  UNION ALL SELECT '鲅鱼水饺', '猪肉', 'ingredient'
  UNION ALL SELECT '鲅鱼水饺', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 519 虾仁水饺：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '虾仁水饺' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '虾仁水饺', '小食', 'type'
  UNION ALL SELECT '虾仁水饺', '鲜', 'taste'
  UNION ALL SELECT '虾仁水饺', '高蛋白', 'health'
  UNION ALL SELECT '虾仁水饺', '开心', 'mood'
  UNION ALL SELECT '虾仁水饺', '午餐', 'meal'
  UNION ALL SELECT '虾仁水饺', '晚餐', 'meal'
  UNION ALL SELECT '虾仁水饺', '海鲜', 'ingredient'
  UNION ALL SELECT '虾仁水饺', '猪肉', 'ingredient'
  UNION ALL SELECT '虾仁水饺', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 520 牛肉水饺：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '牛肉水饺' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '牛肉水饺', '小食', 'type'
  UNION ALL SELECT '牛肉水饺', '鲜', 'taste'
  UNION ALL SELECT '牛肉水饺', '高蛋白', 'health'
  UNION ALL SELECT '牛肉水饺', '开心', 'mood'
  UNION ALL SELECT '牛肉水饺', '午餐', 'meal'
  UNION ALL SELECT '牛肉水饺', '晚餐', 'meal'
  UNION ALL SELECT '牛肉水饺', '牛羊肉', 'ingredient'
  UNION ALL SELECT '牛肉水饺', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 521 素三鲜水饺：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '素三鲜水饺' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '素三鲜水饺', '小食', 'type'
  UNION ALL SELECT '素三鲜水饺', '鲜', 'taste'
  UNION ALL SELECT '素三鲜水饺', '蔬菜', 'health'
  UNION ALL SELECT '素三鲜水饺', '开心', 'mood'
  UNION ALL SELECT '素三鲜水饺', '平静', 'mood'
  UNION ALL SELECT '素三鲜水饺', '午餐', 'meal'
  UNION ALL SELECT '素三鲜水饺', '晚餐', 'meal'
  UNION ALL SELECT '素三鲜水饺', '鸡蛋', 'ingredient'
  UNION ALL SELECT '素三鲜水饺', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 522 清汤面：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '清汤面' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '清汤面', '面', 'type'
  UNION ALL SELECT '清汤面', '清淡', 'taste'
  UNION ALL SELECT '清汤面', '低脂', 'health'
  UNION ALL SELECT '清汤面', '没胃口', 'mood'
  UNION ALL SELECT '清汤面', '疲惫', 'mood'
  UNION ALL SELECT '清汤面', '早餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 523 鸡蛋汤面：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '鸡蛋汤面' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '鸡蛋汤面', '面', 'type'
  UNION ALL SELECT '鸡蛋汤面', '清淡', 'taste'
  UNION ALL SELECT '鸡蛋汤面', '鲜', 'taste'
  UNION ALL SELECT '鸡蛋汤面', '高蛋白', 'health'
  UNION ALL SELECT '鸡蛋汤面', '疲惫', 'mood'
  UNION ALL SELECT '鸡蛋汤面', '没胃口', 'mood'
  UNION ALL SELECT '鸡蛋汤面', '早餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 524 茄丁面：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '茄丁面' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '茄丁面', '面', 'type'
  UNION ALL SELECT '茄丁面', '鲜', 'taste'
  UNION ALL SELECT '茄丁面', '重口', 'taste'
  UNION ALL SELECT '茄丁面', '开心', 'mood'
  UNION ALL SELECT '茄丁面', '午餐', 'meal'
  UNION ALL SELECT '茄丁面', '晚餐', 'meal'
  UNION ALL SELECT '茄丁面', '猪肉', 'ingredient'
  UNION ALL SELECT '茄丁面', '青椒', 'ingredient'
  UNION ALL SELECT '茄丁面', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 525 豆角焖面：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '豆角焖面' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '豆角焖面', '面', 'type'
  UNION ALL SELECT '豆角焖面', '鲜', 'taste'
  UNION ALL SELECT '豆角焖面', '重口', 'taste'
  UNION ALL SELECT '豆角焖面', '开心', 'mood'
  UNION ALL SELECT '豆角焖面', '想解压', 'mood'
  UNION ALL SELECT '豆角焖面', '午餐', 'meal'
  UNION ALL SELECT '豆角焖面', '晚餐', 'meal'
  UNION ALL SELECT '豆角焖面', '猪肉', 'ingredient'
  UNION ALL SELECT '豆角焖面', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 526 安阳烩菜：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '安阳烩菜' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '安阳烩菜', '家常菜', 'type'
  UNION ALL SELECT '安阳烩菜', '鲜', 'taste'
  UNION ALL SELECT '安阳烩菜', '开心', 'mood'
  UNION ALL SELECT '安阳烩菜', '午餐', 'meal'
  UNION ALL SELECT '安阳烩菜', '晚餐', 'meal'
  UNION ALL SELECT '安阳烩菜', '猪肉', 'ingredient'
  UNION ALL SELECT '安阳烩菜', '萝卜', 'ingredient'
  UNION ALL SELECT '安阳烩菜', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 527 大烩菜：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '大烩菜' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '大烩菜', '家常菜', 'type'
  UNION ALL SELECT '大烩菜', '鲜', 'taste'
  UNION ALL SELECT '大烩菜', '开心', 'mood'
  UNION ALL SELECT '大烩菜', '午餐', 'meal'
  UNION ALL SELECT '大烩菜', '晚餐', 'meal'
  UNION ALL SELECT '大烩菜', '猪肉', 'ingredient'
  UNION ALL SELECT '大烩菜', '萝卜', 'ingredient'
  UNION ALL SELECT '大烩菜', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 528 山东酥肉：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '山东酥肉' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '山东酥肉', '家常菜', 'type'
  UNION ALL SELECT '山东酥肉', '鲜', 'taste'
  UNION ALL SELECT '山东酥肉', '高蛋白', 'health'
  UNION ALL SELECT '山东酥肉', '油炸', 'health'
  UNION ALL SELECT '山东酥肉', '开心', 'mood'
  UNION ALL SELECT '山东酥肉', '午餐', 'meal'
  UNION ALL SELECT '山东酥肉', '晚餐', 'meal'
  UNION ALL SELECT '山东酥肉', '猪肉', 'ingredient'
  UNION ALL SELECT '山东酥肉', '鸡蛋', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 529 炸藕盒：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '炸藕盒' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '炸藕盒', '小食', 'type'
  UNION ALL SELECT '炸藕盒', '鲜', 'taste'
  UNION ALL SELECT '炸藕盒', '油炸', 'health'
  UNION ALL SELECT '炸藕盒', '开心', 'mood'
  UNION ALL SELECT '炸藕盒', '下午茶', 'meal'
  UNION ALL SELECT '炸藕盒', '晚餐', 'meal'
  UNION ALL SELECT '炸藕盒', '猪肉', 'ingredient'
  UNION ALL SELECT '炸藕盒', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 530 炸茄盒：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '炸茄盒' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '炸茄盒', '小食', 'type'
  UNION ALL SELECT '炸茄盒', '鲜', 'taste'
  UNION ALL SELECT '炸茄盒', '油炸', 'health'
  UNION ALL SELECT '炸茄盒', '开心', 'mood'
  UNION ALL SELECT '炸茄盒', '晚餐', 'meal'
  UNION ALL SELECT '炸茄盒', '猪肉', 'ingredient'
  UNION ALL SELECT '炸茄盒', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 531 炸香椿鱼：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '炸香椿鱼' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '炸香椿鱼', '小食', 'type'
  UNION ALL SELECT '炸香椿鱼', '鲜', 'taste'
  UNION ALL SELECT '炸香椿鱼', '油炸', 'health'
  UNION ALL SELECT '炸香椿鱼', '蔬菜', 'health'
  UNION ALL SELECT '炸香椿鱼', '开心', 'mood'
  UNION ALL SELECT '炸香椿鱼', '晚餐', 'meal'
  UNION ALL SELECT '炸香椿鱼', '鸡蛋', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 532 香椿炒蛋：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '香椿炒蛋' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '香椿炒蛋', '家常菜', 'type'
  UNION ALL SELECT '香椿炒蛋', '鲜', 'taste'
  UNION ALL SELECT '香椿炒蛋', '高蛋白', 'health'
  UNION ALL SELECT '香椿炒蛋', '开心', 'mood'
  UNION ALL SELECT '香椿炒蛋', '早餐', 'meal'
  UNION ALL SELECT '香椿炒蛋', '午餐', 'meal'
  UNION ALL SELECT '香椿炒蛋', '晚餐', 'meal'
  UNION ALL SELECT '香椿炒蛋', '鸡蛋', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 533 韭菜炒鸡蛋：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '韭菜炒鸡蛋' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '韭菜炒鸡蛋', '家常菜', 'type'
  UNION ALL SELECT '韭菜炒鸡蛋', '鲜', 'taste'
  UNION ALL SELECT '韭菜炒鸡蛋', '高蛋白', 'health'
  UNION ALL SELECT '韭菜炒鸡蛋', '开心', 'mood'
  UNION ALL SELECT '韭菜炒鸡蛋', '早餐', 'meal'
  UNION ALL SELECT '韭菜炒鸡蛋', '午餐', 'meal'
  UNION ALL SELECT '韭菜炒鸡蛋', '晚餐', 'meal'
  UNION ALL SELECT '韭菜炒鸡蛋', '鸡蛋', 'ingredient'
  UNION ALL SELECT '韭菜炒鸡蛋', '韭菜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 534 大葱炒蛋：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '大葱炒蛋' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '大葱炒蛋', '家常菜', 'type'
  UNION ALL SELECT '大葱炒蛋', '鲜', 'taste'
  UNION ALL SELECT '大葱炒蛋', '高蛋白', 'health'
  UNION ALL SELECT '大葱炒蛋', '开心', 'mood'
  UNION ALL SELECT '大葱炒蛋', '早餐', 'meal'
  UNION ALL SELECT '大葱炒蛋', '午餐', 'meal'
  UNION ALL SELECT '大葱炒蛋', '鸡蛋', 'ingredient'
  UNION ALL SELECT '大葱炒蛋', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 535 山东葱烧豆腐：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '山东葱烧豆腐' AS dish_name, '北方' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '山东葱烧豆腐', '家常菜', 'type'
  UNION ALL SELECT '山东葱烧豆腐', '鲜', 'taste'
  UNION ALL SELECT '山东葱烧豆腐', '重口', 'taste'
  UNION ALL SELECT '山东葱烧豆腐', '高蛋白', 'health'
  UNION ALL SELECT '山东葱烧豆腐', '开心', 'mood'
  UNION ALL SELECT '山东葱烧豆腐', '午餐', 'meal'
  UNION ALL SELECT '山东葱烧豆腐', '晚餐', 'meal'
  UNION ALL SELECT '山东葱烧豆腐', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 536 溜肉段：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '溜肉段' AS dish_name, '东北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '溜肉段', '家常菜', 'type'
  UNION ALL SELECT '溜肉段', '鲜', 'taste'
  UNION ALL SELECT '溜肉段', '重口', 'taste'
  UNION ALL SELECT '溜肉段', '高蛋白', 'health'
  UNION ALL SELECT '溜肉段', '油炸', 'health'
  UNION ALL SELECT '溜肉段', '开心', 'mood'
  UNION ALL SELECT '溜肉段', '午餐', 'meal'
  UNION ALL SELECT '溜肉段', '晚餐', 'meal'
  UNION ALL SELECT '溜肉段', '猪肉', 'ingredient'
  UNION ALL SELECT '溜肉段', '青椒', 'ingredient'
  UNION ALL SELECT '溜肉段', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 537 拔丝地瓜：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '拔丝地瓜' AS dish_name, '东北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '拔丝地瓜', '甜品', 'type'
  UNION ALL SELECT '拔丝地瓜', '甜', 'taste'
  UNION ALL SELECT '拔丝地瓜', '油炸', 'health'
  UNION ALL SELECT '拔丝地瓜', '开心', 'mood'
  UNION ALL SELECT '拔丝地瓜', '午餐', 'meal'
  UNION ALL SELECT '拔丝地瓜', '晚餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 538 尖椒干豆腐：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '尖椒干豆腐' AS dish_name, '东北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '尖椒干豆腐', '家常菜', 'type'
  UNION ALL SELECT '尖椒干豆腐', '鲜', 'taste'
  UNION ALL SELECT '尖椒干豆腐', '辣', 'taste'
  UNION ALL SELECT '尖椒干豆腐', '高蛋白', 'health'
  UNION ALL SELECT '尖椒干豆腐', '开心', 'mood'
  UNION ALL SELECT '尖椒干豆腐', '午餐', 'meal'
  UNION ALL SELECT '尖椒干豆腐', '晚餐', 'meal'
  UNION ALL SELECT '尖椒干豆腐', '青椒', 'ingredient'
  UNION ALL SELECT '尖椒干豆腐', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 539 酱大骨：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '酱大骨' AS dish_name, '东北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '酱大骨', '家常菜', 'type'
  UNION ALL SELECT '酱大骨', '重口', 'taste'
  UNION ALL SELECT '酱大骨', '鲜', 'taste'
  UNION ALL SELECT '酱大骨', '高蛋白', 'health'
  UNION ALL SELECT '酱大骨', '想犒劳自己', 'mood'
  UNION ALL SELECT '酱大骨', '午餐', 'meal'
  UNION ALL SELECT '酱大骨', '晚餐', 'meal'
  UNION ALL SELECT '酱大骨', '猪肉', 'ingredient'
  UNION ALL SELECT '酱大骨', '姜', 'ingredient'
  UNION ALL SELECT '酱大骨', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 540 汆白肉：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '汆白肉' AS dish_name, '东北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '汆白肉', '汤', 'type'
  UNION ALL SELECT '汆白肉', '鲜', 'taste'
  UNION ALL SELECT '汆白肉', '清淡', 'taste'
  UNION ALL SELECT '汆白肉', '高蛋白', 'health'
  UNION ALL SELECT '汆白肉', '开心', 'mood'
  UNION ALL SELECT '汆白肉', '午餐', 'meal'
  UNION ALL SELECT '汆白肉', '晚餐', 'meal'
  UNION ALL SELECT '汆白肉', '猪肉', 'ingredient'
  UNION ALL SELECT '汆白肉', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 541 血肠：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '血肠' AS dish_name, '东北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '血肠', '小食', 'type'
  UNION ALL SELECT '血肠', '鲜', 'taste'
  UNION ALL SELECT '血肠', '重口', 'taste'
  UNION ALL SELECT '血肠', '高蛋白', 'health'
  UNION ALL SELECT '血肠', '开心', 'mood'
  UNION ALL SELECT '血肠', '午餐', 'meal'
  UNION ALL SELECT '血肠', '晚餐', 'meal'
  UNION ALL SELECT '血肠', '内脏', 'ingredient'
  UNION ALL SELECT '血肠', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 542 杀猪菜：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '杀猪菜' AS dish_name, '东北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '杀猪菜', '家常菜', 'type'
  UNION ALL SELECT '杀猪菜', '鲜', 'taste'
  UNION ALL SELECT '杀猪菜', '重口', 'taste'
  UNION ALL SELECT '杀猪菜', '高蛋白', 'health'
  UNION ALL SELECT '杀猪菜', '想犒劳自己', 'mood'
  UNION ALL SELECT '杀猪菜', '午餐', 'meal'
  UNION ALL SELECT '杀猪菜', '晚餐', 'meal'
  UNION ALL SELECT '杀猪菜', '猪肉', 'ingredient'
  UNION ALL SELECT '杀猪菜', '内脏', 'ingredient'
  UNION ALL SELECT '杀猪菜', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 543 东北一锅出：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '东北一锅出' AS dish_name, '东北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '东北一锅出', '家常菜', 'type'
  UNION ALL SELECT '东北一锅出', '鲜', 'taste'
  UNION ALL SELECT '东北一锅出', '重口', 'taste'
  UNION ALL SELECT '东北一锅出', '开心', 'mood'
  UNION ALL SELECT '东北一锅出', '午餐', 'meal'
  UNION ALL SELECT '东北一锅出', '晚餐', 'meal'
  UNION ALL SELECT '东北一锅出', '猪肉', 'ingredient'
  UNION ALL SELECT '东北一锅出', '青椒', 'ingredient'
  UNION ALL SELECT '东北一锅出', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 544 铁锅炖大鹅：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '铁锅炖大鹅' AS dish_name, '东北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '铁锅炖大鹅', '家常菜', 'type'
  UNION ALL SELECT '铁锅炖大鹅', '鲜', 'taste'
  UNION ALL SELECT '铁锅炖大鹅', '重口', 'taste'
  UNION ALL SELECT '铁锅炖大鹅', '高蛋白', 'health'
  UNION ALL SELECT '铁锅炖大鹅', '想犒劳自己', 'mood'
  UNION ALL SELECT '铁锅炖大鹅', '午餐', 'meal'
  UNION ALL SELECT '铁锅炖大鹅', '晚餐', 'meal'
  UNION ALL SELECT '铁锅炖大鹅', '姜', 'ingredient'
  UNION ALL SELECT '铁锅炖大鹅', '葱', 'ingredient'
  UNION ALL SELECT '铁锅炖大鹅', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 545 铁锅炖鱼：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '铁锅炖鱼' AS dish_name, '东北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '铁锅炖鱼', '家常菜', 'type'
  UNION ALL SELECT '铁锅炖鱼', '鲜', 'taste'
  UNION ALL SELECT '铁锅炖鱼', '重口', 'taste'
  UNION ALL SELECT '铁锅炖鱼', '高蛋白', 'health'
  UNION ALL SELECT '铁锅炖鱼', '想犒劳自己', 'mood'
  UNION ALL SELECT '铁锅炖鱼', '午餐', 'meal'
  UNION ALL SELECT '铁锅炖鱼', '晚餐', 'meal'
  UNION ALL SELECT '铁锅炖鱼', '海鲜', 'ingredient'
  UNION ALL SELECT '铁锅炖鱼', '姜', 'ingredient'
  UNION ALL SELECT '铁锅炖鱼', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 546 得莫利炖鱼：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '得莫利炖鱼' AS dish_name, '东北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '得莫利炖鱼', '家常菜', 'type'
  UNION ALL SELECT '得莫利炖鱼', '鲜', 'taste'
  UNION ALL SELECT '得莫利炖鱼', '高蛋白', 'health'
  UNION ALL SELECT '得莫利炖鱼', '开心', 'mood'
  UNION ALL SELECT '得莫利炖鱼', '午餐', 'meal'
  UNION ALL SELECT '得莫利炖鱼', '晚餐', 'meal'
  UNION ALL SELECT '得莫利炖鱼', '海鲜', 'ingredient'
  UNION ALL SELECT '得莫利炖鱼', '姜', 'ingredient'
  UNION ALL SELECT '得莫利炖鱼', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 547 排骨炖豆角：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '排骨炖豆角' AS dish_name, '东北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '排骨炖豆角', '家常菜', 'type'
  UNION ALL SELECT '排骨炖豆角', '鲜', 'taste'
  UNION ALL SELECT '排骨炖豆角', '重口', 'taste'
  UNION ALL SELECT '排骨炖豆角', '高蛋白', 'health'
  UNION ALL SELECT '排骨炖豆角', '开心', 'mood'
  UNION ALL SELECT '排骨炖豆角', '午餐', 'meal'
  UNION ALL SELECT '排骨炖豆角', '晚餐', 'meal'
  UNION ALL SELECT '排骨炖豆角', '猪肉', 'ingredient'
  UNION ALL SELECT '排骨炖豆角', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 548 排骨炖土豆：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '排骨炖土豆' AS dish_name, '东北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '排骨炖土豆', '家常菜', 'type'
  UNION ALL SELECT '排骨炖土豆', '鲜', 'taste'
  UNION ALL SELECT '排骨炖土豆', '重口', 'taste'
  UNION ALL SELECT '排骨炖土豆', '高蛋白', 'health'
  UNION ALL SELECT '排骨炖土豆', '开心', 'mood'
  UNION ALL SELECT '排骨炖土豆', '午餐', 'meal'
  UNION ALL SELECT '排骨炖土豆', '晚餐', 'meal'
  UNION ALL SELECT '排骨炖土豆', '猪肉', 'ingredient'
  UNION ALL SELECT '排骨炖土豆', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 549 酸菜粉条：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '酸菜粉条' AS dish_name, '东北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '酸菜粉条', '家常菜', 'type'
  UNION ALL SELECT '酸菜粉条', '重口', 'taste'
  UNION ALL SELECT '酸菜粉条', '鲜', 'taste'
  UNION ALL SELECT '酸菜粉条', '蔬菜', 'health'
  UNION ALL SELECT '酸菜粉条', '开心', 'mood'
  UNION ALL SELECT '酸菜粉条', '午餐', 'meal'
  UNION ALL SELECT '酸菜粉条', '晚餐', 'meal'
  UNION ALL SELECT '酸菜粉条', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 550 酸菜排骨汤：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '酸菜排骨汤' AS dish_name, '东北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '酸菜排骨汤', '汤', 'type'
  UNION ALL SELECT '酸菜排骨汤', '清淡', 'taste'
  UNION ALL SELECT '酸菜排骨汤', '鲜', 'taste'
  UNION ALL SELECT '酸菜排骨汤', '高蛋白', 'health'
  UNION ALL SELECT '酸菜排骨汤', '开心', 'mood'
  UNION ALL SELECT '酸菜排骨汤', '疲惫', 'mood'
  UNION ALL SELECT '酸菜排骨汤', '午餐', 'meal'
  UNION ALL SELECT '酸菜排骨汤', '晚餐', 'meal'
  UNION ALL SELECT '酸菜排骨汤', '猪肉', 'ingredient'
  UNION ALL SELECT '酸菜排骨汤', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 551 豆角炖土豆：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '豆角炖土豆' AS dish_name, '东北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '豆角炖土豆', '家常菜', 'type'
  UNION ALL SELECT '豆角炖土豆', '鲜', 'taste'
  UNION ALL SELECT '豆角炖土豆', '蔬菜', 'health'
  UNION ALL SELECT '豆角炖土豆', '开心', 'mood'
  UNION ALL SELECT '豆角炖土豆', '午餐', 'meal'
  UNION ALL SELECT '豆角炖土豆', '晚餐', 'meal'
  UNION ALL SELECT '豆角炖土豆', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 552 茄子炖土豆：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '茄子炖土豆' AS dish_name, '东北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '茄子炖土豆', '家常菜', 'type'
  UNION ALL SELECT '茄子炖土豆', '鲜', 'taste'
  UNION ALL SELECT '茄子炖土豆', '蔬菜', 'health'
  UNION ALL SELECT '茄子炖土豆', '开心', 'mood'
  UNION ALL SELECT '茄子炖土豆', '没胃口', 'mood'
  UNION ALL SELECT '茄子炖土豆', '午餐', 'meal'
  UNION ALL SELECT '茄子炖土豆', '晚餐', 'meal'
  UNION ALL SELECT '茄子炖土豆', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 553 雪里蕻炖豆腐：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '雪里蕻炖豆腐' AS dish_name, '东北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '雪里蕻炖豆腐', '家常菜', 'type'
  UNION ALL SELECT '雪里蕻炖豆腐', '鲜', 'taste'
  UNION ALL SELECT '雪里蕻炖豆腐', '清淡', 'taste'
  UNION ALL SELECT '雪里蕻炖豆腐', '高蛋白', 'health'
  UNION ALL SELECT '雪里蕻炖豆腐', '平静', 'mood'
  UNION ALL SELECT '雪里蕻炖豆腐', '午餐', 'meal'
  UNION ALL SELECT '雪里蕻炖豆腐', '晚餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 554 白菜炖冻豆腐：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '白菜炖冻豆腐' AS dish_name, '东北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '白菜炖冻豆腐', '家常菜', 'type'
  UNION ALL SELECT '白菜炖冻豆腐', '清淡', 'taste'
  UNION ALL SELECT '白菜炖冻豆腐', '鲜', 'taste'
  UNION ALL SELECT '白菜炖冻豆腐', '高蛋白', 'health'
  UNION ALL SELECT '白菜炖冻豆腐', '平静', 'mood'
  UNION ALL SELECT '白菜炖冻豆腐', '疲惫', 'mood'
  UNION ALL SELECT '白菜炖冻豆腐', '午餐', 'meal'
  UNION ALL SELECT '白菜炖冻豆腐', '晚餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 555 鲶鱼炖茄子：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '鲶鱼炖茄子' AS dish_name, '东北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '鲶鱼炖茄子', '家常菜', 'type'
  UNION ALL SELECT '鲶鱼炖茄子', '鲜', 'taste'
  UNION ALL SELECT '鲶鱼炖茄子', '高蛋白', 'health'
  UNION ALL SELECT '鲶鱼炖茄子', '开心', 'mood'
  UNION ALL SELECT '鲶鱼炖茄子', '午餐', 'meal'
  UNION ALL SELECT '鲶鱼炖茄子', '晚餐', 'meal'
  UNION ALL SELECT '鲶鱼炖茄子', '海鲜', 'ingredient'
  UNION ALL SELECT '鲶鱼炖茄子', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 556 蘸酱菜：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '蘸酱菜' AS dish_name, '东北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '蘸酱菜', '凉菜', 'type'
  UNION ALL SELECT '蘸酱菜', '鲜', 'taste'
  UNION ALL SELECT '蘸酱菜', '重口', 'taste'
  UNION ALL SELECT '蘸酱菜', '蔬菜', 'health'
  UNION ALL SELECT '蘸酱菜', '开心', 'mood'
  UNION ALL SELECT '蘸酱菜', '没胃口', 'mood'
  UNION ALL SELECT '蘸酱菜', '午餐', 'meal'
  UNION ALL SELECT '蘸酱菜', '晚餐', 'meal'
  UNION ALL SELECT '蘸酱菜', '葱', 'ingredient'
  UNION ALL SELECT '蘸酱菜', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 557 老虎菜：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '老虎菜' AS dish_name, '东北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '老虎菜', '凉菜', 'type'
  UNION ALL SELECT '老虎菜', '辣', 'taste'
  UNION ALL SELECT '老虎菜', '重口', 'taste'
  UNION ALL SELECT '老虎菜', '蔬菜', 'health'
  UNION ALL SELECT '老虎菜', '没胃口', 'mood'
  UNION ALL SELECT '老虎菜', '开心', 'mood'
  UNION ALL SELECT '老虎菜', '午餐', 'meal'
  UNION ALL SELECT '老虎菜', '晚餐', 'meal'
  UNION ALL SELECT '老虎菜', '青椒', 'ingredient'
  UNION ALL SELECT '老虎菜', '香菜', 'ingredient'
  UNION ALL SELECT '老虎菜', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 558 东北大拌菜：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '东北大拌菜' AS dish_name, '东北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '东北大拌菜', '凉菜', 'type'
  UNION ALL SELECT '东北大拌菜', '酸甜', 'taste'
  UNION ALL SELECT '东北大拌菜', '清淡', 'taste'
  UNION ALL SELECT '东北大拌菜', '蔬菜', 'health'
  UNION ALL SELECT '东北大拌菜', '开心', 'mood'
  UNION ALL SELECT '东北大拌菜', '没胃口', 'mood'
  UNION ALL SELECT '东北大拌菜', '午餐', 'meal'
  UNION ALL SELECT '东北大拌菜', '晚餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 559 皮冻：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '皮冻' AS dish_name, '东北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '皮冻', '凉菜', 'type'
  UNION ALL SELECT '皮冻', '鲜', 'taste'
  UNION ALL SELECT '皮冻', '重口', 'taste'
  UNION ALL SELECT '皮冻', '高蛋白', 'health'
  UNION ALL SELECT '皮冻', '开心', 'mood'
  UNION ALL SELECT '皮冻', '午餐', 'meal'
  UNION ALL SELECT '皮冻', '晚餐', 'meal'
  UNION ALL SELECT '皮冻', '猪肉', 'ingredient'
  UNION ALL SELECT '皮冻', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 560 哈尔滨红肠：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '哈尔滨红肠' AS dish_name, '东北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '哈尔滨红肠', '小食', 'type'
  UNION ALL SELECT '哈尔滨红肠', '鲜', 'taste'
  UNION ALL SELECT '哈尔滨红肠', '重口', 'taste'
  UNION ALL SELECT '哈尔滨红肠', '高蛋白', 'health'
  UNION ALL SELECT '哈尔滨红肠', '开心', 'mood'
  UNION ALL SELECT '哈尔滨红肠', '午餐', 'meal'
  UNION ALL SELECT '哈尔滨红肠', '晚餐', 'meal'
  UNION ALL SELECT '哈尔滨红肠', '下午茶', 'meal'
  UNION ALL SELECT '哈尔滨红肠', '猪肉', 'ingredient'
  UNION ALL SELECT '哈尔滨红肠', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 561 松仁小肚：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '松仁小肚' AS dish_name, '东北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '松仁小肚', '凉菜', 'type'
  UNION ALL SELECT '松仁小肚', '鲜', 'taste'
  UNION ALL SELECT '松仁小肚', '重口', 'taste'
  UNION ALL SELECT '松仁小肚', '高蛋白', 'health'
  UNION ALL SELECT '松仁小肚', '开心', 'mood'
  UNION ALL SELECT '松仁小肚', '午餐', 'meal'
  UNION ALL SELECT '松仁小肚', '晚餐', 'meal'
  UNION ALL SELECT '松仁小肚', '猪肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 562 风干肠：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '风干肠' AS dish_name, '东北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '风干肠', '凉菜', 'type'
  UNION ALL SELECT '风干肠', '鲜', 'taste'
  UNION ALL SELECT '风干肠', '重口', 'taste'
  UNION ALL SELECT '风干肠', '高蛋白', 'health'
  UNION ALL SELECT '风干肠', '开心', 'mood'
  UNION ALL SELECT '风干肠', '想犒劳自己', 'mood'
  UNION ALL SELECT '风干肠', '午餐', 'meal'
  UNION ALL SELECT '风干肠', '晚餐', 'meal'
  UNION ALL SELECT '风干肠', '猪肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 563 熏鸡：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '熏鸡' AS dish_name, '东北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '熏鸡', '凉菜', 'type'
  UNION ALL SELECT '熏鸡', '鲜', 'taste'
  UNION ALL SELECT '熏鸡', '重口', 'taste'
  UNION ALL SELECT '熏鸡', '高蛋白', 'health'
  UNION ALL SELECT '熏鸡', '开心', 'mood'
  UNION ALL SELECT '熏鸡', '午餐', 'meal'
  UNION ALL SELECT '熏鸡', '晚餐', 'meal'
  UNION ALL SELECT '熏鸡', '姜', 'ingredient'
  UNION ALL SELECT '熏鸡', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 564 黏豆包：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '黏豆包' AS dish_name, '东北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '黏豆包', '小食', 'type'
  UNION ALL SELECT '黏豆包', '甜', 'taste'
  UNION ALL SELECT '黏豆包', '开心', 'mood'
  UNION ALL SELECT '黏豆包', '早餐', 'meal'
  UNION ALL SELECT '黏豆包', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 565 东北粘火勺：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '东北粘火勺' AS dish_name, '东北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '东北粘火勺', '小食', 'type'
  UNION ALL SELECT '东北粘火勺', '甜', 'taste'
  UNION ALL SELECT '东北粘火勺', '开心', 'mood'
  UNION ALL SELECT '东北粘火勺', '早餐', 'meal'
  UNION ALL SELECT '东北粘火勺', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 566 打糕：5 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '打糕' AS dish_name, '东北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '打糕', '小食', 'type'
  UNION ALL SELECT '打糕', '甜', 'taste'
  UNION ALL SELECT '打糕', '开心', 'mood'
  UNION ALL SELECT '打糕', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 567 米肠：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '米肠' AS dish_name, '东北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '米肠', '小食', 'type'
  UNION ALL SELECT '米肠', '鲜', 'taste'
  UNION ALL SELECT '米肠', '重口', 'taste'
  UNION ALL SELECT '米肠', '高蛋白', 'health'
  UNION ALL SELECT '米肠', '开心', 'mood'
  UNION ALL SELECT '米肠', '午餐', 'meal'
  UNION ALL SELECT '米肠', '晚餐', 'meal'
  UNION ALL SELECT '米肠', '内脏', 'ingredient'
  UNION ALL SELECT '米肠', '猪肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 568 延吉冷面：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '延吉冷面' AS dish_name, '东北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '延吉冷面', '面', 'type'
  UNION ALL SELECT '延吉冷面', '酸甜', 'taste'
  UNION ALL SELECT '延吉冷面', '清淡', 'taste'
  UNION ALL SELECT '延吉冷面', '开心', 'mood'
  UNION ALL SELECT '延吉冷面', '没胃口', 'mood'
  UNION ALL SELECT '延吉冷面', '午餐', 'meal'
  UNION ALL SELECT '延吉冷面', '晚餐', 'meal'
  UNION ALL SELECT '延吉冷面', '牛羊肉', 'ingredient'
  UNION ALL SELECT '延吉冷面', '鸡蛋', 'ingredient'
  UNION ALL SELECT '延吉冷面', '萝卜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 569 大碴子粥：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '大碴子粥' AS dish_name, '东北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '大碴子粥', '粥', 'type'
  UNION ALL SELECT '大碴子粥', '清淡', 'taste'
  UNION ALL SELECT '大碴子粥', '低脂', 'health'
  UNION ALL SELECT '大碴子粥', '平静', 'mood'
  UNION ALL SELECT '大碴子粥', '疲惫', 'mood'
  UNION ALL SELECT '大碴子粥', '早餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 570 玉米粥：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '玉米粥' AS dish_name, '东北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '玉米粥', '粥', 'type'
  UNION ALL SELECT '玉米粥', '清淡', 'taste'
  UNION ALL SELECT '玉米粥', '甜', 'taste'
  UNION ALL SELECT '玉米粥', '低脂', 'health'
  UNION ALL SELECT '玉米粥', '平静', 'mood'
  UNION ALL SELECT '玉米粥', '没胃口', 'mood'
  UNION ALL SELECT '玉米粥', '早餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 571 高粱米粥：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '高粱米粥' AS dish_name, '东北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '高粱米粥', '粥', 'type'
  UNION ALL SELECT '高粱米粥', '清淡', 'taste'
  UNION ALL SELECT '高粱米粥', '低脂', 'health'
  UNION ALL SELECT '高粱米粥', '平静', 'mood'
  UNION ALL SELECT '高粱米粥', '早餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 572 窝头：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '窝头' AS dish_name, '东北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '窝头', '小食', 'type'
  UNION ALL SELECT '窝头', '鲜', 'taste'
  UNION ALL SELECT '窝头', '清淡', 'taste'
  UNION ALL SELECT '窝头', '开心', 'mood'
  UNION ALL SELECT '窝头', '早餐', 'meal'
  UNION ALL SELECT '窝头', '午餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 573 菜团子：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '菜团子' AS dish_name, '东北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '菜团子', '小食', 'type'
  UNION ALL SELECT '菜团子', '鲜', 'taste'
  UNION ALL SELECT '菜团子', '清淡', 'taste'
  UNION ALL SELECT '菜团子', '蔬菜', 'health'
  UNION ALL SELECT '菜团子', '开心', 'mood'
  UNION ALL SELECT '菜团子', '早餐', 'meal'
  UNION ALL SELECT '菜团子', '午餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 574 酸菜蒸饺：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '酸菜蒸饺' AS dish_name, '东北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '酸菜蒸饺', '小食', 'type'
  UNION ALL SELECT '酸菜蒸饺', '鲜', 'taste'
  UNION ALL SELECT '酸菜蒸饺', '高蛋白', 'health'
  UNION ALL SELECT '酸菜蒸饺', '开心', 'mood'
  UNION ALL SELECT '酸菜蒸饺', '午餐', 'meal'
  UNION ALL SELECT '酸菜蒸饺', '晚餐', 'meal'
  UNION ALL SELECT '酸菜蒸饺', '猪肉', 'ingredient'
  UNION ALL SELECT '酸菜蒸饺', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 575 粘玉米：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '粘玉米' AS dish_name, '东北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '粘玉米', '小食', 'type'
  UNION ALL SELECT '粘玉米', '甜', 'taste'
  UNION ALL SELECT '粘玉米', '清淡', 'taste'
  UNION ALL SELECT '粘玉米', '蔬菜', 'health'
  UNION ALL SELECT '粘玉米', '开心', 'mood'
  UNION ALL SELECT '粘玉米', '早餐', 'meal'
  UNION ALL SELECT '粘玉米', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 576 大煎饼：5 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '大煎饼' AS dish_name, '东北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '大煎饼', '饼', 'type'
  UNION ALL SELECT '大煎饼', '鲜', 'taste'
  UNION ALL SELECT '大煎饼', '开心', 'mood'
  UNION ALL SELECT '大煎饼', '早餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 577 鸡蛋糕：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '鸡蛋糕' AS dish_name, '东北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '鸡蛋糕', '小食', 'type'
  UNION ALL SELECT '鸡蛋糕', '鲜', 'taste'
  UNION ALL SELECT '鸡蛋糕', '高蛋白', 'health'
  UNION ALL SELECT '鸡蛋糕', '没胃口', 'mood'
  UNION ALL SELECT '鸡蛋糕', '疲惫', 'mood'
  UNION ALL SELECT '鸡蛋糕', '早餐', 'meal'
  UNION ALL SELECT '鸡蛋糕', '午餐', 'meal'
  UNION ALL SELECT '鸡蛋糕', '鸡蛋', 'ingredient'
  UNION ALL SELECT '鸡蛋糕', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 578 东北酸菜火锅：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '东北酸菜火锅' AS dish_name, '东北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '东北酸菜火锅', '火锅', 'type'
  UNION ALL SELECT '东北酸菜火锅', '鲜', 'taste'
  UNION ALL SELECT '东北酸菜火锅', '重口', 'taste'
  UNION ALL SELECT '东北酸菜火锅', '高蛋白', 'health'
  UNION ALL SELECT '东北酸菜火锅', '想犒劳自己', 'mood'
  UNION ALL SELECT '东北酸菜火锅', '晚餐', 'meal'
  UNION ALL SELECT '东北酸菜火锅', '猪肉', 'ingredient'
  UNION ALL SELECT '东北酸菜火锅', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 579 烤鸡架：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '烤鸡架' AS dish_name, '东北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '烤鸡架', '烧烤', 'type'
  UNION ALL SELECT '烤鸡架', '鲜', 'taste'
  UNION ALL SELECT '烤鸡架', '重口', 'taste'
  UNION ALL SELECT '烤鸡架', '高蛋白', 'health'
  UNION ALL SELECT '烤鸡架', '开心', 'mood'
  UNION ALL SELECT '烤鸡架', '想解压', 'mood'
  UNION ALL SELECT '烤鸡架', '晚餐', 'meal'
  UNION ALL SELECT '烤鸡架', '夜宵', 'meal'
  UNION ALL SELECT '烤鸡架', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 580 烤肠：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '烤肠' AS dish_name, '东北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '烤肠', '烧烤', 'type'
  UNION ALL SELECT '烤肠', '鲜', 'taste'
  UNION ALL SELECT '烤肠', '重口', 'taste'
  UNION ALL SELECT '烤肠', '开心', 'mood'
  UNION ALL SELECT '烤肠', '下午茶', 'meal'
  UNION ALL SELECT '烤肠', '夜宵', 'meal'
  UNION ALL SELECT '烤肠', '猪肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 581 裤带面：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '裤带面' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '裤带面', '面', 'type'
  UNION ALL SELECT '裤带面', '鲜', 'taste'
  UNION ALL SELECT '裤带面', '重口', 'taste'
  UNION ALL SELECT '裤带面', '辣', 'taste'
  UNION ALL SELECT '裤带面', '开心', 'mood'
  UNION ALL SELECT '裤带面', '午餐', 'meal'
  UNION ALL SELECT '裤带面', '晚餐', 'meal'
  UNION ALL SELECT '裤带面', '蒜', 'ingredient'
  UNION ALL SELECT '裤带面', '青椒', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 582 酿皮：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '酿皮' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '酿皮', '凉菜', 'type'
  UNION ALL SELECT '酿皮', '辣', 'taste'
  UNION ALL SELECT '酿皮', '重口', 'taste'
  UNION ALL SELECT '酿皮', '没胃口', 'mood'
  UNION ALL SELECT '酿皮', '午餐', 'meal'
  UNION ALL SELECT '酿皮', '晚餐', 'meal'
  UNION ALL SELECT '酿皮', '花生', 'ingredient'
  UNION ALL SELECT '酿皮', '蒜', 'ingredient'
  UNION ALL SELECT '酿皮', '香菜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 583 水盆羊肉：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '水盆羊肉' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '水盆羊肉', '汤', 'type'
  UNION ALL SELECT '水盆羊肉', '鲜', 'taste'
  UNION ALL SELECT '水盆羊肉', '清淡', 'taste'
  UNION ALL SELECT '水盆羊肉', '高蛋白', 'health'
  UNION ALL SELECT '水盆羊肉', '开心', 'mood'
  UNION ALL SELECT '水盆羊肉', '午餐', 'meal'
  UNION ALL SELECT '水盆羊肉', '晚餐', 'meal'
  UNION ALL SELECT '水盆羊肉', '牛羊肉', 'ingredient'
  UNION ALL SELECT '水盆羊肉', '香菜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 584 葫芦头泡馍：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '葫芦头泡馍' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '葫芦头泡馍', '汤', 'type'
  UNION ALL SELECT '葫芦头泡馍', '鲜', 'taste'
  UNION ALL SELECT '葫芦头泡馍', '重口', 'taste'
  UNION ALL SELECT '葫芦头泡馍', '高蛋白', 'health'
  UNION ALL SELECT '葫芦头泡馍', '想犒劳自己', 'mood'
  UNION ALL SELECT '葫芦头泡馍', '午餐', 'meal'
  UNION ALL SELECT '葫芦头泡馍', '晚餐', 'meal'
  UNION ALL SELECT '葫芦头泡馍', '猪肉', 'ingredient'
  UNION ALL SELECT '葫芦头泡馍', '内脏', 'ingredient'
  UNION ALL SELECT '葫芦头泡馍', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 585 小炒泡馍：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '小炒泡馍' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '小炒泡馍', '家常菜', 'type'
  UNION ALL SELECT '小炒泡馍', '鲜', 'taste'
  UNION ALL SELECT '小炒泡馍', '重口', 'taste'
  UNION ALL SELECT '小炒泡馍', '高蛋白', 'health'
  UNION ALL SELECT '小炒泡馍', '开心', 'mood'
  UNION ALL SELECT '小炒泡馍', '午餐', 'meal'
  UNION ALL SELECT '小炒泡馍', '晚餐', 'meal'
  UNION ALL SELECT '小炒泡馍', '牛羊肉', 'ingredient'
  UNION ALL SELECT '小炒泡馍', '蒜', 'ingredient'
  UNION ALL SELECT '小炒泡馍', '香菜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 586 牛肉泡馍：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '牛肉泡馍' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '牛肉泡馍', '汤', 'type'
  UNION ALL SELECT '牛肉泡馍', '鲜', 'taste'
  UNION ALL SELECT '牛肉泡馍', '高蛋白', 'health'
  UNION ALL SELECT '牛肉泡馍', '开心', 'mood'
  UNION ALL SELECT '牛肉泡馍', '午餐', 'meal'
  UNION ALL SELECT '牛肉泡馍', '晚餐', 'meal'
  UNION ALL SELECT '牛肉泡馍', '牛羊肉', 'ingredient'
  UNION ALL SELECT '牛肉泡馍', '香菜', 'ingredient'
  UNION ALL SELECT '牛肉泡馍', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 587 粉汤羊血：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '粉汤羊血' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '粉汤羊血', '汤', 'type'
  UNION ALL SELECT '粉汤羊血', '鲜', 'taste'
  UNION ALL SELECT '粉汤羊血', '辣', 'taste'
  UNION ALL SELECT '粉汤羊血', '高蛋白', 'health'
  UNION ALL SELECT '粉汤羊血', '开心', 'mood'
  UNION ALL SELECT '粉汤羊血', '午餐', 'meal'
  UNION ALL SELECT '粉汤羊血', '晚餐', 'meal'
  UNION ALL SELECT '粉汤羊血', '内脏', 'ingredient'
  UNION ALL SELECT '粉汤羊血', '香菜', 'ingredient'
  UNION ALL SELECT '粉汤羊血', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 588 陕西油糕：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '陕西油糕' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '陕西油糕', '小食', 'type'
  UNION ALL SELECT '陕西油糕', '甜', 'taste'
  UNION ALL SELECT '陕西油糕', '油炸', 'health'
  UNION ALL SELECT '陕西油糕', '开心', 'mood'
  UNION ALL SELECT '陕西油糕', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 589 甑糕：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '甑糕' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '甑糕', '甜品', 'type'
  UNION ALL SELECT '甑糕', '甜', 'taste'
  UNION ALL SELECT '甑糕', '开心', 'mood'
  UNION ALL SELECT '甑糕', '早餐', 'meal'
  UNION ALL SELECT '甑糕', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 590 镜糕：5 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '镜糕' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '镜糕', '甜品', 'type'
  UNION ALL SELECT '镜糕', '甜', 'taste'
  UNION ALL SELECT '镜糕', '开心', 'mood'
  UNION ALL SELECT '镜糕', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 591 柿子饼：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '柿子饼' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '柿子饼', '饼', 'type'
  UNION ALL SELECT '柿子饼', '甜', 'taste'
  UNION ALL SELECT '柿子饼', '油炸', 'health'
  UNION ALL SELECT '柿子饼', '开心', 'mood'
  UNION ALL SELECT '柿子饼', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 592 浆水鱼鱼：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '浆水鱼鱼' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '浆水鱼鱼', '小食', 'type'
  UNION ALL SELECT '浆水鱼鱼', '酸甜', 'taste'
  UNION ALL SELECT '浆水鱼鱼', '清淡', 'taste'
  UNION ALL SELECT '浆水鱼鱼', '低脂', 'health'
  UNION ALL SELECT '浆水鱼鱼', '没胃口', 'mood'
  UNION ALL SELECT '浆水鱼鱼', '午餐', 'meal'
  UNION ALL SELECT '浆水鱼鱼', '晚餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 593 搅团：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '搅团' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '搅团', '小食', 'type'
  UNION ALL SELECT '搅团', '酸甜', 'taste'
  UNION ALL SELECT '搅团', '辣', 'taste'
  UNION ALL SELECT '搅团', '低脂', 'health'
  UNION ALL SELECT '搅团', '没胃口', 'mood'
  UNION ALL SELECT '搅团', '午餐', 'meal'
  UNION ALL SELECT '搅团', '晚餐', 'meal'
  UNION ALL SELECT '搅团', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 594 荞面饸饹：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '荞面饸饹' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '荞面饸饹', '面', 'type'
  UNION ALL SELECT '荞面饸饹', '鲜', 'taste'
  UNION ALL SELECT '荞面饸饹', '辣', 'taste'
  UNION ALL SELECT '荞面饸饹', '没胃口', 'mood'
  UNION ALL SELECT '荞面饸饹', '午餐', 'meal'
  UNION ALL SELECT '荞面饸饹', '晚餐', 'meal'
  UNION ALL SELECT '荞面饸饹', '蒜', 'ingredient'
  UNION ALL SELECT '荞面饸饹', '香菜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 595 洋芋擦擦：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '洋芋擦擦' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '洋芋擦擦', '小食', 'type'
  UNION ALL SELECT '洋芋擦擦', '鲜', 'taste'
  UNION ALL SELECT '洋芋擦擦', '辣', 'taste'
  UNION ALL SELECT '洋芋擦擦', '蔬菜', 'health'
  UNION ALL SELECT '洋芋擦擦', '开心', 'mood'
  UNION ALL SELECT '洋芋擦擦', '午餐', 'meal'
  UNION ALL SELECT '洋芋擦擦', '晚餐', 'meal'
  UNION ALL SELECT '洋芋擦擦', '蒜', 'ingredient'
  UNION ALL SELECT '洋芋擦擦', '青椒', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 596 陕西锅盔：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '陕西锅盔' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '陕西锅盔', '饼', 'type'
  UNION ALL SELECT '陕西锅盔', '鲜', 'taste'
  UNION ALL SELECT '陕西锅盔', '重口', 'taste'
  UNION ALL SELECT '陕西锅盔', '开心', 'mood'
  UNION ALL SELECT '陕西锅盔', '早餐', 'meal'
  UNION ALL SELECT '陕西锅盔', '午餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 597 千层油酥饼：5 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '千层油酥饼' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '千层油酥饼', '饼', 'type'
  UNION ALL SELECT '千层油酥饼', '甜', 'taste'
  UNION ALL SELECT '千层油酥饼', '开心', 'mood'
  UNION ALL SELECT '千层油酥饼', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 598 酸汤水饺：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '酸汤水饺' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '酸汤水饺', '小食', 'type'
  UNION ALL SELECT '酸汤水饺', '酸甜', 'taste'
  UNION ALL SELECT '酸汤水饺', '辣', 'taste'
  UNION ALL SELECT '酸汤水饺', '开心', 'mood'
  UNION ALL SELECT '酸汤水饺', '午餐', 'meal'
  UNION ALL SELECT '酸汤水饺', '晚餐', 'meal'
  UNION ALL SELECT '酸汤水饺', '牛羊肉', 'ingredient'
  UNION ALL SELECT '酸汤水饺', '香菜', 'ingredient'
  UNION ALL SELECT '酸汤水饺', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 599 甘肃炒炮仗：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '甘肃炒炮仗' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '甘肃炒炮仗', '面', 'type'
  UNION ALL SELECT '甘肃炒炮仗', '鲜', 'taste'
  UNION ALL SELECT '甘肃炒炮仗', '辣', 'taste'
  UNION ALL SELECT '甘肃炒炮仗', '开心', 'mood'
  UNION ALL SELECT '甘肃炒炮仗', '午餐', 'meal'
  UNION ALL SELECT '甘肃炒炮仗', '晚餐', 'meal'
  UNION ALL SELECT '甘肃炒炮仗', '牛羊肉', 'ingredient'
  UNION ALL SELECT '甘肃炒炮仗', '青椒', 'ingredient'
  UNION ALL SELECT '甘肃炒炮仗', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 600 张掖搓鱼面：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '张掖搓鱼面' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '张掖搓鱼面', '面', 'type'
  UNION ALL SELECT '张掖搓鱼面', '鲜', 'taste'
  UNION ALL SELECT '张掖搓鱼面', '辣', 'taste'
  UNION ALL SELECT '张掖搓鱼面', '开心', 'mood'
  UNION ALL SELECT '张掖搓鱼面', '午餐', 'meal'
  UNION ALL SELECT '张掖搓鱼面', '晚餐', 'meal'
  UNION ALL SELECT '张掖搓鱼面', '猪肉', 'ingredient'
  UNION ALL SELECT '张掖搓鱼面', '青椒', 'ingredient'
  UNION ALL SELECT '张掖搓鱼面', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 601 敦煌驴肉黄面：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '敦煌驴肉黄面' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '敦煌驴肉黄面', '面', 'type'
  UNION ALL SELECT '敦煌驴肉黄面', '鲜', 'taste'
  UNION ALL SELECT '敦煌驴肉黄面', '重口', 'taste'
  UNION ALL SELECT '敦煌驴肉黄面', '高蛋白', 'health'
  UNION ALL SELECT '敦煌驴肉黄面', '开心', 'mood'
  UNION ALL SELECT '敦煌驴肉黄面', '午餐', 'meal'
  UNION ALL SELECT '敦煌驴肉黄面', '晚餐', 'meal'
  UNION ALL SELECT '敦煌驴肉黄面', '葱', 'ingredient'
  UNION ALL SELECT '敦煌驴肉黄面', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 602 天水呱呱：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '天水呱呱' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '天水呱呱', '小食', 'type'
  UNION ALL SELECT '天水呱呱', '辣', 'taste'
  UNION ALL SELECT '天水呱呱', '重口', 'taste'
  UNION ALL SELECT '天水呱呱', '开心', 'mood'
  UNION ALL SELECT '天水呱呱', '早餐', 'meal'
  UNION ALL SELECT '天水呱呱', '午餐', 'meal'
  UNION ALL SELECT '天水呱呱', '青椒', 'ingredient'
  UNION ALL SELECT '天水呱呱', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 603 兰州灰豆子：5 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '兰州灰豆子' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '兰州灰豆子', '甜品', 'type'
  UNION ALL SELECT '兰州灰豆子', '甜', 'taste'
  UNION ALL SELECT '兰州灰豆子', '开心', 'mood'
  UNION ALL SELECT '兰州灰豆子', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 604 牛奶鸡蛋醪糟：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '牛奶鸡蛋醪糟' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '牛奶鸡蛋醪糟', '甜品', 'type'
  UNION ALL SELECT '牛奶鸡蛋醪糟', '甜', 'taste'
  UNION ALL SELECT '牛奶鸡蛋醪糟', '高蛋白', 'health'
  UNION ALL SELECT '牛奶鸡蛋醪糟', '开心', 'mood'
  UNION ALL SELECT '牛奶鸡蛋醪糟', '下午茶', 'meal'
  UNION ALL SELECT '牛奶鸡蛋醪糟', '牛奶', 'ingredient'
  UNION ALL SELECT '牛奶鸡蛋醪糟', '鸡蛋', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 605 青海老酸奶：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '青海老酸奶' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '青海老酸奶', '饮品', 'type'
  UNION ALL SELECT '青海老酸奶', '酸甜', 'taste'
  UNION ALL SELECT '青海老酸奶', '甜', 'taste'
  UNION ALL SELECT '青海老酸奶', '高蛋白', 'health'
  UNION ALL SELECT '青海老酸奶', '开心', 'mood'
  UNION ALL SELECT '青海老酸奶', '下午茶', 'meal'
  UNION ALL SELECT '青海老酸奶', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 606 青海炕锅羊肉：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '青海炕锅羊肉' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '青海炕锅羊肉', '家常菜', 'type'
  UNION ALL SELECT '青海炕锅羊肉', '辣', 'taste'
  UNION ALL SELECT '青海炕锅羊肉', '重口', 'taste'
  UNION ALL SELECT '青海炕锅羊肉', '高蛋白', 'health'
  UNION ALL SELECT '青海炕锅羊肉', '想犒劳自己', 'mood'
  UNION ALL SELECT '青海炕锅羊肉', '午餐', 'meal'
  UNION ALL SELECT '青海炕锅羊肉', '晚餐', 'meal'
  UNION ALL SELECT '青海炕锅羊肉', '牛羊肉', 'ingredient'
  UNION ALL SELECT '青海炕锅羊肉', '青椒', 'ingredient'
  UNION ALL SELECT '青海炕锅羊肉', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 607 羊肠面：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '羊肠面' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '羊肠面', '面', 'type'
  UNION ALL SELECT '羊肠面', '鲜', 'taste'
  UNION ALL SELECT '羊肠面', '辣', 'taste'
  UNION ALL SELECT '羊肠面', '开心', 'mood'
  UNION ALL SELECT '羊肠面', '早餐', 'meal'
  UNION ALL SELECT '羊肠面', '午餐', 'meal'
  UNION ALL SELECT '羊肠面', '内脏', 'ingredient'
  UNION ALL SELECT '羊肠面', '香菜', 'ingredient'
  UNION ALL SELECT '羊肠面', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 608 羊肉臊子面：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '羊肉臊子面' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '羊肉臊子面', '面', 'type'
  UNION ALL SELECT '羊肉臊子面', '鲜', 'taste'
  UNION ALL SELECT '羊肉臊子面', '辣', 'taste'
  UNION ALL SELECT '羊肉臊子面', '开心', 'mood'
  UNION ALL SELECT '羊肉臊子面', '午餐', 'meal'
  UNION ALL SELECT '羊肉臊子面', '晚餐', 'meal'
  UNION ALL SELECT '羊肉臊子面', '牛羊肉', 'ingredient'
  UNION ALL SELECT '羊肉臊子面', '萝卜', 'ingredient'
  UNION ALL SELECT '羊肉臊子面', '香菜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 609 沙湖大鱼头：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '沙湖大鱼头' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '沙湖大鱼头', '家常菜', 'type'
  UNION ALL SELECT '沙湖大鱼头', '鲜', 'taste'
  UNION ALL SELECT '沙湖大鱼头', '高蛋白', 'health'
  UNION ALL SELECT '沙湖大鱼头', '想犒劳自己', 'mood'
  UNION ALL SELECT '沙湖大鱼头', '午餐', 'meal'
  UNION ALL SELECT '沙湖大鱼头', '晚餐', 'meal'
  UNION ALL SELECT '沙湖大鱼头', '海鲜', 'ingredient'
  UNION ALL SELECT '沙湖大鱼头', '姜', 'ingredient'
  UNION ALL SELECT '沙湖大鱼头', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 610 新疆椒麻鸡：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '新疆椒麻鸡' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '新疆椒麻鸡', '凉菜', 'type'
  UNION ALL SELECT '新疆椒麻鸡', '重口', 'taste'
  UNION ALL SELECT '新疆椒麻鸡', '辣', 'taste'
  UNION ALL SELECT '新疆椒麻鸡', '高蛋白', 'health'
  UNION ALL SELECT '新疆椒麻鸡', '开心', 'mood'
  UNION ALL SELECT '新疆椒麻鸡', '想解压', 'mood'
  UNION ALL SELECT '新疆椒麻鸡', '午餐', 'meal'
  UNION ALL SELECT '新疆椒麻鸡', '晚餐', 'meal'
  UNION ALL SELECT '新疆椒麻鸡', '青椒', 'ingredient'
  UNION ALL SELECT '新疆椒麻鸡', '洋葱', 'ingredient'
  UNION ALL SELECT '新疆椒麻鸡', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 611 新疆炒米粉：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '新疆炒米粉' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '新疆炒米粉', '粉', 'type'
  UNION ALL SELECT '新疆炒米粉', '辣', 'taste'
  UNION ALL SELECT '新疆炒米粉', '重口', 'taste'
  UNION ALL SELECT '新疆炒米粉', '开心', 'mood'
  UNION ALL SELECT '新疆炒米粉', '想解压', 'mood'
  UNION ALL SELECT '新疆炒米粉', '午餐', 'meal'
  UNION ALL SELECT '新疆炒米粉', '晚餐', 'meal'
  UNION ALL SELECT '新疆炒米粉', '芹菜', 'ingredient'
  UNION ALL SELECT '新疆炒米粉', '青椒', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 612 新疆丁丁炒面：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '新疆丁丁炒面' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '新疆丁丁炒面', '面', 'type'
  UNION ALL SELECT '新疆丁丁炒面', '鲜', 'taste'
  UNION ALL SELECT '新疆丁丁炒面', '辣', 'taste'
  UNION ALL SELECT '新疆丁丁炒面', '开心', 'mood'
  UNION ALL SELECT '新疆丁丁炒面', '午餐', 'meal'
  UNION ALL SELECT '新疆丁丁炒面', '晚餐', 'meal'
  UNION ALL SELECT '新疆丁丁炒面', '牛羊肉', 'ingredient'
  UNION ALL SELECT '新疆丁丁炒面', '青椒', 'ingredient'
  UNION ALL SELECT '新疆丁丁炒面', '洋葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 613 新疆揪面片：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '新疆揪面片' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '新疆揪面片', '面', 'type'
  UNION ALL SELECT '新疆揪面片', '鲜', 'taste'
  UNION ALL SELECT '新疆揪面片', '开心', 'mood'
  UNION ALL SELECT '新疆揪面片', '午餐', 'meal'
  UNION ALL SELECT '新疆揪面片', '晚餐', 'meal'
  UNION ALL SELECT '新疆揪面片', '牛羊肉', 'ingredient'
  UNION ALL SELECT '新疆揪面片', '萝卜', 'ingredient'
  UNION ALL SELECT '新疆揪面片', '洋葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 614 新疆汤饭：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '新疆汤饭' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '新疆汤饭', '汤', 'type'
  UNION ALL SELECT '新疆汤饭', '鲜', 'taste'
  UNION ALL SELECT '新疆汤饭', '辣', 'taste'
  UNION ALL SELECT '新疆汤饭', '开心', 'mood'
  UNION ALL SELECT '新疆汤饭', '午餐', 'meal'
  UNION ALL SELECT '新疆汤饭', '晚餐', 'meal'
  UNION ALL SELECT '新疆汤饭', '牛羊肉', 'ingredient'
  UNION ALL SELECT '新疆汤饭', '萝卜', 'ingredient'
  UNION ALL SELECT '新疆汤饭', '洋葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 615 新疆馕包肉：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '新疆馕包肉' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '新疆馕包肉', '家常菜', 'type'
  UNION ALL SELECT '新疆馕包肉', '鲜', 'taste'
  UNION ALL SELECT '新疆馕包肉', '重口', 'taste'
  UNION ALL SELECT '新疆馕包肉', '高蛋白', 'health'
  UNION ALL SELECT '新疆馕包肉', '想犒劳自己', 'mood'
  UNION ALL SELECT '新疆馕包肉', '午餐', 'meal'
  UNION ALL SELECT '新疆馕包肉', '晚餐', 'meal'
  UNION ALL SELECT '新疆馕包肉', '牛羊肉', 'ingredient'
  UNION ALL SELECT '新疆馕包肉', '洋葱', 'ingredient'
  UNION ALL SELECT '新疆馕包肉', '青椒', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 616 馕炒肉：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '馕炒肉' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '馕炒肉', '家常菜', 'type'
  UNION ALL SELECT '馕炒肉', '鲜', 'taste'
  UNION ALL SELECT '馕炒肉', '重口', 'taste'
  UNION ALL SELECT '馕炒肉', '高蛋白', 'health'
  UNION ALL SELECT '馕炒肉', '开心', 'mood'
  UNION ALL SELECT '馕炒肉', '午餐', 'meal'
  UNION ALL SELECT '馕炒肉', '晚餐', 'meal'
  UNION ALL SELECT '馕炒肉', '牛羊肉', 'ingredient'
  UNION ALL SELECT '馕炒肉', '洋葱', 'ingredient'
  UNION ALL SELECT '馕炒肉', '青椒', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 617 新疆酸奶：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '新疆酸奶' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '新疆酸奶', '饮品', 'type'
  UNION ALL SELECT '新疆酸奶', '酸甜', 'taste'
  UNION ALL SELECT '新疆酸奶', '甜', 'taste'
  UNION ALL SELECT '新疆酸奶', '高蛋白', 'health'
  UNION ALL SELECT '新疆酸奶', '开心', 'mood'
  UNION ALL SELECT '新疆酸奶', '平静', 'mood'
  UNION ALL SELECT '新疆酸奶', '下午茶', 'meal'
  UNION ALL SELECT '新疆酸奶', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 618 新疆奶茶：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '新疆奶茶' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '新疆奶茶', '饮品', 'type'
  UNION ALL SELECT '新疆奶茶', '甜', 'taste'
  UNION ALL SELECT '新疆奶茶', '开心', 'mood'
  UNION ALL SELECT '新疆奶茶', '疲惫', 'mood'
  UNION ALL SELECT '新疆奶茶', '早餐', 'meal'
  UNION ALL SELECT '新疆奶茶', '下午茶', 'meal'
  UNION ALL SELECT '新疆奶茶', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 619 新疆拉条子：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '新疆拉条子' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '新疆拉条子', '面', 'type'
  UNION ALL SELECT '新疆拉条子', '鲜', 'taste'
  UNION ALL SELECT '新疆拉条子', '重口', 'taste'
  UNION ALL SELECT '新疆拉条子', '开心', 'mood'
  UNION ALL SELECT '新疆拉条子', '午餐', 'meal'
  UNION ALL SELECT '新疆拉条子', '晚餐', 'meal'
  UNION ALL SELECT '新疆拉条子', '牛羊肉', 'ingredient'
  UNION ALL SELECT '新疆拉条子', '青椒', 'ingredient'
  UNION ALL SELECT '新疆拉条子', '洋葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 620 新疆烤鸡：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '新疆烤鸡' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '新疆烤鸡', '烧烤', 'type'
  UNION ALL SELECT '新疆烤鸡', '鲜', 'taste'
  UNION ALL SELECT '新疆烤鸡', '重口', 'taste'
  UNION ALL SELECT '新疆烤鸡', '高蛋白', 'health'
  UNION ALL SELECT '新疆烤鸡', '开心', 'mood'
  UNION ALL SELECT '新疆烤鸡', '晚餐', 'meal'
  UNION ALL SELECT '新疆烤鸡', '姜', 'ingredient'
  UNION ALL SELECT '新疆烤鸡', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 621 新疆酸奶疙瘩：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '新疆酸奶疙瘩' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '新疆酸奶疙瘩', '小食', 'type'
  UNION ALL SELECT '新疆酸奶疙瘩', '酸甜', 'taste'
  UNION ALL SELECT '新疆酸奶疙瘩', '甜', 'taste'
  UNION ALL SELECT '新疆酸奶疙瘩', '高蛋白', 'health'
  UNION ALL SELECT '新疆酸奶疙瘩', '开心', 'mood'
  UNION ALL SELECT '新疆酸奶疙瘩', '下午茶', 'meal'
  UNION ALL SELECT '新疆酸奶疙瘩', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 622 新疆薄皮包子：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '新疆薄皮包子' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '新疆薄皮包子', '小食', 'type'
  UNION ALL SELECT '新疆薄皮包子', '鲜', 'taste'
  UNION ALL SELECT '新疆薄皮包子', '高蛋白', 'health'
  UNION ALL SELECT '新疆薄皮包子', '开心', 'mood'
  UNION ALL SELECT '新疆薄皮包子', '早餐', 'meal'
  UNION ALL SELECT '新疆薄皮包子', '午餐', 'meal'
  UNION ALL SELECT '新疆薄皮包子', '牛羊肉', 'ingredient'
  UNION ALL SELECT '新疆薄皮包子', '洋葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 623 面肺子：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '面肺子' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '面肺子', '小食', 'type'
  UNION ALL SELECT '面肺子', '鲜', 'taste'
  UNION ALL SELECT '面肺子', '辣', 'taste'
  UNION ALL SELECT '面肺子', '开心', 'mood'
  UNION ALL SELECT '面肺子', '午餐', 'meal'
  UNION ALL SELECT '面肺子', '晚餐', 'meal'
  UNION ALL SELECT '面肺子', '内脏', 'ingredient'
  UNION ALL SELECT '面肺子', '青椒', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 624 羊肉焖饼：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '羊肉焖饼' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '羊肉焖饼', '家常菜', 'type'
  UNION ALL SELECT '羊肉焖饼', '鲜', 'taste'
  UNION ALL SELECT '羊肉焖饼', '重口', 'taste'
  UNION ALL SELECT '羊肉焖饼', '高蛋白', 'health'
  UNION ALL SELECT '羊肉焖饼', '开心', 'mood'
  UNION ALL SELECT '羊肉焖饼', '午餐', 'meal'
  UNION ALL SELECT '羊肉焖饼', '晚餐', 'meal'
  UNION ALL SELECT '羊肉焖饼', '牛羊肉', 'ingredient'
  UNION ALL SELECT '羊肉焖饼', '洋葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 625 甘肃酸烂肉：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '甘肃酸烂肉' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '甘肃酸烂肉', '家常菜', 'type'
  UNION ALL SELECT '甘肃酸烂肉', '酸甜', 'taste'
  UNION ALL SELECT '甘肃酸烂肉', '重口', 'taste'
  UNION ALL SELECT '甘肃酸烂肉', '高蛋白', 'health'
  UNION ALL SELECT '甘肃酸烂肉', '开心', 'mood'
  UNION ALL SELECT '甘肃酸烂肉', '午餐', 'meal'
  UNION ALL SELECT '甘肃酸烂肉', '晚餐', 'meal'
  UNION ALL SELECT '甘肃酸烂肉', '猪肉', 'ingredient'
  UNION ALL SELECT '甘肃酸烂肉', '青椒', 'ingredient'
  UNION ALL SELECT '甘肃酸烂肉', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 626 酸辣宽粉：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '酸辣宽粉' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '酸辣宽粉', '粉', 'type'
  UNION ALL SELECT '酸辣宽粉', '辣', 'taste'
  UNION ALL SELECT '酸辣宽粉', '重口', 'taste'
  UNION ALL SELECT '酸辣宽粉', '开心', 'mood'
  UNION ALL SELECT '酸辣宽粉', '想解压', 'mood'
  UNION ALL SELECT '酸辣宽粉', '午餐', 'meal'
  UNION ALL SELECT '酸辣宽粉', '晚餐', 'meal'
  UNION ALL SELECT '酸辣宽粉', '香菜', 'ingredient'
  UNION ALL SELECT '酸辣宽粉', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 627 擀面皮：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '擀面皮' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '擀面皮', '面', 'type'
  UNION ALL SELECT '擀面皮', '辣', 'taste'
  UNION ALL SELECT '擀面皮', '重口', 'taste'
  UNION ALL SELECT '擀面皮', '没胃口', 'mood'
  UNION ALL SELECT '擀面皮', '午餐', 'meal'
  UNION ALL SELECT '擀面皮', '晚餐', 'meal'
  UNION ALL SELECT '擀面皮', '花生', 'ingredient'
  UNION ALL SELECT '擀面皮', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 628 陕西烩面片：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '陕西烩面片' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '陕西烩面片', '面', 'type'
  UNION ALL SELECT '陕西烩面片', '鲜', 'taste'
  UNION ALL SELECT '陕西烩面片', '辣', 'taste'
  UNION ALL SELECT '陕西烩面片', '开心', 'mood'
  UNION ALL SELECT '陕西烩面片', '午餐', 'meal'
  UNION ALL SELECT '陕西烩面片', '晚餐', 'meal'
  UNION ALL SELECT '陕西烩面片', '猪肉', 'ingredient'
  UNION ALL SELECT '陕西烩面片', '青椒', 'ingredient'
  UNION ALL SELECT '陕西烩面片', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 629 甘肃羊肉粉汤：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '甘肃羊肉粉汤' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '甘肃羊肉粉汤', '汤', 'type'
  UNION ALL SELECT '甘肃羊肉粉汤', '鲜', 'taste'
  UNION ALL SELECT '甘肃羊肉粉汤', '清淡', 'taste'
  UNION ALL SELECT '甘肃羊肉粉汤', '高蛋白', 'health'
  UNION ALL SELECT '甘肃羊肉粉汤', '开心', 'mood'
  UNION ALL SELECT '甘肃羊肉粉汤', '早餐', 'meal'
  UNION ALL SELECT '甘肃羊肉粉汤', '午餐', 'meal'
  UNION ALL SELECT '甘肃羊肉粉汤', '牛羊肉', 'ingredient'
  UNION ALL SELECT '甘肃羊肉粉汤', '香菜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 630 宁夏辣糊糊：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '宁夏辣糊糊' AS dish_name, '西北' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '宁夏辣糊糊', '火锅', 'type'
  UNION ALL SELECT '宁夏辣糊糊', '辣', 'taste'
  UNION ALL SELECT '宁夏辣糊糊', '重口', 'taste'
  UNION ALL SELECT '宁夏辣糊糊', '想解压', 'mood'
  UNION ALL SELECT '宁夏辣糊糊', '午餐', 'meal'
  UNION ALL SELECT '宁夏辣糊糊', '晚餐', 'meal'
  UNION ALL SELECT '宁夏辣糊糊', '夜宵', 'meal'
  UNION ALL SELECT '宁夏辣糊糊', '蒜', 'ingredient'
  UNION ALL SELECT '宁夏辣糊糊', '香菜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 631 鲜花饼：5 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '鲜花饼' AS dish_name, '云贵' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '鲜花饼', '甜品', 'type'
  UNION ALL SELECT '鲜花饼', '甜', 'taste'
  UNION ALL SELECT '鲜花饼', '开心', 'mood'
  UNION ALL SELECT '鲜花饼', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 632 破酥包：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '破酥包' AS dish_name, '云贵' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '破酥包', '小食', 'type'
  UNION ALL SELECT '破酥包', '鲜', 'taste'
  UNION ALL SELECT '破酥包', '甜', 'taste'
  UNION ALL SELECT '破酥包', '开心', 'mood'
  UNION ALL SELECT '破酥包', '早餐', 'meal'
  UNION ALL SELECT '破酥包', '下午茶', 'meal'
  UNION ALL SELECT '破酥包', '猪肉', 'ingredient'
  UNION ALL SELECT '破酥包', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 633 烤乳扇：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '烤乳扇' AS dish_name, '云贵' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '烤乳扇', '甜品', 'type'
  UNION ALL SELECT '烤乳扇', '甜', 'taste'
  UNION ALL SELECT '烤乳扇', '鲜', 'taste'
  UNION ALL SELECT '烤乳扇', '高蛋白', 'health'
  UNION ALL SELECT '烤乳扇', '开心', 'mood'
  UNION ALL SELECT '烤乳扇', '下午茶', 'meal'
  UNION ALL SELECT '烤乳扇', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 634 烧饵块：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '烧饵块' AS dish_name, '云贵' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '烧饵块', '小食', 'type'
  UNION ALL SELECT '烧饵块', '鲜', 'taste'
  UNION ALL SELECT '烧饵块', '重口', 'taste'
  UNION ALL SELECT '烧饵块', '开心', 'mood'
  UNION ALL SELECT '烧饵块', '早餐', 'meal'
  UNION ALL SELECT '烧饵块', '猪肉', 'ingredient'
  UNION ALL SELECT '烧饵块', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 635 豆花米线：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '豆花米线' AS dish_name, '云贵' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '豆花米线', '粉', 'type'
  UNION ALL SELECT '豆花米线', '鲜', 'taste'
  UNION ALL SELECT '豆花米线', '辣', 'taste'
  UNION ALL SELECT '豆花米线', '高蛋白', 'health'
  UNION ALL SELECT '豆花米线', '开心', 'mood'
  UNION ALL SELECT '豆花米线', '早餐', 'meal'
  UNION ALL SELECT '豆花米线', '午餐', 'meal'
  UNION ALL SELECT '豆花米线', '花生', 'ingredient'
  UNION ALL SELECT '豆花米线', '葱', 'ingredient'
  UNION ALL SELECT '豆花米线', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 636 凉米线：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '凉米线' AS dish_name, '云贵' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '凉米线', '粉', 'type'
  UNION ALL SELECT '凉米线', '酸甜', 'taste'
  UNION ALL SELECT '凉米线', '辣', 'taste'
  UNION ALL SELECT '凉米线', '没胃口', 'mood'
  UNION ALL SELECT '凉米线', '午餐', 'meal'
  UNION ALL SELECT '凉米线', '花生', 'ingredient'
  UNION ALL SELECT '凉米线', '香菜', 'ingredient'
  UNION ALL SELECT '凉米线', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 637 卤鸡米线：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '卤鸡米线' AS dish_name, '云贵' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '卤鸡米线', '粉', 'type'
  UNION ALL SELECT '卤鸡米线', '鲜', 'taste'
  UNION ALL SELECT '卤鸡米线', '高蛋白', 'health'
  UNION ALL SELECT '卤鸡米线', '开心', 'mood'
  UNION ALL SELECT '卤鸡米线', '早餐', 'meal'
  UNION ALL SELECT '卤鸡米线', '午餐', 'meal'
  UNION ALL SELECT '卤鸡米线', '姜', 'ingredient'
  UNION ALL SELECT '卤鸡米线', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 638 稀豆粉：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '稀豆粉' AS dish_name, '云贵' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '稀豆粉', '小食', 'type'
  UNION ALL SELECT '稀豆粉', '鲜', 'taste'
  UNION ALL SELECT '稀豆粉', '辣', 'taste'
  UNION ALL SELECT '稀豆粉', '开心', 'mood'
  UNION ALL SELECT '稀豆粉', '早餐', 'meal'
  UNION ALL SELECT '稀豆粉', '花生', 'ingredient'
  UNION ALL SELECT '稀豆粉', '香菜', 'ingredient'
  UNION ALL SELECT '稀豆粉', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 639 豌豆粉：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '豌豆粉' AS dish_name, '云贵' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '豌豆粉', '凉菜', 'type'
  UNION ALL SELECT '豌豆粉', '酸甜', 'taste'
  UNION ALL SELECT '豌豆粉', '辣', 'taste'
  UNION ALL SELECT '豌豆粉', '没胃口', 'mood'
  UNION ALL SELECT '豌豆粉', '午餐', 'meal'
  UNION ALL SELECT '豌豆粉', '花生', 'ingredient'
  UNION ALL SELECT '豌豆粉', '香菜', 'ingredient'
  UNION ALL SELECT '豌豆粉', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 640 云南炸洋芋：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '云南炸洋芋' AS dish_name, '云贵' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '云南炸洋芋', '小食', 'type'
  UNION ALL SELECT '云南炸洋芋', '辣', 'taste'
  UNION ALL SELECT '云南炸洋芋', '重口', 'taste'
  UNION ALL SELECT '云南炸洋芋', '油炸', 'health'
  UNION ALL SELECT '云南炸洋芋', '开心', 'mood'
  UNION ALL SELECT '云南炸洋芋', '下午茶', 'meal'
  UNION ALL SELECT '云南炸洋芋', '夜宵', 'meal'
  UNION ALL SELECT '云南炸洋芋', '葱', 'ingredient'
  UNION ALL SELECT '云南炸洋芋', '蒜', 'ingredient'
  UNION ALL SELECT '云南炸洋芋', '香菜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 641 白族三道茶：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '白族三道茶' AS dish_name, '云贵' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '白族三道茶', '饮品', 'type'
  UNION ALL SELECT '白族三道茶', '甜', 'taste'
  UNION ALL SELECT '白族三道茶', '重口', 'taste'
  UNION ALL SELECT '白族三道茶', '开心', 'mood'
  UNION ALL SELECT '白族三道茶', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 642 大理酸辣鱼：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '大理酸辣鱼' AS dish_name, '云贵' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '大理酸辣鱼', '家常菜', 'type'
  UNION ALL SELECT '大理酸辣鱼', '酸甜', 'taste'
  UNION ALL SELECT '大理酸辣鱼', '辣', 'taste'
  UNION ALL SELECT '大理酸辣鱼', '高蛋白', 'health'
  UNION ALL SELECT '大理酸辣鱼', '开心', 'mood'
  UNION ALL SELECT '大理酸辣鱼', '没胃口', 'mood'
  UNION ALL SELECT '大理酸辣鱼', '午餐', 'meal'
  UNION ALL SELECT '大理酸辣鱼', '晚餐', 'meal'
  UNION ALL SELECT '大理酸辣鱼', '海鲜', 'ingredient'
  UNION ALL SELECT '大理酸辣鱼', '姜', 'ingredient'
  UNION ALL SELECT '大理酸辣鱼', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 643 大理砂锅鱼：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '大理砂锅鱼' AS dish_name, '云贵' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '大理砂锅鱼', '汤', 'type'
  UNION ALL SELECT '大理砂锅鱼', '鲜', 'taste'
  UNION ALL SELECT '大理砂锅鱼', '清淡', 'taste'
  UNION ALL SELECT '大理砂锅鱼', '高蛋白', 'health'
  UNION ALL SELECT '大理砂锅鱼', '开心', 'mood'
  UNION ALL SELECT '大理砂锅鱼', '午餐', 'meal'
  UNION ALL SELECT '大理砂锅鱼', '晚餐', 'meal'
  UNION ALL SELECT '大理砂锅鱼', '海鲜', 'ingredient'
  UNION ALL SELECT '大理砂锅鱼', '姜', 'ingredient'
  UNION ALL SELECT '大理砂锅鱼', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 644 丽江腊排骨：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '丽江腊排骨' AS dish_name, '云贵' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '丽江腊排骨', '家常菜', 'type'
  UNION ALL SELECT '丽江腊排骨', '重口', 'taste'
  UNION ALL SELECT '丽江腊排骨', '鲜', 'taste'
  UNION ALL SELECT '丽江腊排骨', '高蛋白', 'health'
  UNION ALL SELECT '丽江腊排骨', '想犒劳自己', 'mood'
  UNION ALL SELECT '丽江腊排骨', '午餐', 'meal'
  UNION ALL SELECT '丽江腊排骨', '晚餐', 'meal'
  UNION ALL SELECT '丽江腊排骨', '猪肉', 'ingredient'
  UNION ALL SELECT '丽江腊排骨', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 645 贵州酸汤鸡：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '贵州酸汤鸡' AS dish_name, '云贵' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '贵州酸汤鸡', '家常菜', 'type'
  UNION ALL SELECT '贵州酸汤鸡', '酸甜', 'taste'
  UNION ALL SELECT '贵州酸汤鸡', '辣', 'taste'
  UNION ALL SELECT '贵州酸汤鸡', '高蛋白', 'health'
  UNION ALL SELECT '贵州酸汤鸡', '开心', 'mood'
  UNION ALL SELECT '贵州酸汤鸡', '没胃口', 'mood'
  UNION ALL SELECT '贵州酸汤鸡', '午餐', 'meal'
  UNION ALL SELECT '贵州酸汤鸡', '晚餐', 'meal'
  UNION ALL SELECT '贵州酸汤鸡', '姜', 'ingredient'
  UNION ALL SELECT '贵州酸汤鸡', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 646 贵州辣子鸡：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '贵州辣子鸡' AS dish_name, '云贵' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '贵州辣子鸡', '家常菜', 'type'
  UNION ALL SELECT '贵州辣子鸡', '辣', 'taste'
  UNION ALL SELECT '贵州辣子鸡', '重口', 'taste'
  UNION ALL SELECT '贵州辣子鸡', '高蛋白', 'health'
  UNION ALL SELECT '贵州辣子鸡', '想解压', 'mood'
  UNION ALL SELECT '贵州辣子鸡', '午餐', 'meal'
  UNION ALL SELECT '贵州辣子鸡', '晚餐', 'meal'
  UNION ALL SELECT '贵州辣子鸡', '青椒', 'ingredient'
  UNION ALL SELECT '贵州辣子鸡', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 647 酸汤肥牛：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '酸汤肥牛' AS dish_name, '云贵' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '酸汤肥牛', '家常菜', 'type'
  UNION ALL SELECT '酸汤肥牛', '酸甜', 'taste'
  UNION ALL SELECT '酸汤肥牛', '辣', 'taste'
  UNION ALL SELECT '酸汤肥牛', '高蛋白', 'health'
  UNION ALL SELECT '酸汤肥牛', '开心', 'mood'
  UNION ALL SELECT '酸汤肥牛', '想解压', 'mood'
  UNION ALL SELECT '酸汤肥牛', '午餐', 'meal'
  UNION ALL SELECT '酸汤肥牛', '晚餐', 'meal'
  UNION ALL SELECT '酸汤肥牛', '牛羊肉', 'ingredient'
  UNION ALL SELECT '酸汤肥牛', '香菜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 648 酸汤猪脚：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '酸汤猪脚' AS dish_name, '云贵' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '酸汤猪脚', '家常菜', 'type'
  UNION ALL SELECT '酸汤猪脚', '酸甜', 'taste'
  UNION ALL SELECT '酸汤猪脚', '辣', 'taste'
  UNION ALL SELECT '酸汤猪脚', '高蛋白', 'health'
  UNION ALL SELECT '酸汤猪脚', '开心', 'mood'
  UNION ALL SELECT '酸汤猪脚', '午餐', 'meal'
  UNION ALL SELECT '酸汤猪脚', '晚餐', 'meal'
  UNION ALL SELECT '酸汤猪脚', '猪肉', 'ingredient'
  UNION ALL SELECT '酸汤猪脚', '萝卜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 649 折耳根炒腊肉：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '折耳根炒腊肉' AS dish_name, '云贵' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '折耳根炒腊肉', '家常菜', 'type'
  UNION ALL SELECT '折耳根炒腊肉', '辣', 'taste'
  UNION ALL SELECT '折耳根炒腊肉', '重口', 'taste'
  UNION ALL SELECT '折耳根炒腊肉', '高蛋白', 'health'
  UNION ALL SELECT '折耳根炒腊肉', '开心', 'mood'
  UNION ALL SELECT '折耳根炒腊肉', '午餐', 'meal'
  UNION ALL SELECT '折耳根炒腊肉', '晚餐', 'meal'
  UNION ALL SELECT '折耳根炒腊肉', '猪肉', 'ingredient'
  UNION ALL SELECT '折耳根炒腊肉', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 650 折耳根炒蛋：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '折耳根炒蛋' AS dish_name, '云贵' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '折耳根炒蛋', '家常菜', 'type'
  UNION ALL SELECT '折耳根炒蛋', '辣', 'taste'
  UNION ALL SELECT '折耳根炒蛋', '鲜', 'taste'
  UNION ALL SELECT '折耳根炒蛋', '高蛋白', 'health'
  UNION ALL SELECT '折耳根炒蛋', '开心', 'mood'
  UNION ALL SELECT '折耳根炒蛋', '早餐', 'meal'
  UNION ALL SELECT '折耳根炒蛋', '午餐', 'meal'
  UNION ALL SELECT '折耳根炒蛋', '晚餐', 'meal'
  UNION ALL SELECT '折耳根炒蛋', '鸡蛋', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 651 贵州肠旺面：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '贵州肠旺面' AS dish_name, '云贵' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '贵州肠旺面', '面', 'type'
  UNION ALL SELECT '贵州肠旺面', '辣', 'taste'
  UNION ALL SELECT '贵州肠旺面', '重口', 'taste'
  UNION ALL SELECT '贵州肠旺面', '高蛋白', 'health'
  UNION ALL SELECT '贵州肠旺面', '开心', 'mood'
  UNION ALL SELECT '贵州肠旺面', '早餐', 'meal'
  UNION ALL SELECT '贵州肠旺面', '午餐', 'meal'
  UNION ALL SELECT '贵州肠旺面', '内脏', 'ingredient'
  UNION ALL SELECT '贵州肠旺面', '猪肉', 'ingredient'
  UNION ALL SELECT '贵州肠旺面', '香菜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 652 贵阳素粉：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '贵阳素粉' AS dish_name, '云贵' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '贵阳素粉', '粉', 'type'
  UNION ALL SELECT '贵阳素粉', '辣', 'taste'
  UNION ALL SELECT '贵阳素粉', '重口', 'taste'
  UNION ALL SELECT '贵阳素粉', '开心', 'mood'
  UNION ALL SELECT '贵阳素粉', '没胃口', 'mood'
  UNION ALL SELECT '贵阳素粉', '早餐', 'meal'
  UNION ALL SELECT '贵阳素粉', '午餐', 'meal'
  UNION ALL SELECT '贵阳素粉', '花生', 'ingredient'
  UNION ALL SELECT '贵阳素粉', '葱', 'ingredient'
  UNION ALL SELECT '贵阳素粉', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 653 花溪牛肉粉：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '花溪牛肉粉' AS dish_name, '云贵' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '花溪牛肉粉', '粉', 'type'
  UNION ALL SELECT '花溪牛肉粉', '鲜', 'taste'
  UNION ALL SELECT '花溪牛肉粉', '辣', 'taste'
  UNION ALL SELECT '花溪牛肉粉', '高蛋白', 'health'
  UNION ALL SELECT '花溪牛肉粉', '开心', 'mood'
  UNION ALL SELECT '花溪牛肉粉', '早餐', 'meal'
  UNION ALL SELECT '花溪牛肉粉', '午餐', 'meal'
  UNION ALL SELECT '花溪牛肉粉', '牛羊肉', 'ingredient'
  UNION ALL SELECT '花溪牛肉粉', '香菜', 'ingredient'
  UNION ALL SELECT '花溪牛肉粉', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 654 贵州羊肉粉：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '贵州羊肉粉' AS dish_name, '云贵' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '贵州羊肉粉', '粉', 'type'
  UNION ALL SELECT '贵州羊肉粉', '鲜', 'taste'
  UNION ALL SELECT '贵州羊肉粉', '辣', 'taste'
  UNION ALL SELECT '贵州羊肉粉', '高蛋白', 'health'
  UNION ALL SELECT '贵州羊肉粉', '开心', 'mood'
  UNION ALL SELECT '贵州羊肉粉', '疲惫', 'mood'
  UNION ALL SELECT '贵州羊肉粉', '早餐', 'meal'
  UNION ALL SELECT '贵州羊肉粉', '午餐', 'meal'
  UNION ALL SELECT '贵州羊肉粉', '牛羊肉', 'ingredient'
  UNION ALL SELECT '贵州羊肉粉', '香菜', 'ingredient'
  UNION ALL SELECT '贵州羊肉粉', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 655 遵义豆花面：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '遵义豆花面' AS dish_name, '云贵' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '遵义豆花面', '面', 'type'
  UNION ALL SELECT '遵义豆花面', '辣', 'taste'
  UNION ALL SELECT '遵义豆花面', '清淡', 'taste'
  UNION ALL SELECT '遵义豆花面', '高蛋白', 'health'
  UNION ALL SELECT '遵义豆花面', '没胃口', 'mood'
  UNION ALL SELECT '遵义豆花面', '开心', 'mood'
  UNION ALL SELECT '遵义豆花面', '早餐', 'meal'
  UNION ALL SELECT '遵义豆花面', '午餐', 'meal'
  UNION ALL SELECT '遵义豆花面', '猪肉', 'ingredient'
  UNION ALL SELECT '遵义豆花面', '花生', 'ingredient'
  UNION ALL SELECT '遵义豆花面', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 656 贵州糯米饭：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '贵州糯米饭' AS dish_name, '云贵' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '贵州糯米饭', '饭', 'type'
  UNION ALL SELECT '贵州糯米饭', '辣', 'taste'
  UNION ALL SELECT '贵州糯米饭', '重口', 'taste'
  UNION ALL SELECT '贵州糯米饭', '开心', 'mood'
  UNION ALL SELECT '贵州糯米饭', '早餐', 'meal'
  UNION ALL SELECT '贵州糯米饭', '花生', 'ingredient'
  UNION ALL SELECT '贵州糯米饭', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 657 贵州恋爱豆腐果：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '贵州恋爱豆腐果' AS dish_name, '云贵' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '贵州恋爱豆腐果', '小食', 'type'
  UNION ALL SELECT '贵州恋爱豆腐果', '辣', 'taste'
  UNION ALL SELECT '贵州恋爱豆腐果', '重口', 'taste'
  UNION ALL SELECT '贵州恋爱豆腐果', '开心', 'mood'
  UNION ALL SELECT '贵州恋爱豆腐果', '下午茶', 'meal'
  UNION ALL SELECT '贵州恋爱豆腐果', '夜宵', 'meal'
  UNION ALL SELECT '贵州恋爱豆腐果', '香菜', 'ingredient'
  UNION ALL SELECT '贵州恋爱豆腐果', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 658 鸡肉汤圆：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '鸡肉汤圆' AS dish_name, '云贵' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '鸡肉汤圆', '汤', 'type'
  UNION ALL SELECT '鸡肉汤圆', '鲜', 'taste'
  UNION ALL SELECT '鸡肉汤圆', '清淡', 'taste'
  UNION ALL SELECT '鸡肉汤圆', '高蛋白', 'health'
  UNION ALL SELECT '鸡肉汤圆', '开心', 'mood'
  UNION ALL SELECT '鸡肉汤圆', '早餐', 'meal'
  UNION ALL SELECT '鸡肉汤圆', '午餐', 'meal'
  UNION ALL SELECT '鸡肉汤圆', '姜', 'ingredient'
  UNION ALL SELECT '鸡肉汤圆', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 659 贵州酸菜豆米：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '贵州酸菜豆米' AS dish_name, '云贵' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '贵州酸菜豆米', '家常菜', 'type'
  UNION ALL SELECT '贵州酸菜豆米', '酸甜', 'taste'
  UNION ALL SELECT '贵州酸菜豆米', '清淡', 'taste'
  UNION ALL SELECT '贵州酸菜豆米', '蔬菜', 'health'
  UNION ALL SELECT '贵州酸菜豆米', '没胃口', 'mood'
  UNION ALL SELECT '贵州酸菜豆米', '午餐', 'meal'
  UNION ALL SELECT '贵州酸菜豆米', '晚餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 660 云南野生菌火锅：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '云南野生菌火锅' AS dish_name, '云贵' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '云南野生菌火锅', '火锅', 'type'
  UNION ALL SELECT '云南野生菌火锅', '鲜', 'taste'
  UNION ALL SELECT '云南野生菌火锅', '清淡', 'taste'
  UNION ALL SELECT '云南野生菌火锅', '高蛋白', 'health'
  UNION ALL SELECT '云南野生菌火锅', '想犒劳自己', 'mood'
  UNION ALL SELECT '云南野生菌火锅', '晚餐', 'meal'
  UNION ALL SELECT '云南野生菌火锅', '香菇', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 661 菌子炒饭：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '菌子炒饭' AS dish_name, '云贵' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '菌子炒饭', '饭', 'type'
  UNION ALL SELECT '菌子炒饭', '鲜', 'taste'
  UNION ALL SELECT '菌子炒饭', '开心', 'mood'
  UNION ALL SELECT '菌子炒饭', '午餐', 'meal'
  UNION ALL SELECT '菌子炒饭', '晚餐', 'meal'
  UNION ALL SELECT '菌子炒饭', '鸡蛋', 'ingredient'
  UNION ALL SELECT '菌子炒饭', '香菇', 'ingredient'
  UNION ALL SELECT '菌子炒饭', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 662 云南包烧鱼：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '云南包烧鱼' AS dish_name, '云贵' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '云南包烧鱼', '家常菜', 'type'
  UNION ALL SELECT '云南包烧鱼', '鲜', 'taste'
  UNION ALL SELECT '云南包烧鱼', '辣', 'taste'
  UNION ALL SELECT '云南包烧鱼', '高蛋白', 'health'
  UNION ALL SELECT '云南包烧鱼', '开心', 'mood'
  UNION ALL SELECT '云南包烧鱼', '晚餐', 'meal'
  UNION ALL SELECT '云南包烧鱼', '海鲜', 'ingredient'
  UNION ALL SELECT '云南包烧鱼', '香菜', 'ingredient'
  UNION ALL SELECT '云南包烧鱼', '青椒', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 663 傣味柠檬鸡：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '傣味柠檬鸡' AS dish_name, '云贵' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '傣味柠檬鸡', '凉菜', 'type'
  UNION ALL SELECT '傣味柠檬鸡', '酸甜', 'taste'
  UNION ALL SELECT '傣味柠檬鸡', '辣', 'taste'
  UNION ALL SELECT '傣味柠檬鸡', '高蛋白', 'health'
  UNION ALL SELECT '傣味柠檬鸡', '开心', 'mood'
  UNION ALL SELECT '傣味柠檬鸡', '没胃口', 'mood'
  UNION ALL SELECT '傣味柠檬鸡', '午餐', 'meal'
  UNION ALL SELECT '傣味柠檬鸡', '晚餐', 'meal'
  UNION ALL SELECT '傣味柠檬鸡', '香菜', 'ingredient'
  UNION ALL SELECT '傣味柠檬鸡', '青椒', 'ingredient'
  UNION ALL SELECT '傣味柠檬鸡', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 664 傣味鬼鸡：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '傣味鬼鸡' AS dish_name, '云贵' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '傣味鬼鸡', '凉菜', 'type'
  UNION ALL SELECT '傣味鬼鸡', '辣', 'taste'
  UNION ALL SELECT '傣味鬼鸡', '重口', 'taste'
  UNION ALL SELECT '傣味鬼鸡', '高蛋白', 'health'
  UNION ALL SELECT '傣味鬼鸡', '开心', 'mood'
  UNION ALL SELECT '傣味鬼鸡', '午餐', 'meal'
  UNION ALL SELECT '傣味鬼鸡', '晚餐', 'meal'
  UNION ALL SELECT '傣味鬼鸡', '香菜', 'ingredient'
  UNION ALL SELECT '傣味鬼鸡', '青椒', 'ingredient'
  UNION ALL SELECT '傣味鬼鸡', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 665 菠萝饭：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '菠萝饭' AS dish_name, '云贵' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '菠萝饭', '饭', 'type'
  UNION ALL SELECT '菠萝饭', '甜', 'taste'
  UNION ALL SELECT '菠萝饭', '开心', 'mood'
  UNION ALL SELECT '菠萝饭', '午餐', 'meal'
  UNION ALL SELECT '菠萝饭', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 666 竹筒饭：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '竹筒饭' AS dish_name, '云贵' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '竹筒饭', '饭', 'type'
  UNION ALL SELECT '竹筒饭', '甜', 'taste'
  UNION ALL SELECT '竹筒饭', '清淡', 'taste'
  UNION ALL SELECT '竹筒饭', '开心', 'mood'
  UNION ALL SELECT '竹筒饭', '午餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 667 傣味烤鱼：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '傣味烤鱼' AS dish_name, '云贵' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '傣味烤鱼', '烧烤', 'type'
  UNION ALL SELECT '傣味烤鱼', '辣', 'taste'
  UNION ALL SELECT '傣味烤鱼', '重口', 'taste'
  UNION ALL SELECT '傣味烤鱼', '高蛋白', 'health'
  UNION ALL SELECT '傣味烤鱼', '开心', 'mood'
  UNION ALL SELECT '傣味烤鱼', '晚餐', 'meal'
  UNION ALL SELECT '傣味烤鱼', '海鲜', 'ingredient'
  UNION ALL SELECT '傣味烤鱼', '香菜', 'ingredient'
  UNION ALL SELECT '傣味烤鱼', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 668 傣味烤五花肉：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '傣味烤五花肉' AS dish_name, '云贵' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '傣味烤五花肉', '烧烤', 'type'
  UNION ALL SELECT '傣味烤五花肉', '辣', 'taste'
  UNION ALL SELECT '傣味烤五花肉', '重口', 'taste'
  UNION ALL SELECT '傣味烤五花肉', '高蛋白', 'health'
  UNION ALL SELECT '傣味烤五花肉', '开心', 'mood'
  UNION ALL SELECT '傣味烤五花肉', '晚餐', 'meal'
  UNION ALL SELECT '傣味烤五花肉', '猪肉', 'ingredient'
  UNION ALL SELECT '傣味烤五花肉', '香菜', 'ingredient'
  UNION ALL SELECT '傣味烤五花肉', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 669 香茅草烤鸡：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '香茅草烤鸡' AS dish_name, '云贵' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '香茅草烤鸡', '烧烤', 'type'
  UNION ALL SELECT '香茅草烤鸡', '鲜', 'taste'
  UNION ALL SELECT '香茅草烤鸡', '辣', 'taste'
  UNION ALL SELECT '香茅草烤鸡', '高蛋白', 'health'
  UNION ALL SELECT '香茅草烤鸡', '开心', 'mood'
  UNION ALL SELECT '香茅草烤鸡', '晚餐', 'meal'
  UNION ALL SELECT '香茅草烤鸡', '姜', 'ingredient'
  UNION ALL SELECT '香茅草烤鸡', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 670 昆明豆焖饭：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '昆明豆焖饭' AS dish_name, '云贵' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '昆明豆焖饭', '饭', 'type'
  UNION ALL SELECT '昆明豆焖饭', '鲜', 'taste'
  UNION ALL SELECT '昆明豆焖饭', '开心', 'mood'
  UNION ALL SELECT '昆明豆焖饭', '午餐', 'meal'
  UNION ALL SELECT '昆明豆焖饭', '晚餐', 'meal'
  UNION ALL SELECT '昆明豆焖饭', '猪肉', 'ingredient'
  UNION ALL SELECT '昆明豆焖饭', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 671 台湾牛肉面：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '台湾牛肉面' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '台湾牛肉面', '面', 'type'
  UNION ALL SELECT '台湾牛肉面', '鲜', 'taste'
  UNION ALL SELECT '台湾牛肉面', '重口', 'taste'
  UNION ALL SELECT '台湾牛肉面', '高蛋白', 'health'
  UNION ALL SELECT '台湾牛肉面', '开心', 'mood'
  UNION ALL SELECT '台湾牛肉面', '午餐', 'meal'
  UNION ALL SELECT '台湾牛肉面', '晚餐', 'meal'
  UNION ALL SELECT '台湾牛肉面', '牛羊肉', 'ingredient'
  UNION ALL SELECT '台湾牛肉面', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 672 大肠包小肠：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '大肠包小肠' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '大肠包小肠', '小食', 'type'
  UNION ALL SELECT '大肠包小肠', '鲜', 'taste'
  UNION ALL SELECT '大肠包小肠', '重口', 'taste'
  UNION ALL SELECT '大肠包小肠', '高蛋白', 'health'
  UNION ALL SELECT '大肠包小肠', '开心', 'mood'
  UNION ALL SELECT '大肠包小肠', '夜宵', 'meal'
  UNION ALL SELECT '大肠包小肠', '猪肉', 'ingredient'
  UNION ALL SELECT '大肠包小肠', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 673 棺材板：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '棺材板' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '棺材板', '小食', 'type'
  UNION ALL SELECT '棺材板', '鲜', 'taste'
  UNION ALL SELECT '棺材板', '重口', 'taste'
  UNION ALL SELECT '棺材板', '油炸', 'health'
  UNION ALL SELECT '棺材板', '开心', 'mood'
  UNION ALL SELECT '棺材板', '下午茶', 'meal'
  UNION ALL SELECT '棺材板', '夜宵', 'meal'
  UNION ALL SELECT '棺材板', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 674 担仔面：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '担仔面' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '担仔面', '面', 'type'
  UNION ALL SELECT '担仔面', '鲜', 'taste'
  UNION ALL SELECT '担仔面', '重口', 'taste'
  UNION ALL SELECT '担仔面', '开心', 'mood'
  UNION ALL SELECT '担仔面', '午餐', 'meal'
  UNION ALL SELECT '担仔面', '夜宵', 'meal'
  UNION ALL SELECT '担仔面', '猪肉', 'ingredient'
  UNION ALL SELECT '担仔面', '葱', 'ingredient'
  UNION ALL SELECT '担仔面', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 675 台湾肉圆：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '台湾肉圆' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '台湾肉圆', '小食', 'type'
  UNION ALL SELECT '台湾肉圆', '鲜', 'taste'
  UNION ALL SELECT '台湾肉圆', '开心', 'mood'
  UNION ALL SELECT '台湾肉圆', '下午茶', 'meal'
  UNION ALL SELECT '台湾肉圆', '猪肉', 'ingredient'
  UNION ALL SELECT '台湾肉圆', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 676 甜不辣：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '甜不辣' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '甜不辣', '小食', 'type'
  UNION ALL SELECT '甜不辣', '鲜', 'taste'
  UNION ALL SELECT '甜不辣', '油炸', 'health'
  UNION ALL SELECT '甜不辣', '开心', 'mood'
  UNION ALL SELECT '甜不辣', '下午茶', 'meal'
  UNION ALL SELECT '甜不辣', '夜宵', 'meal'
  UNION ALL SELECT '甜不辣', '海鲜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 677 芋圆冰：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '芋圆冰' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '芋圆冰', '甜品', 'type'
  UNION ALL SELECT '芋圆冰', '甜', 'taste'
  UNION ALL SELECT '芋圆冰', '开心', 'mood'
  UNION ALL SELECT '芋圆冰', '下午茶', 'meal'
  UNION ALL SELECT '芋圆冰', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 678 刨冰：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '刨冰' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '刨冰', '甜品', 'type'
  UNION ALL SELECT '刨冰', '甜', 'taste'
  UNION ALL SELECT '刨冰', '开心', 'mood'
  UNION ALL SELECT '刨冰', '平静', 'mood'
  UNION ALL SELECT '刨冰', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 679 烧仙草：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '烧仙草' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '烧仙草', '饮品', 'type'
  UNION ALL SELECT '烧仙草', '甜', 'taste'
  UNION ALL SELECT '烧仙草', '开心', 'mood'
  UNION ALL SELECT '烧仙草', '平静', 'mood'
  UNION ALL SELECT '烧仙草', '下午茶', 'meal'
  UNION ALL SELECT '烧仙草', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 680 冬瓜茶：5 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '冬瓜茶' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '冬瓜茶', '饮品', 'type'
  UNION ALL SELECT '冬瓜茶', '甜', 'taste'
  UNION ALL SELECT '冬瓜茶', '开心', 'mood'
  UNION ALL SELECT '冬瓜茶', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 681 红豆奶茶：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '红豆奶茶' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '红豆奶茶', '饮品', 'type'
  UNION ALL SELECT '红豆奶茶', '甜', 'taste'
  UNION ALL SELECT '红豆奶茶', '开心', 'mood'
  UNION ALL SELECT '红豆奶茶', '下午茶', 'meal'
  UNION ALL SELECT '红豆奶茶', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 682 抹茶拿铁：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '抹茶拿铁' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '抹茶拿铁', '饮品', 'type'
  UNION ALL SELECT '抹茶拿铁', '甜', 'taste'
  UNION ALL SELECT '抹茶拿铁', '开心', 'mood'
  UNION ALL SELECT '抹茶拿铁', '下午茶', 'meal'
  UNION ALL SELECT '抹茶拿铁', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 683 柠檬水：5 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '柠檬水' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '柠檬水', '饮品', 'type'
  UNION ALL SELECT '柠檬水', '酸甜', 'taste'
  UNION ALL SELECT '柠檬水', '开心', 'mood'
  UNION ALL SELECT '柠檬水', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 684 柠檬茶：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '柠檬茶' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '柠檬茶', '饮品', 'type'
  UNION ALL SELECT '柠檬茶', '酸甜', 'taste'
  UNION ALL SELECT '柠檬茶', '甜', 'taste'
  UNION ALL SELECT '柠檬茶', '开心', 'mood'
  UNION ALL SELECT '柠檬茶', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 685 蜂蜜柚子茶：5 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '蜂蜜柚子茶' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '蜂蜜柚子茶', '饮品', 'type'
  UNION ALL SELECT '蜂蜜柚子茶', '甜', 'taste'
  UNION ALL SELECT '蜂蜜柚子茶', '开心', 'mood'
  UNION ALL SELECT '蜂蜜柚子茶', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 686 百香果茶：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '百香果茶' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '百香果茶', '饮品', 'type'
  UNION ALL SELECT '百香果茶', '酸甜', 'taste'
  UNION ALL SELECT '百香果茶', '甜', 'taste'
  UNION ALL SELECT '百香果茶', '开心', 'mood'
  UNION ALL SELECT '百香果茶', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 687 芒果奶昔：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '芒果奶昔' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '芒果奶昔', '饮品', 'type'
  UNION ALL SELECT '芒果奶昔', '甜', 'taste'
  UNION ALL SELECT '芒果奶昔', '高蛋白', 'health'
  UNION ALL SELECT '芒果奶昔', '开心', 'mood'
  UNION ALL SELECT '芒果奶昔', '下午茶', 'meal'
  UNION ALL SELECT '芒果奶昔', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 688 草莓奶昔：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '草莓奶昔' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '草莓奶昔', '饮品', 'type'
  UNION ALL SELECT '草莓奶昔', '甜', 'taste'
  UNION ALL SELECT '草莓奶昔', '高蛋白', 'health'
  UNION ALL SELECT '草莓奶昔', '开心', 'mood'
  UNION ALL SELECT '草莓奶昔', '下午茶', 'meal'
  UNION ALL SELECT '草莓奶昔', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 689 香蕉牛奶：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '香蕉牛奶' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '香蕉牛奶', '饮品', 'type'
  UNION ALL SELECT '香蕉牛奶', '甜', 'taste'
  UNION ALL SELECT '香蕉牛奶', '高蛋白', 'health'
  UNION ALL SELECT '香蕉牛奶', '开心', 'mood'
  UNION ALL SELECT '香蕉牛奶', '下午茶', 'meal'
  UNION ALL SELECT '香蕉牛奶', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 690 酸梅汤：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '酸梅汤' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '酸梅汤', '饮品', 'type'
  UNION ALL SELECT '酸梅汤', '酸甜', 'taste'
  UNION ALL SELECT '酸梅汤', '开心', 'mood'
  UNION ALL SELECT '酸梅汤', '没胃口', 'mood'
  UNION ALL SELECT '酸梅汤', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 691 豆浆：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '豆浆' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '豆浆', '饮品', 'type'
  UNION ALL SELECT '豆浆', '清淡', 'taste'
  UNION ALL SELECT '豆浆', '高蛋白', 'health'
  UNION ALL SELECT '豆浆', '开心', 'mood'
  UNION ALL SELECT '豆浆', '平静', 'mood'
  UNION ALL SELECT '豆浆', '早餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 692 甜豆花：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '甜豆花' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '甜豆花', '甜品', 'type'
  UNION ALL SELECT '甜豆花', '甜', 'taste'
  UNION ALL SELECT '甜豆花', '开心', 'mood'
  UNION ALL SELECT '甜豆花', '早餐', 'meal'
  UNION ALL SELECT '甜豆花', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 693 咸豆花：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '咸豆花' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '咸豆花', '小食', 'type'
  UNION ALL SELECT '咸豆花', '鲜', 'taste'
  UNION ALL SELECT '咸豆花', '重口', 'taste'
  UNION ALL SELECT '咸豆花', '高蛋白', 'health'
  UNION ALL SELECT '咸豆花', '没胃口', 'mood'
  UNION ALL SELECT '咸豆花', '开心', 'mood'
  UNION ALL SELECT '咸豆花', '早餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 694 银耳莲子羹：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '银耳莲子羹' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '银耳莲子羹', '甜品', 'type'
  UNION ALL SELECT '银耳莲子羹', '甜', 'taste'
  UNION ALL SELECT '银耳莲子羹', '平静', 'mood'
  UNION ALL SELECT '银耳莲子羹', '疲惫', 'mood'
  UNION ALL SELECT '银耳莲子羹', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 695 冰糖雪梨：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '冰糖雪梨' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '冰糖雪梨', '甜品', 'type'
  UNION ALL SELECT '冰糖雪梨', '甜', 'taste'
  UNION ALL SELECT '冰糖雪梨', '平静', 'mood'
  UNION ALL SELECT '冰糖雪梨', '疲惫', 'mood'
  UNION ALL SELECT '冰糖雪梨', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 696 炒酸奶：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '炒酸奶' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '炒酸奶', '甜品', 'type'
  UNION ALL SELECT '炒酸奶', '甜', 'taste'
  UNION ALL SELECT '炒酸奶', '开心', 'mood'
  UNION ALL SELECT '炒酸奶', '下午茶', 'meal'
  UNION ALL SELECT '炒酸奶', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 697 芒果西米露：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '芒果西米露' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '芒果西米露', '甜品', 'type'
  UNION ALL SELECT '芒果西米露', '甜', 'taste'
  UNION ALL SELECT '芒果西米露', '开心', 'mood'
  UNION ALL SELECT '芒果西米露', '下午茶', 'meal'
  UNION ALL SELECT '芒果西米露', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 698 椰子冻：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '椰子冻' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '椰子冻', '甜品', 'type'
  UNION ALL SELECT '椰子冻', '甜', 'taste'
  UNION ALL SELECT '椰子冻', '开心', 'mood'
  UNION ALL SELECT '椰子冻', '下午茶', 'meal'
  UNION ALL SELECT '椰子冻', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 699 炸鸡排：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '炸鸡排' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '炸鸡排', '炸物', 'type'
  UNION ALL SELECT '炸鸡排', '鲜', 'taste'
  UNION ALL SELECT '炸鸡排', '重口', 'taste'
  UNION ALL SELECT '炸鸡排', '油炸', 'health'
  UNION ALL SELECT '炸鸡排', '开心', 'mood'
  UNION ALL SELECT '炸鸡排', '想解压', 'mood'
  UNION ALL SELECT '炸鸡排', '下午茶', 'meal'
  UNION ALL SELECT '炸鸡排', '夜宵', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 700 鸡米花：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '鸡米花' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '鸡米花', '炸物', 'type'
  UNION ALL SELECT '鸡米花', '鲜', 'taste'
  UNION ALL SELECT '鸡米花', '重口', 'taste'
  UNION ALL SELECT '鸡米花', '油炸', 'health'
  UNION ALL SELECT '鸡米花', '开心', 'mood'
  UNION ALL SELECT '鸡米花', '下午茶', 'meal'
  UNION ALL SELECT '鸡米花', '夜宵', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 701 炸洋葱圈：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '炸洋葱圈' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '炸洋葱圈', '炸物', 'type'
  UNION ALL SELECT '炸洋葱圈', '鲜', 'taste'
  UNION ALL SELECT '炸洋葱圈', '油炸', 'health'
  UNION ALL SELECT '炸洋葱圈', '开心', 'mood'
  UNION ALL SELECT '炸洋葱圈', '下午茶', 'meal'
  UNION ALL SELECT '炸洋葱圈', '洋葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 702 炸年糕：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '炸年糕' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '炸年糕', '炸物', 'type'
  UNION ALL SELECT '炸年糕', '甜', 'taste'
  UNION ALL SELECT '炸年糕', '油炸', 'health'
  UNION ALL SELECT '炸年糕', '开心', 'mood'
  UNION ALL SELECT '炸年糕', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 703 鸡柳：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '鸡柳' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '鸡柳', '炸物', 'type'
  UNION ALL SELECT '鸡柳', '鲜', 'taste'
  UNION ALL SELECT '鸡柳', '油炸', 'health'
  UNION ALL SELECT '鸡柳', '开心', 'mood'
  UNION ALL SELECT '鸡柳', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 704 烤玉米：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '烤玉米' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '烤玉米', '烧烤', 'type'
  UNION ALL SELECT '烤玉米', '甜', 'taste'
  UNION ALL SELECT '烤玉米', '蔬菜', 'health'
  UNION ALL SELECT '烤玉米', '开心', 'mood'
  UNION ALL SELECT '烤玉米', '午餐', 'meal'
  UNION ALL SELECT '烤玉米', '晚餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 705 烤韭菜：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '烤韭菜' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '烤韭菜', '烧烤', 'type'
  UNION ALL SELECT '烤韭菜', '重口', 'taste'
  UNION ALL SELECT '烤韭菜', '鲜', 'taste'
  UNION ALL SELECT '烤韭菜', '蔬菜', 'health'
  UNION ALL SELECT '烤韭菜', '开心', 'mood'
  UNION ALL SELECT '烤韭菜', '晚餐', 'meal'
  UNION ALL SELECT '烤韭菜', '夜宵', 'meal'
  UNION ALL SELECT '烤韭菜', '韭菜', 'ingredient'
  UNION ALL SELECT '烤韭菜', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 706 烤茄子：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '烤茄子' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '烤茄子', '烧烤', 'type'
  UNION ALL SELECT '烤茄子', '重口', 'taste'
  UNION ALL SELECT '烤茄子', '辣', 'taste'
  UNION ALL SELECT '烤茄子', '蔬菜', 'health'
  UNION ALL SELECT '烤茄子', '开心', 'mood'
  UNION ALL SELECT '烤茄子', '晚餐', 'meal'
  UNION ALL SELECT '烤茄子', '夜宵', 'meal'
  UNION ALL SELECT '烤茄子', '蒜', 'ingredient'
  UNION ALL SELECT '烤茄子', '青椒', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 707 烤生蚝：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '烤生蚝' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '烤生蚝', '烧烤', 'type'
  UNION ALL SELECT '烤生蚝', '鲜', 'taste'
  UNION ALL SELECT '烤生蚝', '高蛋白', 'health'
  UNION ALL SELECT '烤生蚝', '开心', 'mood'
  UNION ALL SELECT '烤生蚝', '晚餐', 'meal'
  UNION ALL SELECT '烤生蚝', '夜宵', 'meal'
  UNION ALL SELECT '烤生蚝', '海鲜', 'ingredient'
  UNION ALL SELECT '烤生蚝', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 708 烤五花肉：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '烤五花肉' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '烤五花肉', '烧烤', 'type'
  UNION ALL SELECT '烤五花肉', '鲜', 'taste'
  UNION ALL SELECT '烤五花肉', '重口', 'taste'
  UNION ALL SELECT '烤五花肉', '高蛋白', 'health'
  UNION ALL SELECT '烤五花肉', '开心', 'mood'
  UNION ALL SELECT '烤五花肉', '晚餐', 'meal'
  UNION ALL SELECT '烤五花肉', '猪肉', 'ingredient'
  UNION ALL SELECT '烤五花肉', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 709 卤蛋：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '卤蛋' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '卤蛋', '小食', 'type'
  UNION ALL SELECT '卤蛋', '鲜', 'taste'
  UNION ALL SELECT '卤蛋', '重口', 'taste'
  UNION ALL SELECT '卤蛋', '高蛋白', 'health'
  UNION ALL SELECT '卤蛋', '开心', 'mood'
  UNION ALL SELECT '卤蛋', '早餐', 'meal'
  UNION ALL SELECT '卤蛋', '下午茶', 'meal'
  UNION ALL SELECT '卤蛋', '鸡蛋', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 710 卤豆干：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '卤豆干' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '卤豆干', '小食', 'type'
  UNION ALL SELECT '卤豆干', '鲜', 'taste'
  UNION ALL SELECT '卤豆干', '甜', 'taste'
  UNION ALL SELECT '卤豆干', '高蛋白', 'health'
  UNION ALL SELECT '卤豆干', '开心', 'mood'
  UNION ALL SELECT '卤豆干', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 711 卤海带：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '卤海带' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '卤海带', '小食', 'type'
  UNION ALL SELECT '卤海带', '鲜', 'taste'
  UNION ALL SELECT '卤海带', '辣', 'taste'
  UNION ALL SELECT '卤海带', '低脂', 'health'
  UNION ALL SELECT '卤海带', '开心', 'mood'
  UNION ALL SELECT '卤海带', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 712 卤藕片：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '卤藕片' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '卤藕片', '小食', 'type'
  UNION ALL SELECT '卤藕片', '鲜', 'taste'
  UNION ALL SELECT '卤藕片', '辣', 'taste'
  UNION ALL SELECT '卤藕片', '蔬菜', 'health'
  UNION ALL SELECT '卤藕片', '开心', 'mood'
  UNION ALL SELECT '卤藕片', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 713 酸辣无骨鸡爪：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '酸辣无骨鸡爪' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '酸辣无骨鸡爪', '小食', 'type'
  UNION ALL SELECT '酸辣无骨鸡爪', '酸甜', 'taste'
  UNION ALL SELECT '酸辣无骨鸡爪', '辣', 'taste'
  UNION ALL SELECT '酸辣无骨鸡爪', '高蛋白', 'health'
  UNION ALL SELECT '酸辣无骨鸡爪', '开心', 'mood'
  UNION ALL SELECT '酸辣无骨鸡爪', '想解压', 'mood'
  UNION ALL SELECT '酸辣无骨鸡爪', '下午茶', 'meal'
  UNION ALL SELECT '酸辣无骨鸡爪', '夜宵', 'meal'
  UNION ALL SELECT '酸辣无骨鸡爪', '蒜', 'ingredient'
  UNION ALL SELECT '酸辣无骨鸡爪', '青椒', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 714 凉拌木耳：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '凉拌木耳' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '凉拌木耳', '凉菜', 'type'
  UNION ALL SELECT '凉拌木耳', '酸甜', 'taste'
  UNION ALL SELECT '凉拌木耳', '辣', 'taste'
  UNION ALL SELECT '凉拌木耳', '蔬菜', 'health'
  UNION ALL SELECT '凉拌木耳', '没胃口', 'mood'
  UNION ALL SELECT '凉拌木耳', '午餐', 'meal'
  UNION ALL SELECT '凉拌木耳', '晚餐', 'meal'
  UNION ALL SELECT '凉拌木耳', '蒜', 'ingredient'
  UNION ALL SELECT '凉拌木耳', '香菜', 'ingredient'
  UNION ALL SELECT '凉拌木耳', '青椒', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 715 皮蛋豆腐：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '皮蛋豆腐' AS dish_name, '其他' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '皮蛋豆腐', '凉菜', 'type'
  UNION ALL SELECT '皮蛋豆腐', '鲜', 'taste'
  UNION ALL SELECT '皮蛋豆腐', '清淡', 'taste'
  UNION ALL SELECT '皮蛋豆腐', '高蛋白', 'health'
  UNION ALL SELECT '皮蛋豆腐', '没胃口', 'mood'
  UNION ALL SELECT '皮蛋豆腐', '午餐', 'meal'
  UNION ALL SELECT '皮蛋豆腐', '晚餐', 'meal'
  UNION ALL SELECT '皮蛋豆腐', '葱', 'ingredient'
  UNION ALL SELECT '皮蛋豆腐', '姜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 716 三文鱼寿司：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '三文鱼寿司' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '三文鱼寿司', '饭', 'type'
  UNION ALL SELECT '三文鱼寿司', '鲜', 'taste'
  UNION ALL SELECT '三文鱼寿司', '高蛋白', 'health'
  UNION ALL SELECT '三文鱼寿司', '开心', 'mood'
  UNION ALL SELECT '三文鱼寿司', '午餐', 'meal'
  UNION ALL SELECT '三文鱼寿司', '晚餐', 'meal'
  UNION ALL SELECT '三文鱼寿司', '海鲜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 717 金枪鱼寿司：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '金枪鱼寿司' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '金枪鱼寿司', '饭', 'type'
  UNION ALL SELECT '金枪鱼寿司', '鲜', 'taste'
  UNION ALL SELECT '金枪鱼寿司', '高蛋白', 'health'
  UNION ALL SELECT '金枪鱼寿司', '开心', 'mood'
  UNION ALL SELECT '金枪鱼寿司', '午餐', 'meal'
  UNION ALL SELECT '金枪鱼寿司', '晚餐', 'meal'
  UNION ALL SELECT '金枪鱼寿司', '海鲜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 718 鳗鱼寿司：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '鳗鱼寿司' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '鳗鱼寿司', '饭', 'type'
  UNION ALL SELECT '鳗鱼寿司', '甜', 'taste'
  UNION ALL SELECT '鳗鱼寿司', '鲜', 'taste'
  UNION ALL SELECT '鳗鱼寿司', '高蛋白', 'health'
  UNION ALL SELECT '鳗鱼寿司', '开心', 'mood'
  UNION ALL SELECT '鳗鱼寿司', '午餐', 'meal'
  UNION ALL SELECT '鳗鱼寿司', '晚餐', 'meal'
  UNION ALL SELECT '鳗鱼寿司', '海鲜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 719 玉子寿司：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '玉子寿司' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '玉子寿司', '饭', 'type'
  UNION ALL SELECT '玉子寿司', '甜', 'taste'
  UNION ALL SELECT '玉子寿司', '鲜', 'taste'
  UNION ALL SELECT '玉子寿司', '高蛋白', 'health'
  UNION ALL SELECT '玉子寿司', '开心', 'mood'
  UNION ALL SELECT '玉子寿司', '午餐', 'meal'
  UNION ALL SELECT '玉子寿司', '晚餐', 'meal'
  UNION ALL SELECT '玉子寿司', '鸡蛋', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 720 三文鱼丼：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '三文鱼丼' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '三文鱼丼', '饭', 'type'
  UNION ALL SELECT '三文鱼丼', '鲜', 'taste'
  UNION ALL SELECT '三文鱼丼', '高蛋白', 'health'
  UNION ALL SELECT '三文鱼丼', '开心', 'mood'
  UNION ALL SELECT '三文鱼丼', '想犒劳自己', 'mood'
  UNION ALL SELECT '三文鱼丼', '午餐', 'meal'
  UNION ALL SELECT '三文鱼丼', '晚餐', 'meal'
  UNION ALL SELECT '三文鱼丼', '海鲜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 721 海鲜丼：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '海鲜丼' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '海鲜丼', '饭', 'type'
  UNION ALL SELECT '海鲜丼', '鲜', 'taste'
  UNION ALL SELECT '海鲜丼', '高蛋白', 'health'
  UNION ALL SELECT '海鲜丼', '想犒劳自己', 'mood'
  UNION ALL SELECT '海鲜丼', '午餐', 'meal'
  UNION ALL SELECT '海鲜丼', '晚餐', 'meal'
  UNION ALL SELECT '海鲜丼', '海鲜', 'ingredient'
  UNION ALL SELECT '海鲜丼', '鸡蛋', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 722 牛丼：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '牛丼' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '牛丼', '饭', 'type'
  UNION ALL SELECT '牛丼', '甜', 'taste'
  UNION ALL SELECT '牛丼', '鲜', 'taste'
  UNION ALL SELECT '牛丼', '高蛋白', 'health'
  UNION ALL SELECT '牛丼', '开心', 'mood'
  UNION ALL SELECT '牛丼', '午餐', 'meal'
  UNION ALL SELECT '牛丼', '晚餐', 'meal'
  UNION ALL SELECT '牛丼', '牛羊肉', 'ingredient'
  UNION ALL SELECT '牛丼', '洋葱', 'ingredient'
  UNION ALL SELECT '牛丼', '鸡蛋', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 723 猪排丼：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '猪排丼' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '猪排丼', '饭', 'type'
  UNION ALL SELECT '猪排丼', '鲜', 'taste'
  UNION ALL SELECT '猪排丼', '高蛋白', 'health'
  UNION ALL SELECT '猪排丼', '油炸', 'health'
  UNION ALL SELECT '猪排丼', '开心', 'mood'
  UNION ALL SELECT '猪排丼', '想犒劳自己', 'mood'
  UNION ALL SELECT '猪排丼', '午餐', 'meal'
  UNION ALL SELECT '猪排丼', '晚餐', 'meal'
  UNION ALL SELECT '猪排丼', '猪肉', 'ingredient'
  UNION ALL SELECT '猪排丼', '鸡蛋', 'ingredient'
  UNION ALL SELECT '猪排丼', '洋葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 724 天丼：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '天丼' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '天丼', '饭', 'type'
  UNION ALL SELECT '天丼', '鲜', 'taste'
  UNION ALL SELECT '天丼', '高蛋白', 'health'
  UNION ALL SELECT '天丼', '油炸', 'health'
  UNION ALL SELECT '天丼', '开心', 'mood'
  UNION ALL SELECT '天丼', '午餐', 'meal'
  UNION ALL SELECT '天丼', '晚餐', 'meal'
  UNION ALL SELECT '天丼', '海鲜', 'ingredient'
  UNION ALL SELECT '天丼', '鸡蛋', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 725 鳗鱼茶泡饭：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '鳗鱼茶泡饭' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '鳗鱼茶泡饭', '饭', 'type'
  UNION ALL SELECT '鳗鱼茶泡饭', '鲜', 'taste'
  UNION ALL SELECT '鳗鱼茶泡饭', '清淡', 'taste'
  UNION ALL SELECT '鳗鱼茶泡饭', '高蛋白', 'health'
  UNION ALL SELECT '鳗鱼茶泡饭', '平静', 'mood'
  UNION ALL SELECT '鳗鱼茶泡饭', '想犒劳自己', 'mood'
  UNION ALL SELECT '鳗鱼茶泡饭', '午餐', 'meal'
  UNION ALL SELECT '鳗鱼茶泡饭', '晚餐', 'meal'
  UNION ALL SELECT '鳗鱼茶泡饭', '海鲜', 'ingredient'
  UNION ALL SELECT '鳗鱼茶泡饭', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 726 日式烤肉：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '日式烤肉' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '日式烤肉', '烧烤', 'type'
  UNION ALL SELECT '日式烤肉', '鲜', 'taste'
  UNION ALL SELECT '日式烤肉', '重口', 'taste'
  UNION ALL SELECT '日式烤肉', '高蛋白', 'health'
  UNION ALL SELECT '日式烤肉', '想犒劳自己', 'mood'
  UNION ALL SELECT '日式烤肉', '晚餐', 'meal'
  UNION ALL SELECT '日式烤肉', '牛羊肉', 'ingredient'
  UNION ALL SELECT '日式烤肉', '蒜', 'ingredient'
  UNION ALL SELECT '日式烤肉', '洋葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 727 日式烧鸟：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '日式烧鸟' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '日式烧鸟', '烧烤', 'type'
  UNION ALL SELECT '日式烧鸟', '鲜', 'taste'
  UNION ALL SELECT '日式烧鸟', '重口', 'taste'
  UNION ALL SELECT '日式烧鸟', '高蛋白', 'health'
  UNION ALL SELECT '日式烧鸟', '开心', 'mood'
  UNION ALL SELECT '日式烧鸟', '晚餐', 'meal'
  UNION ALL SELECT '日式烧鸟', '夜宵', 'meal'
  UNION ALL SELECT '日式烧鸟', '葱', 'ingredient'
  UNION ALL SELECT '日式烧鸟', '姜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 728 盐烤秋刀鱼：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '盐烤秋刀鱼' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '盐烤秋刀鱼', '烧烤', 'type'
  UNION ALL SELECT '盐烤秋刀鱼', '鲜', 'taste'
  UNION ALL SELECT '盐烤秋刀鱼', '高蛋白', 'health'
  UNION ALL SELECT '盐烤秋刀鱼', '平静', 'mood'
  UNION ALL SELECT '盐烤秋刀鱼', '午餐', 'meal'
  UNION ALL SELECT '盐烤秋刀鱼', '晚餐', 'meal'
  UNION ALL SELECT '盐烤秋刀鱼', '海鲜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 729 烤鳗鱼：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '烤鳗鱼' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '烤鳗鱼', '烧烤', 'type'
  UNION ALL SELECT '烤鳗鱼', '甜', 'taste'
  UNION ALL SELECT '烤鳗鱼', '鲜', 'taste'
  UNION ALL SELECT '烤鳗鱼', '高蛋白', 'health'
  UNION ALL SELECT '烤鳗鱼', '想犒劳自己', 'mood'
  UNION ALL SELECT '烤鳗鱼', '午餐', 'meal'
  UNION ALL SELECT '烤鳗鱼', '晚餐', 'meal'
  UNION ALL SELECT '烤鳗鱼', '海鲜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 730 厚蛋烧：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '厚蛋烧' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '厚蛋烧', '小食', 'type'
  UNION ALL SELECT '厚蛋烧', '甜', 'taste'
  UNION ALL SELECT '厚蛋烧', '鲜', 'taste'
  UNION ALL SELECT '厚蛋烧', '高蛋白', 'health'
  UNION ALL SELECT '厚蛋烧', '开心', 'mood'
  UNION ALL SELECT '厚蛋烧', '早餐', 'meal'
  UNION ALL SELECT '厚蛋烧', '午餐', 'meal'
  UNION ALL SELECT '厚蛋烧', '鸡蛋', 'ingredient'
  UNION ALL SELECT '厚蛋烧', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 731 日式炸猪排：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '日式炸猪排' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '日式炸猪排', '炸物', 'type'
  UNION ALL SELECT '日式炸猪排', '鲜', 'taste'
  UNION ALL SELECT '日式炸猪排', '高蛋白', 'health'
  UNION ALL SELECT '日式炸猪排', '油炸', 'health'
  UNION ALL SELECT '日式炸猪排', '开心', 'mood'
  UNION ALL SELECT '日式炸猪排', '想犒劳自己', 'mood'
  UNION ALL SELECT '日式炸猪排', '午餐', 'meal'
  UNION ALL SELECT '日式炸猪排', '晚餐', 'meal'
  UNION ALL SELECT '日式炸猪排', '猪肉', 'ingredient'
  UNION ALL SELECT '日式炸猪排', '鸡蛋', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 732 唐扬鸡块：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '唐扬鸡块' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '唐扬鸡块', '炸物', 'type'
  UNION ALL SELECT '唐扬鸡块', '鲜', 'taste'
  UNION ALL SELECT '唐扬鸡块', '重口', 'taste'
  UNION ALL SELECT '唐扬鸡块', '高蛋白', 'health'
  UNION ALL SELECT '唐扬鸡块', '油炸', 'health'
  UNION ALL SELECT '唐扬鸡块', '开心', 'mood'
  UNION ALL SELECT '唐扬鸡块', '午餐', 'meal'
  UNION ALL SELECT '唐扬鸡块', '晚餐', 'meal'
  UNION ALL SELECT '唐扬鸡块', '夜宵', 'meal'
  UNION ALL SELECT '唐扬鸡块', '姜', 'ingredient'
  UNION ALL SELECT '唐扬鸡块', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 733 可乐饼：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '可乐饼' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '可乐饼', '炸物', 'type'
  UNION ALL SELECT '可乐饼', '鲜', 'taste'
  UNION ALL SELECT '可乐饼', '油炸', 'health'
  UNION ALL SELECT '可乐饼', '开心', 'mood'
  UNION ALL SELECT '可乐饼', '下午茶', 'meal'
  UNION ALL SELECT '可乐饼', '午餐', 'meal'
  UNION ALL SELECT '可乐饼', '鸡蛋', 'ingredient'
  UNION ALL SELECT '可乐饼', '猪肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 734 炸鸡软骨：8 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '炸鸡软骨' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '炸鸡软骨', '炸物', 'type'
  UNION ALL SELECT '炸鸡软骨', '鲜', 'taste'
  UNION ALL SELECT '炸鸡软骨', '重口', 'taste'
  UNION ALL SELECT '炸鸡软骨', '油炸', 'health'
  UNION ALL SELECT '炸鸡软骨', '开心', 'mood'
  UNION ALL SELECT '炸鸡软骨', '下午茶', 'meal'
  UNION ALL SELECT '炸鸡软骨', '夜宵', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 735 大阪烧：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '大阪烧' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '大阪烧', '饼', 'type'
  UNION ALL SELECT '大阪烧', '鲜', 'taste'
  UNION ALL SELECT '大阪烧', '重口', 'taste'
  UNION ALL SELECT '大阪烧', '高蛋白', 'health'
  UNION ALL SELECT '大阪烧', '开心', 'mood'
  UNION ALL SELECT '大阪烧', '午餐', 'meal'
  UNION ALL SELECT '大阪烧', '晚餐', 'meal'
  UNION ALL SELECT '大阪烧', '海鲜', 'ingredient'
  UNION ALL SELECT '大阪烧', '鸡蛋', 'ingredient'
  UNION ALL SELECT '大阪烧', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 736 日式煎饺：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '日式煎饺' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '日式煎饺', '小食', 'type'
  UNION ALL SELECT '日式煎饺', '鲜', 'taste'
  UNION ALL SELECT '日式煎饺', '高蛋白', 'health'
  UNION ALL SELECT '日式煎饺', '开心', 'mood'
  UNION ALL SELECT '日式煎饺', '午餐', 'meal'
  UNION ALL SELECT '日式煎饺', '晚餐', 'meal'
  UNION ALL SELECT '日式煎饺', '猪肉', 'ingredient'
  UNION ALL SELECT '日式煎饺', '韭菜', 'ingredient'
  UNION ALL SELECT '日式煎饺', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 737 日式茶碗蒸：13 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '日式茶碗蒸' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '日式茶碗蒸', '小食', 'type'
  UNION ALL SELECT '日式茶碗蒸', '清淡', 'taste'
  UNION ALL SELECT '日式茶碗蒸', '鲜', 'taste'
  UNION ALL SELECT '日式茶碗蒸', '高蛋白', 'health'
  UNION ALL SELECT '日式茶碗蒸', '没胃口', 'mood'
  UNION ALL SELECT '日式茶碗蒸', '平静', 'mood'
  UNION ALL SELECT '日式茶碗蒸', '早餐', 'meal'
  UNION ALL SELECT '日式茶碗蒸', '午餐', 'meal'
  UNION ALL SELECT '日式茶碗蒸', '晚餐', 'meal'
  UNION ALL SELECT '日式茶碗蒸', '鸡蛋', 'ingredient'
  UNION ALL SELECT '日式茶碗蒸', '海鲜', 'ingredient'
  UNION ALL SELECT '日式茶碗蒸', '香菇', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 738 猪肉味噌汤：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '猪肉味噌汤' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '猪肉味噌汤', '汤', 'type'
  UNION ALL SELECT '猪肉味噌汤', '鲜', 'taste'
  UNION ALL SELECT '猪肉味噌汤', '重口', 'taste'
  UNION ALL SELECT '猪肉味噌汤', '高蛋白', 'health'
  UNION ALL SELECT '猪肉味噌汤', '开心', 'mood'
  UNION ALL SELECT '猪肉味噌汤', '午餐', 'meal'
  UNION ALL SELECT '猪肉味噌汤', '晚餐', 'meal'
  UNION ALL SELECT '猪肉味噌汤', '猪肉', 'ingredient'
  UNION ALL SELECT '猪肉味噌汤', '萝卜', 'ingredient'
  UNION ALL SELECT '猪肉味噌汤', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 739 石狩锅：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '石狩锅' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '石狩锅', '火锅', 'type'
  UNION ALL SELECT '石狩锅', '鲜', 'taste'
  UNION ALL SELECT '石狩锅', '清淡', 'taste'
  UNION ALL SELECT '石狩锅', '高蛋白', 'health'
  UNION ALL SELECT '石狩锅', '想犒劳自己', 'mood'
  UNION ALL SELECT '石狩锅', '晚餐', 'meal'
  UNION ALL SELECT '石狩锅', '海鲜', 'ingredient'
  UNION ALL SELECT '石狩锅', '姜', 'ingredient'
  UNION ALL SELECT '石狩锅', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 740 涮涮锅：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '涮涮锅' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '涮涮锅', '火锅', 'type'
  UNION ALL SELECT '涮涮锅', '清淡', 'taste'
  UNION ALL SELECT '涮涮锅', '鲜', 'taste'
  UNION ALL SELECT '涮涮锅', '高蛋白', 'health'
  UNION ALL SELECT '涮涮锅', '开心', 'mood'
  UNION ALL SELECT '涮涮锅', '想犒劳自己', 'mood'
  UNION ALL SELECT '涮涮锅', '晚餐', 'meal'
  UNION ALL SELECT '涮涮锅', '牛羊肉', 'ingredient'
  UNION ALL SELECT '涮涮锅', '萝卜', 'ingredient'
  UNION ALL SELECT '涮涮锅', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 741 相扑火锅：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '相扑火锅' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '相扑火锅', '火锅', 'type'
  UNION ALL SELECT '相扑火锅', '鲜', 'taste'
  UNION ALL SELECT '相扑火锅', '重口', 'taste'
  UNION ALL SELECT '相扑火锅', '高蛋白', 'health'
  UNION ALL SELECT '相扑火锅', '想犒劳自己', 'mood'
  UNION ALL SELECT '相扑火锅', '晚餐', 'meal'
  UNION ALL SELECT '相扑火锅', '猪肉', 'ingredient'
  UNION ALL SELECT '相扑火锅', '鸡蛋', 'ingredient'
  UNION ALL SELECT '相扑火锅', '萝卜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 742 日式咖喱乌冬：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '日式咖喱乌冬' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '日式咖喱乌冬', '面', 'type'
  UNION ALL SELECT '日式咖喱乌冬', '鲜', 'taste'
  UNION ALL SELECT '日式咖喱乌冬', '重口', 'taste'
  UNION ALL SELECT '日式咖喱乌冬', '开心', 'mood'
  UNION ALL SELECT '日式咖喱乌冬', '午餐', 'meal'
  UNION ALL SELECT '日式咖喱乌冬', '晚餐', 'meal'
  UNION ALL SELECT '日式咖喱乌冬', '猪肉', 'ingredient'
  UNION ALL SELECT '日式咖喱乌冬', '洋葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 743 天妇罗乌冬：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '天妇罗乌冬' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '天妇罗乌冬', '面', 'type'
  UNION ALL SELECT '天妇罗乌冬', '鲜', 'taste'
  UNION ALL SELECT '天妇罗乌冬', '高蛋白', 'health'
  UNION ALL SELECT '天妇罗乌冬', '油炸', 'health'
  UNION ALL SELECT '天妇罗乌冬', '开心', 'mood'
  UNION ALL SELECT '天妇罗乌冬', '午餐', 'meal'
  UNION ALL SELECT '天妇罗乌冬', '晚餐', 'meal'
  UNION ALL SELECT '天妇罗乌冬', '海鲜', 'ingredient'
  UNION ALL SELECT '天妇罗乌冬', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 744 狐乌冬：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '狐乌冬' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '狐乌冬', '面', 'type'
  UNION ALL SELECT '狐乌冬', '清淡', 'taste'
  UNION ALL SELECT '狐乌冬', '鲜', 'taste'
  UNION ALL SELECT '狐乌冬', '低脂', 'health'
  UNION ALL SELECT '狐乌冬', '平静', 'mood'
  UNION ALL SELECT '狐乌冬', '疲惫', 'mood'
  UNION ALL SELECT '狐乌冬', '午餐', 'meal'
  UNION ALL SELECT '狐乌冬', '晚餐', 'meal'
  UNION ALL SELECT '狐乌冬', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 745 冷乌冬：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '冷乌冬' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '冷乌冬', '面', 'type'
  UNION ALL SELECT '冷乌冬', '清淡', 'taste'
  UNION ALL SELECT '冷乌冬', '鲜', 'taste'
  UNION ALL SELECT '冷乌冬', '低脂', 'health'
  UNION ALL SELECT '冷乌冬', '平静', 'mood'
  UNION ALL SELECT '冷乌冬', '没胃口', 'mood'
  UNION ALL SELECT '冷乌冬', '午餐', 'meal'
  UNION ALL SELECT '冷乌冬', '晚餐', 'meal'
  UNION ALL SELECT '冷乌冬', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 746 荞麦凉面：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '荞麦凉面' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '荞麦凉面', '面', 'type'
  UNION ALL SELECT '荞麦凉面', '清淡', 'taste'
  UNION ALL SELECT '荞麦凉面', '鲜', 'taste'
  UNION ALL SELECT '荞麦凉面', '低脂', 'health'
  UNION ALL SELECT '荞麦凉面', '平静', 'mood'
  UNION ALL SELECT '荞麦凉面', '午餐', 'meal'
  UNION ALL SELECT '荞麦凉面', '晚餐', 'meal'
  UNION ALL SELECT '荞麦凉面', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 747 日式炒面：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '日式炒面' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '日式炒面', '面', 'type'
  UNION ALL SELECT '日式炒面', '鲜', 'taste'
  UNION ALL SELECT '日式炒面', '重口', 'taste'
  UNION ALL SELECT '日式炒面', '开心', 'mood'
  UNION ALL SELECT '日式炒面', '午餐', 'meal'
  UNION ALL SELECT '日式炒面', '晚餐', 'meal'
  UNION ALL SELECT '日式炒面', '猪肉', 'ingredient'
  UNION ALL SELECT '日式炒面', '青椒', 'ingredient'
  UNION ALL SELECT '日式炒面', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 748 酱油拉面：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '酱油拉面' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '酱油拉面', '面', 'type'
  UNION ALL SELECT '酱油拉面', '鲜', 'taste'
  UNION ALL SELECT '酱油拉面', '清淡', 'taste'
  UNION ALL SELECT '酱油拉面', '高蛋白', 'health'
  UNION ALL SELECT '酱油拉面', '开心', 'mood'
  UNION ALL SELECT '酱油拉面', '疲惫', 'mood'
  UNION ALL SELECT '酱油拉面', '午餐', 'meal'
  UNION ALL SELECT '酱油拉面', '晚餐', 'meal'
  UNION ALL SELECT '酱油拉面', '猪肉', 'ingredient'
  UNION ALL SELECT '酱油拉面', '鸡蛋', 'ingredient'
  UNION ALL SELECT '酱油拉面', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 749 味噌拉面：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '味噌拉面' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '味噌拉面', '面', 'type'
  UNION ALL SELECT '味噌拉面', '鲜', 'taste'
  UNION ALL SELECT '味噌拉面', '重口', 'taste'
  UNION ALL SELECT '味噌拉面', '高蛋白', 'health'
  UNION ALL SELECT '味噌拉面', '开心', 'mood'
  UNION ALL SELECT '味噌拉面', '想解压', 'mood'
  UNION ALL SELECT '味噌拉面', '午餐', 'meal'
  UNION ALL SELECT '味噌拉面', '晚餐', 'meal'
  UNION ALL SELECT '味噌拉面', '猪肉', 'ingredient'
  UNION ALL SELECT '味噌拉面', '葱', 'ingredient'
  UNION ALL SELECT '味噌拉面', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 750 盐味拉面：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '盐味拉面' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '盐味拉面', '面', 'type'
  UNION ALL SELECT '盐味拉面', '清淡', 'taste'
  UNION ALL SELECT '盐味拉面', '鲜', 'taste'
  UNION ALL SELECT '盐味拉面', '高蛋白', 'health'
  UNION ALL SELECT '盐味拉面', '平静', 'mood'
  UNION ALL SELECT '盐味拉面', '午餐', 'meal'
  UNION ALL SELECT '盐味拉面', '晚餐', 'meal'
  UNION ALL SELECT '盐味拉面', '猪肉', 'ingredient'
  UNION ALL SELECT '盐味拉面', '鸡蛋', 'ingredient'
  UNION ALL SELECT '盐味拉面', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 751 海鲜拉面：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '海鲜拉面' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '海鲜拉面', '面', 'type'
  UNION ALL SELECT '海鲜拉面', '鲜', 'taste'
  UNION ALL SELECT '海鲜拉面', '高蛋白', 'health'
  UNION ALL SELECT '海鲜拉面', '开心', 'mood'
  UNION ALL SELECT '海鲜拉面', '午餐', 'meal'
  UNION ALL SELECT '海鲜拉面', '晚餐', 'meal'
  UNION ALL SELECT '海鲜拉面', '海鲜', 'ingredient'
  UNION ALL SELECT '海鲜拉面', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 752 沾面：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '沾面' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '沾面', '面', 'type'
  UNION ALL SELECT '沾面', '鲜', 'taste'
  UNION ALL SELECT '沾面', '重口', 'taste'
  UNION ALL SELECT '沾面', '高蛋白', 'health'
  UNION ALL SELECT '沾面', '开心', 'mood'
  UNION ALL SELECT '沾面', '午餐', 'meal'
  UNION ALL SELECT '沾面', '晚餐', 'meal'
  UNION ALL SELECT '沾面', '猪肉', 'ingredient'
  UNION ALL SELECT '沾面', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 753 烤饭团：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '烤饭团' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '烤饭团', '饭', 'type'
  UNION ALL SELECT '烤饭团', '鲜', 'taste'
  UNION ALL SELECT '烤饭团', '开心', 'mood'
  UNION ALL SELECT '烤饭团', '早餐', 'meal'
  UNION ALL SELECT '烤饭团', '下午茶', 'meal'
  UNION ALL SELECT '烤饭团', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 754 茶泡饭：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '茶泡饭' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '茶泡饭', '饭', 'type'
  UNION ALL SELECT '茶泡饭', '清淡', 'taste'
  UNION ALL SELECT '茶泡饭', '鲜', 'taste'
  UNION ALL SELECT '茶泡饭', '低脂', 'health'
  UNION ALL SELECT '茶泡饭', '没胃口', 'mood'
  UNION ALL SELECT '茶泡饭', '疲惫', 'mood'
  UNION ALL SELECT '茶泡饭', '早餐', 'meal'
  UNION ALL SELECT '茶泡饭', '夜宵', 'meal'
  UNION ALL SELECT '茶泡饭', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 755 日式蛋包饭：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '日式蛋包饭' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '日式蛋包饭', '饭', 'type'
  UNION ALL SELECT '日式蛋包饭', '酸甜', 'taste'
  UNION ALL SELECT '日式蛋包饭', '鲜', 'taste'
  UNION ALL SELECT '日式蛋包饭', '高蛋白', 'health'
  UNION ALL SELECT '日式蛋包饭', '开心', 'mood'
  UNION ALL SELECT '日式蛋包饭', '午餐', 'meal'
  UNION ALL SELECT '日式蛋包饭', '晚餐', 'meal'
  UNION ALL SELECT '日式蛋包饭', '鸡蛋', 'ingredient'
  UNION ALL SELECT '日式蛋包饭', '牛奶', 'ingredient'
  UNION ALL SELECT '日式蛋包饭', '洋葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 756 日式汉堡排：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '日式汉堡排' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '日式汉堡排', '家常菜', 'type'
  UNION ALL SELECT '日式汉堡排', '鲜', 'taste'
  UNION ALL SELECT '日式汉堡排', '重口', 'taste'
  UNION ALL SELECT '日式汉堡排', '高蛋白', 'health'
  UNION ALL SELECT '日式汉堡排', '开心', 'mood'
  UNION ALL SELECT '日式汉堡排', '想犒劳自己', 'mood'
  UNION ALL SELECT '日式汉堡排', '午餐', 'meal'
  UNION ALL SELECT '日式汉堡排', '晚餐', 'meal'
  UNION ALL SELECT '日式汉堡排', '牛羊肉', 'ingredient'
  UNION ALL SELECT '日式汉堡排', '洋葱', 'ingredient'
  UNION ALL SELECT '日式汉堡排', '鸡蛋', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 757 日式南蛮鸡：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '日式南蛮鸡' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '日式南蛮鸡', '家常菜', 'type'
  UNION ALL SELECT '日式南蛮鸡', '酸甜', 'taste'
  UNION ALL SELECT '日式南蛮鸡', '鲜', 'taste'
  UNION ALL SELECT '日式南蛮鸡', '高蛋白', 'health'
  UNION ALL SELECT '日式南蛮鸡', '油炸', 'health'
  UNION ALL SELECT '日式南蛮鸡', '开心', 'mood'
  UNION ALL SELECT '日式南蛮鸡', '午餐', 'meal'
  UNION ALL SELECT '日式南蛮鸡', '晚餐', 'meal'
  UNION ALL SELECT '日式南蛮鸡', '鸡蛋', 'ingredient'
  UNION ALL SELECT '日式南蛮鸡', '洋葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 758 日式煮鱼：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '日式煮鱼' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '日式煮鱼', '家常菜', 'type'
  UNION ALL SELECT '日式煮鱼', '甜', 'taste'
  UNION ALL SELECT '日式煮鱼', '鲜', 'taste'
  UNION ALL SELECT '日式煮鱼', '高蛋白', 'health'
  UNION ALL SELECT '日式煮鱼', '平静', 'mood'
  UNION ALL SELECT '日式煮鱼', '午餐', 'meal'
  UNION ALL SELECT '日式煮鱼', '晚餐', 'meal'
  UNION ALL SELECT '日式煮鱼', '海鲜', 'ingredient'
  UNION ALL SELECT '日式煮鱼', '姜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 759 日式腌萝卜：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '日式腌萝卜' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '日式腌萝卜', '凉菜', 'type'
  UNION ALL SELECT '日式腌萝卜', '酸甜', 'taste'
  UNION ALL SELECT '日式腌萝卜', '清淡', 'taste'
  UNION ALL SELECT '日式腌萝卜', '蔬菜', 'health'
  UNION ALL SELECT '日式腌萝卜', '没胃口', 'mood'
  UNION ALL SELECT '日式腌萝卜', '早餐', 'meal'
  UNION ALL SELECT '日式腌萝卜', '午餐', 'meal'
  UNION ALL SELECT '日式腌萝卜', '萝卜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 760 日式纳豆：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '日式纳豆' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '日式纳豆', '小食', 'type'
  UNION ALL SELECT '日式纳豆', '重口', 'taste'
  UNION ALL SELECT '日式纳豆', '高蛋白', 'health'
  UNION ALL SELECT '日式纳豆', '开心', 'mood'
  UNION ALL SELECT '日式纳豆', '早餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 761 日式抹茶蛋糕：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '日式抹茶蛋糕' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '日式抹茶蛋糕', '甜品', 'type'
  UNION ALL SELECT '日式抹茶蛋糕', '甜', 'taste'
  UNION ALL SELECT '日式抹茶蛋糕', '开心', 'mood'
  UNION ALL SELECT '日式抹茶蛋糕', '下午茶', 'meal'
  UNION ALL SELECT '日式抹茶蛋糕', '牛奶', 'ingredient'
  UNION ALL SELECT '日式抹茶蛋糕', '鸡蛋', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 762 日式铜锣烧：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '日式铜锣烧' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '日式铜锣烧', '甜品', 'type'
  UNION ALL SELECT '日式铜锣烧', '甜', 'taste'
  UNION ALL SELECT '日式铜锣烧', '开心', 'mood'
  UNION ALL SELECT '日式铜锣烧', '下午茶', 'meal'
  UNION ALL SELECT '日式铜锣烧', '鸡蛋', 'ingredient'
  UNION ALL SELECT '日式铜锣烧', '牛奶', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 763 日式和果子：5 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '日式和果子' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '日式和果子', '甜品', 'type'
  UNION ALL SELECT '日式和果子', '甜', 'taste'
  UNION ALL SELECT '日式和果子', '开心', 'mood'
  UNION ALL SELECT '日式和果子', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 764 日式水信玄饼：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '日式水信玄饼' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '日式水信玄饼', '甜品', 'type'
  UNION ALL SELECT '日式水信玄饼', '清淡', 'taste'
  UNION ALL SELECT '日式水信玄饼', '甜', 'taste'
  UNION ALL SELECT '日式水信玄饼', '开心', 'mood'
  UNION ALL SELECT '日式水信玄饼', '平静', 'mood'
  UNION ALL SELECT '日式水信玄饼', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 765 日式布丁：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '日式布丁' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '日式布丁', '甜品', 'type'
  UNION ALL SELECT '日式布丁', '甜', 'taste'
  UNION ALL SELECT '日式布丁', '开心', 'mood'
  UNION ALL SELECT '日式布丁', '下午茶', 'meal'
  UNION ALL SELECT '日式布丁', '牛奶', 'ingredient'
  UNION ALL SELECT '日式布丁', '鸡蛋', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 766 石锅拌饭：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '石锅拌饭' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '石锅拌饭', '饭', 'type'
  UNION ALL SELECT '石锅拌饭', '鲜', 'taste'
  UNION ALL SELECT '石锅拌饭', '辣', 'taste'
  UNION ALL SELECT '石锅拌饭', '高蛋白', 'health'
  UNION ALL SELECT '石锅拌饭', '开心', 'mood'
  UNION ALL SELECT '石锅拌饭', '午餐', 'meal'
  UNION ALL SELECT '石锅拌饭', '晚餐', 'meal'
  UNION ALL SELECT '石锅拌饭', '牛羊肉', 'ingredient'
  UNION ALL SELECT '石锅拌饭', '鸡蛋', 'ingredient'
  UNION ALL SELECT '石锅拌饭', '萝卜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 767 韩式烤肉：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '韩式烤肉' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '韩式烤肉', '烧烤', 'type'
  UNION ALL SELECT '韩式烤肉', '鲜', 'taste'
  UNION ALL SELECT '韩式烤肉', '重口', 'taste'
  UNION ALL SELECT '韩式烤肉', '高蛋白', 'health'
  UNION ALL SELECT '韩式烤肉', '想犒劳自己', 'mood'
  UNION ALL SELECT '韩式烤肉', '晚餐', 'meal'
  UNION ALL SELECT '韩式烤肉', '猪肉', 'ingredient'
  UNION ALL SELECT '韩式烤肉', '牛羊肉', 'ingredient'
  UNION ALL SELECT '韩式烤肉', '蒜', 'ingredient'
  UNION ALL SELECT '韩式烤肉', '洋葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 768 猪五花烤肉：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '猪五花烤肉' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '猪五花烤肉', '烧烤', 'type'
  UNION ALL SELECT '猪五花烤肉', '重口', 'taste'
  UNION ALL SELECT '猪五花烤肉', '鲜', 'taste'
  UNION ALL SELECT '猪五花烤肉', '高蛋白', 'health'
  UNION ALL SELECT '猪五花烤肉', '开心', 'mood'
  UNION ALL SELECT '猪五花烤肉', '晚餐', 'meal'
  UNION ALL SELECT '猪五花烤肉', '猪肉', 'ingredient'
  UNION ALL SELECT '猪五花烤肉', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 769 烤牛肠：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '烤牛肠' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '烤牛肠', '烧烤', 'type'
  UNION ALL SELECT '烤牛肠', '重口', 'taste'
  UNION ALL SELECT '烤牛肠', '鲜', 'taste'
  UNION ALL SELECT '烤牛肠', '高蛋白', 'health'
  UNION ALL SELECT '烤牛肠', '开心', 'mood'
  UNION ALL SELECT '烤牛肠', '想解压', 'mood'
  UNION ALL SELECT '烤牛肠', '晚餐', 'meal'
  UNION ALL SELECT '烤牛肠', '夜宵', 'meal'
  UNION ALL SELECT '烤牛肠', '内脏', 'ingredient'
  UNION ALL SELECT '烤牛肠', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 770 韩式烤牛肉：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '韩式烤牛肉' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '韩式烤牛肉', '烧烤', 'type'
  UNION ALL SELECT '韩式烤牛肉', '甜', 'taste'
  UNION ALL SELECT '韩式烤牛肉', '鲜', 'taste'
  UNION ALL SELECT '韩式烤牛肉', '高蛋白', 'health'
  UNION ALL SELECT '韩式烤牛肉', '想犒劳自己', 'mood'
  UNION ALL SELECT '韩式烤牛肉', '晚餐', 'meal'
  UNION ALL SELECT '韩式烤牛肉', '牛羊肉', 'ingredient'
  UNION ALL SELECT '韩式烤牛肉', '洋葱', 'ingredient'
  UNION ALL SELECT '韩式烤牛肉', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 771 韩式参鸡汤：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '韩式参鸡汤' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '韩式参鸡汤', '汤', 'type'
  UNION ALL SELECT '韩式参鸡汤', '清淡', 'taste'
  UNION ALL SELECT '韩式参鸡汤', '鲜', 'taste'
  UNION ALL SELECT '韩式参鸡汤', '高蛋白', 'health'
  UNION ALL SELECT '韩式参鸡汤', '平静', 'mood'
  UNION ALL SELECT '韩式参鸡汤', '疲惫', 'mood'
  UNION ALL SELECT '韩式参鸡汤', '午餐', 'meal'
  UNION ALL SELECT '韩式参鸡汤', '晚餐', 'meal'
  UNION ALL SELECT '韩式参鸡汤', '姜', 'ingredient'
  UNION ALL SELECT '韩式参鸡汤', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 772 韩式牛骨汤：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '韩式牛骨汤' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '韩式牛骨汤', '汤', 'type'
  UNION ALL SELECT '韩式牛骨汤', '清淡', 'taste'
  UNION ALL SELECT '韩式牛骨汤', '鲜', 'taste'
  UNION ALL SELECT '韩式牛骨汤', '高蛋白', 'health'
  UNION ALL SELECT '韩式牛骨汤', '平静', 'mood'
  UNION ALL SELECT '韩式牛骨汤', '疲惫', 'mood'
  UNION ALL SELECT '韩式牛骨汤', '午餐', 'meal'
  UNION ALL SELECT '韩式牛骨汤', '晚餐', 'meal'
  UNION ALL SELECT '韩式牛骨汤', '牛羊肉', 'ingredient'
  UNION ALL SELECT '韩式牛骨汤', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 773 大酱汤：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '大酱汤' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '大酱汤', '汤', 'type'
  UNION ALL SELECT '大酱汤', '鲜', 'taste'
  UNION ALL SELECT '大酱汤', '重口', 'taste'
  UNION ALL SELECT '大酱汤', '开心', 'mood'
  UNION ALL SELECT '大酱汤', '疲惫', 'mood'
  UNION ALL SELECT '大酱汤', '午餐', 'meal'
  UNION ALL SELECT '大酱汤', '晚餐', 'meal'
  UNION ALL SELECT '大酱汤', '猪肉', 'ingredient'
  UNION ALL SELECT '大酱汤', '青椒', 'ingredient'
  UNION ALL SELECT '大酱汤', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 774 嫩豆腐汤：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '嫩豆腐汤' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '嫩豆腐汤', '汤', 'type'
  UNION ALL SELECT '嫩豆腐汤', '鲜', 'taste'
  UNION ALL SELECT '嫩豆腐汤', '辣', 'taste'
  UNION ALL SELECT '嫩豆腐汤', '高蛋白', 'health'
  UNION ALL SELECT '嫩豆腐汤', '开心', 'mood'
  UNION ALL SELECT '嫩豆腐汤', '没胃口', 'mood'
  UNION ALL SELECT '嫩豆腐汤', '午餐', 'meal'
  UNION ALL SELECT '嫩豆腐汤', '晚餐', 'meal'
  UNION ALL SELECT '嫩豆腐汤', '鸡蛋', 'ingredient'
  UNION ALL SELECT '嫩豆腐汤', '海鲜', 'ingredient'
  UNION ALL SELECT '嫩豆腐汤', '青椒', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 775 韩式海带汤：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '韩式海带汤' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '韩式海带汤', '汤', 'type'
  UNION ALL SELECT '韩式海带汤', '清淡', 'taste'
  UNION ALL SELECT '韩式海带汤', '鲜', 'taste'
  UNION ALL SELECT '韩式海带汤', '低脂', 'health'
  UNION ALL SELECT '韩式海带汤', '平静', 'mood'
  UNION ALL SELECT '韩式海带汤', '疲惫', 'mood'
  UNION ALL SELECT '韩式海带汤', '早餐', 'meal'
  UNION ALL SELECT '韩式海带汤', '午餐', 'meal'
  UNION ALL SELECT '韩式海带汤', '牛羊肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 776 辣牛肉汤：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '辣牛肉汤' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '辣牛肉汤', '汤', 'type'
  UNION ALL SELECT '辣牛肉汤', '辣', 'taste'
  UNION ALL SELECT '辣牛肉汤', '重口', 'taste'
  UNION ALL SELECT '辣牛肉汤', '高蛋白', 'health'
  UNION ALL SELECT '辣牛肉汤', '想解压', 'mood'
  UNION ALL SELECT '辣牛肉汤', '午餐', 'meal'
  UNION ALL SELECT '辣牛肉汤', '晚餐', 'meal'
  UNION ALL SELECT '辣牛肉汤', '牛羊肉', 'ingredient'
  UNION ALL SELECT '辣牛肉汤', '葱', 'ingredient'
  UNION ALL SELECT '辣牛肉汤', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 777 韩式土豆排骨汤：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '韩式土豆排骨汤' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '韩式土豆排骨汤', '汤', 'type'
  UNION ALL SELECT '韩式土豆排骨汤', '鲜', 'taste'
  UNION ALL SELECT '韩式土豆排骨汤', '重口', 'taste'
  UNION ALL SELECT '韩式土豆排骨汤', '高蛋白', 'health'
  UNION ALL SELECT '韩式土豆排骨汤', '开心', 'mood'
  UNION ALL SELECT '韩式土豆排骨汤', '午餐', 'meal'
  UNION ALL SELECT '韩式土豆排骨汤', '晚餐', 'meal'
  UNION ALL SELECT '韩式土豆排骨汤', '猪肉', 'ingredient'
  UNION ALL SELECT '韩式土豆排骨汤', '萝卜', 'ingredient'
  UNION ALL SELECT '韩式土豆排骨汤', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 778 春川辣炒鸡：12 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '春川辣炒鸡' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '春川辣炒鸡', '家常菜', 'type'
  UNION ALL SELECT '春川辣炒鸡', '辣', 'taste'
  UNION ALL SELECT '春川辣炒鸡', '重口', 'taste'
  UNION ALL SELECT '春川辣炒鸡', '高蛋白', 'health'
  UNION ALL SELECT '春川辣炒鸡', '开心', 'mood'
  UNION ALL SELECT '春川辣炒鸡', '想解压', 'mood'
  UNION ALL SELECT '春川辣炒鸡', '午餐', 'meal'
  UNION ALL SELECT '春川辣炒鸡', '晚餐', 'meal'
  UNION ALL SELECT '春川辣炒鸡', '青椒', 'ingredient'
  UNION ALL SELECT '春川辣炒鸡', '洋葱', 'ingredient'
  UNION ALL SELECT '春川辣炒鸡', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 779 辣炒五花肉：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '辣炒五花肉' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '辣炒五花肉', '家常菜', 'type'
  UNION ALL SELECT '辣炒五花肉', '辣', 'taste'
  UNION ALL SELECT '辣炒五花肉', '重口', 'taste'
  UNION ALL SELECT '辣炒五花肉', '高蛋白', 'health'
  UNION ALL SELECT '辣炒五花肉', '想解压', 'mood'
  UNION ALL SELECT '辣炒五花肉', '午餐', 'meal'
  UNION ALL SELECT '辣炒五花肉', '晚餐', 'meal'
  UNION ALL SELECT '辣炒五花肉', '猪肉', 'ingredient'
  UNION ALL SELECT '辣炒五花肉', '青椒', 'ingredient'
  UNION ALL SELECT '辣炒五花肉', '洋葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 780 韩式炒牛肉：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '韩式炒牛肉' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '韩式炒牛肉', '家常菜', 'type'
  UNION ALL SELECT '韩式炒牛肉', '甜', 'taste'
  UNION ALL SELECT '韩式炒牛肉', '鲜', 'taste'
  UNION ALL SELECT '韩式炒牛肉', '高蛋白', 'health'
  UNION ALL SELECT '韩式炒牛肉', '开心', 'mood'
  UNION ALL SELECT '韩式炒牛肉', '午餐', 'meal'
  UNION ALL SELECT '韩式炒牛肉', '晚餐', 'meal'
  UNION ALL SELECT '韩式炒牛肉', '牛羊肉', 'ingredient'
  UNION ALL SELECT '韩式炒牛肉', '洋葱', 'ingredient'
  UNION ALL SELECT '韩式炒牛肉', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 781 韩式炖排骨：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '韩式炖排骨' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '韩式炖排骨', '家常菜', 'type'
  UNION ALL SELECT '韩式炖排骨', '甜', 'taste'
  UNION ALL SELECT '韩式炖排骨', '重口', 'taste'
  UNION ALL SELECT '韩式炖排骨', '高蛋白', 'health'
  UNION ALL SELECT '韩式炖排骨', '想犒劳自己', 'mood'
  UNION ALL SELECT '韩式炖排骨', '午餐', 'meal'
  UNION ALL SELECT '韩式炖排骨', '晚餐', 'meal'
  UNION ALL SELECT '韩式炖排骨', '猪肉', 'ingredient'
  UNION ALL SELECT '韩式炖排骨', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 782 安东炖鸡：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '安东炖鸡' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '安东炖鸡', '家常菜', 'type'
  UNION ALL SELECT '安东炖鸡', '鲜', 'taste'
  UNION ALL SELECT '安东炖鸡', '重口', 'taste'
  UNION ALL SELECT '安东炖鸡', '高蛋白', 'health'
  UNION ALL SELECT '安东炖鸡', '开心', 'mood'
  UNION ALL SELECT '安东炖鸡', '午餐', 'meal'
  UNION ALL SELECT '安东炖鸡', '晚餐', 'meal'
  UNION ALL SELECT '安东炖鸡', '青椒', 'ingredient'
  UNION ALL SELECT '安东炖鸡', '洋葱', 'ingredient'
  UNION ALL SELECT '安东炖鸡', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 783 泡菜煎饼：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '泡菜煎饼' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '泡菜煎饼', '饼', 'type'
  UNION ALL SELECT '泡菜煎饼', '鲜', 'taste'
  UNION ALL SELECT '泡菜煎饼', '辣', 'taste'
  UNION ALL SELECT '泡菜煎饼', '开心', 'mood'
  UNION ALL SELECT '泡菜煎饼', '午餐', 'meal'
  UNION ALL SELECT '泡菜煎饼', '晚餐', 'meal'
  UNION ALL SELECT '泡菜煎饼', '鸡蛋', 'ingredient'
  UNION ALL SELECT '泡菜煎饼', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 784 海鲜葱饼：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '海鲜葱饼' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '海鲜葱饼', '饼', 'type'
  UNION ALL SELECT '海鲜葱饼', '鲜', 'taste'
  UNION ALL SELECT '海鲜葱饼', '高蛋白', 'health'
  UNION ALL SELECT '海鲜葱饼', '开心', 'mood'
  UNION ALL SELECT '海鲜葱饼', '午餐', 'meal'
  UNION ALL SELECT '海鲜葱饼', '晚餐', 'meal'
  UNION ALL SELECT '海鲜葱饼', '海鲜', 'ingredient'
  UNION ALL SELECT '海鲜葱饼', '鸡蛋', 'ingredient'
  UNION ALL SELECT '海鲜葱饼', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 785 韩式拳头饭：5 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '韩式拳头饭' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '韩式拳头饭', '饭', 'type'
  UNION ALL SELECT '韩式拳头饭', '鲜', 'taste'
  UNION ALL SELECT '韩式拳头饭', '开心', 'mood'
  UNION ALL SELECT '韩式拳头饭', '午餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 786 韩式炸酱面：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '韩式炸酱面' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '韩式炸酱面', '面', 'type'
  UNION ALL SELECT '韩式炸酱面', '甜', 'taste'
  UNION ALL SELECT '韩式炸酱面', '重口', 'taste'
  UNION ALL SELECT '韩式炸酱面', '开心', 'mood'
  UNION ALL SELECT '韩式炸酱面', '午餐', 'meal'
  UNION ALL SELECT '韩式炸酱面', '晚餐', 'meal'
  UNION ALL SELECT '韩式炸酱面', '猪肉', 'ingredient'
  UNION ALL SELECT '韩式炸酱面', '洋葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 787 韩式海鲜面：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '韩式海鲜面' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '韩式海鲜面', '面', 'type'
  UNION ALL SELECT '韩式海鲜面', '辣', 'taste'
  UNION ALL SELECT '韩式海鲜面', '鲜', 'taste'
  UNION ALL SELECT '韩式海鲜面', '开心', 'mood'
  UNION ALL SELECT '韩式海鲜面', '想解压', 'mood'
  UNION ALL SELECT '韩式海鲜面', '午餐', 'meal'
  UNION ALL SELECT '韩式海鲜面', '晚餐', 'meal'
  UNION ALL SELECT '韩式海鲜面', '海鲜', 'ingredient'
  UNION ALL SELECT '韩式海鲜面', '青椒', 'ingredient'
  UNION ALL SELECT '韩式海鲜面', '洋葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 788 韩式豆浆冷面：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '韩式豆浆冷面' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '韩式豆浆冷面', '面', 'type'
  UNION ALL SELECT '韩式豆浆冷面', '清淡', 'taste'
  UNION ALL SELECT '韩式豆浆冷面', '鲜', 'taste'
  UNION ALL SELECT '韩式豆浆冷面', '高蛋白', 'health'
  UNION ALL SELECT '韩式豆浆冷面', '平静', 'mood'
  UNION ALL SELECT '韩式豆浆冷面', '疲惫', 'mood'
  UNION ALL SELECT '韩式豆浆冷面', '午餐', 'meal'
  UNION ALL SELECT '韩式豆浆冷面', '晚餐', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 789 韩式拌冷面：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '韩式拌冷面' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '韩式拌冷面', '面', 'type'
  UNION ALL SELECT '韩式拌冷面', '辣', 'taste'
  UNION ALL SELECT '韩式拌冷面', '酸甜', 'taste'
  UNION ALL SELECT '韩式拌冷面', '没胃口', 'mood'
  UNION ALL SELECT '韩式拌冷面', '开心', 'mood'
  UNION ALL SELECT '韩式拌冷面', '午餐', 'meal'
  UNION ALL SELECT '韩式拌冷面', '晚餐', 'meal'
  UNION ALL SELECT '韩式拌冷面', '鸡蛋', 'ingredient'
  UNION ALL SELECT '韩式拌冷面', '萝卜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 790 韩式杂菜：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '韩式杂菜' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '韩式杂菜', '家常菜', 'type'
  UNION ALL SELECT '韩式杂菜', '甜', 'taste'
  UNION ALL SELECT '韩式杂菜', '鲜', 'taste'
  UNION ALL SELECT '韩式杂菜', '开心', 'mood'
  UNION ALL SELECT '韩式杂菜', '午餐', 'meal'
  UNION ALL SELECT '韩式杂菜', '晚餐', 'meal'
  UNION ALL SELECT '韩式杂菜', '猪肉', 'ingredient'
  UNION ALL SELECT '韩式杂菜', '香菇', 'ingredient'
  UNION ALL SELECT '韩式杂菜', '洋葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 791 韩式蒸蛋：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '韩式蒸蛋' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '韩式蒸蛋', '小食', 'type'
  UNION ALL SELECT '韩式蒸蛋', '鲜', 'taste'
  UNION ALL SELECT '韩式蒸蛋', '高蛋白', 'health'
  UNION ALL SELECT '韩式蒸蛋', '开心', 'mood'
  UNION ALL SELECT '韩式蒸蛋', '早餐', 'meal'
  UNION ALL SELECT '韩式蒸蛋', '午餐', 'meal'
  UNION ALL SELECT '韩式蒸蛋', '晚餐', 'meal'
  UNION ALL SELECT '韩式蒸蛋', '鸡蛋', 'ingredient'
  UNION ALL SELECT '韩式蒸蛋', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 792 韩式鸡蛋卷：9 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '韩式鸡蛋卷' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '韩式鸡蛋卷', '小食', 'type'
  UNION ALL SELECT '韩式鸡蛋卷', '鲜', 'taste'
  UNION ALL SELECT '韩式鸡蛋卷', '高蛋白', 'health'
  UNION ALL SELECT '韩式鸡蛋卷', '开心', 'mood'
  UNION ALL SELECT '韩式鸡蛋卷', '早餐', 'meal'
  UNION ALL SELECT '韩式鸡蛋卷', '午餐', 'meal'
  UNION ALL SELECT '韩式鸡蛋卷', '鸡蛋', 'ingredient'
  UNION ALL SELECT '韩式鸡蛋卷', '葱', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 793 韩式米肠：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '韩式米肠' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '韩式米肠', '小食', 'type'
  UNION ALL SELECT '韩式米肠', '鲜', 'taste'
  UNION ALL SELECT '韩式米肠', '重口', 'taste'
  UNION ALL SELECT '韩式米肠', '高蛋白', 'health'
  UNION ALL SELECT '韩式米肠', '开心', 'mood'
  UNION ALL SELECT '韩式米肠', '午餐', 'meal'
  UNION ALL SELECT '韩式米肠', '晚餐', 'meal'
  UNION ALL SELECT '韩式米肠', '内脏', 'ingredient'
  UNION ALL SELECT '韩式米肠', '猪肉', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 794 韩式鱼饼串：7 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '韩式鱼饼串' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '韩式鱼饼串', '小食', 'type'
  UNION ALL SELECT '韩式鱼饼串', '鲜', 'taste'
  UNION ALL SELECT '韩式鱼饼串', '开心', 'mood'
  UNION ALL SELECT '韩式鱼饼串', '下午茶', 'meal'
  UNION ALL SELECT '韩式鱼饼串', '夜宵', 'meal'
  UNION ALL SELECT '韩式鱼饼串', '海鲜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 795 韩式辣鸡爪：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '韩式辣鸡爪' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '韩式辣鸡爪', '小食', 'type'
  UNION ALL SELECT '韩式辣鸡爪', '辣', 'taste'
  UNION ALL SELECT '韩式辣鸡爪', '重口', 'taste'
  UNION ALL SELECT '韩式辣鸡爪', '高蛋白', 'health'
  UNION ALL SELECT '韩式辣鸡爪', '想解压', 'mood'
  UNION ALL SELECT '韩式辣鸡爪', '下午茶', 'meal'
  UNION ALL SELECT '韩式辣鸡爪', '夜宵', 'meal'
  UNION ALL SELECT '韩式辣鸡爪', '蒜', 'ingredient'
  UNION ALL SELECT '韩式辣鸡爪', '青椒', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 796 韩式泡菜：11 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '韩式泡菜' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '韩式泡菜', '凉菜', 'type'
  UNION ALL SELECT '韩式泡菜', '辣', 'taste'
  UNION ALL SELECT '韩式泡菜', '重口', 'taste'
  UNION ALL SELECT '韩式泡菜', '蔬菜', 'health'
  UNION ALL SELECT '韩式泡菜', '没胃口', 'mood'
  UNION ALL SELECT '韩式泡菜', '开心', 'mood'
  UNION ALL SELECT '韩式泡菜', '午餐', 'meal'
  UNION ALL SELECT '韩式泡菜', '晚餐', 'meal'
  UNION ALL SELECT '韩式泡菜', '蒜', 'ingredient'
  UNION ALL SELECT '韩式泡菜', '萝卜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 797 韩式萝卜泡菜：10 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '韩式萝卜泡菜' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '韩式萝卜泡菜', '凉菜', 'type'
  UNION ALL SELECT '韩式萝卜泡菜', '辣', 'taste'
  UNION ALL SELECT '韩式萝卜泡菜', '酸甜', 'taste'
  UNION ALL SELECT '韩式萝卜泡菜', '蔬菜', 'health'
  UNION ALL SELECT '韩式萝卜泡菜', '没胃口', 'mood'
  UNION ALL SELECT '韩式萝卜泡菜', '午餐', 'meal'
  UNION ALL SELECT '韩式萝卜泡菜', '晚餐', 'meal'
  UNION ALL SELECT '韩式萝卜泡菜', '萝卜', 'ingredient'
  UNION ALL SELECT '韩式萝卜泡菜', '蒜', 'ingredient'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 798 韩式甜米露：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '韩式甜米露' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '韩式甜米露', '饮品', 'type'
  UNION ALL SELECT '韩式甜米露', '甜', 'taste'
  UNION ALL SELECT '韩式甜米露', '开心', 'mood'
  UNION ALL SELECT '韩式甜米露', '平静', 'mood'
  UNION ALL SELECT '韩式甜米露', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 799 韩式柚子茶：5 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '韩式柚子茶' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '韩式柚子茶', '饮品', 'type'
  UNION ALL SELECT '韩式柚子茶', '甜', 'taste'
  UNION ALL SELECT '韩式柚子茶', '开心', 'mood'
  UNION ALL SELECT '韩式柚子茶', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;

-- 800 韩式大麦茶：6 个标签
INSERT IGNORE INTO dish_tags (dish_id, tag_id)
SELECT d.id, t.id FROM (
            SELECT '韩式大麦茶' AS dish_name, '日韩' AS tag_name, 'cuisine' AS tag_cat
  UNION ALL SELECT '韩式大麦茶', '饮品', 'type'
  UNION ALL SELECT '韩式大麦茶', '清淡', 'taste'
  UNION ALL SELECT '韩式大麦茶', '平静', 'mood'
  UNION ALL SELECT '韩式大麦茶', '午餐', 'meal'
  UNION ALL SELECT '韩式大麦茶', '下午茶', 'meal'
) m JOIN dishes d ON d.name = m.dish_name
    JOIN tags   t ON t.name = m.tag_name AND t.category = m.tag_cat;


-- 合计：800 道新菜 / 7330 条 dish_tags
