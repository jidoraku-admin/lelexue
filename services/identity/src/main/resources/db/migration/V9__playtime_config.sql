-- 防沉迷时长配置（S-46-b，0030 第 7 条）。单行，数值由管理员写入；迁移不写任何默认值。
CREATE TABLE identity_playtime_config (
    id INT PRIMARY KEY,
    daily_limit_minutes INT NOT NULL,
    reminder_lead_minutes INT NOT NULL,
    updated_at TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3)
);
