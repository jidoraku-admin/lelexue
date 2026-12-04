-- 埋点入库（D-22a，#538）。event_id 为客户端生成的事件唯一键，主键冲突即重复投递。
-- 属性只存白名单键（英语 analytics.dart analyticsPropKeys），不存姓名、照片或语音。
CREATE TABLE analytics_event (
    event_id    VARCHAR(64)   NOT NULL,
    user_id     VARCHAR(64)   NOT NULL,
    subject     VARCHAR(32)   NOT NULL,
    event_type  VARCHAR(32)   NOT NULL,
    unit_code   VARCHAR(32)   NULL,
    props_json  VARCHAR(1024) NOT NULL,
    occurred_at DATETIME(3)   NOT NULL,
    received_at DATETIME(3)   NOT NULL,
    PRIMARY KEY (event_id),
    KEY idx_analytics_user_time (user_id, occurred_at)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;
