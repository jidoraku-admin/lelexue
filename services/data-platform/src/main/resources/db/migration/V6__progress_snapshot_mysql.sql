-- 进度同步接收（D-28，#92）。每个 (user_id, unit_code) 只保留最新快照。
CREATE TABLE progress_snapshot (
    user_id       VARCHAR(64)   NOT NULL,
    unit_code     VARCHAR(32)   NOT NULL,
    progress_json VARCHAR(8192) NOT NULL,
    updated_at    DATETIME(3)   NOT NULL,
    PRIMARY KEY (user_id, unit_code)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;
