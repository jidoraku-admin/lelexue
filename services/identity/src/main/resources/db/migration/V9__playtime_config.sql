-- 防沉迷时长配置（S-46-b，0030 第 7 条）。单行表，数值由运营后台配置，迁移不写任何默认值：
-- 表中无行即「尚未配置」，下发接口返回 404，客户端不提醒。
CREATE TABLE identity_playtime_config (
    id TINYINT NOT NULL PRIMARY KEY,
    daily_limit_minutes INT NOT NULL,
    reminder_lead_minutes INT NOT NULL,
    updated_by VARCHAR(64) NOT NULL,
    updated_at TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3)
);
