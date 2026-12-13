-- 防沉迷时长配置（S-46-b，0030 第 7 条）。数值由运营后台写入，仓库不提供任何默认值：
-- 表为空即“尚未配置”，下发接口返回 204。只允许一行（id 固定为 1）。
CREATE TABLE identity_playtime_config (
    id TINYINT NOT NULL PRIMARY KEY,
    daily_limit_minutes INT NOT NULL,
    reminder_lead_minutes INT NOT NULL,
    updated_by VARCHAR(64) NOT NULL,
    updated_at TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    CONSTRAINT chk_playtime_single CHECK (id = 1),
    CONSTRAINT chk_playtime_values CHECK (daily_limit_minutes > 0 AND reminder_lead_minutes >= 0
        AND reminder_lead_minutes < daily_limit_minutes)
);
