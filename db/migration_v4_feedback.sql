-- V4 (M4-d) 推荐反馈表：记录用户对推荐卡的接受/跳过/换一批，为后续记忆调权留数据。
-- 只记录菜名与动作，不记录对话原文；匿名用户沿用 V3 口径记为默认用户（users 最小 id，当前 id=1），删除用户时置 NULL。
CREATE TABLE IF NOT EXISTS recommendation_feedback (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  user_id INT NULL,
  dish_id INT NULL,
  dish_name VARCHAR(80) NOT NULL DEFAULT '',
  action VARCHAR(16) NOT NULL,
  source VARCHAR(16) NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (id),
  KEY idx_feedback_user_time (user_id, created_at),
  KEY idx_feedback_dish (dish_id),
  CONSTRAINT fk_feedback_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE SET NULL,
  CONSTRAINT fk_feedback_dish FOREIGN KEY (dish_id) REFERENCES dishes(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
