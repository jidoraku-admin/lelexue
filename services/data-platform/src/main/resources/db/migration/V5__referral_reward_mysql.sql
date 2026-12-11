-- 推荐奖励回写（D-17，#92）。event_id 沿用共通 S-24-c ReferralRewarded.eventId，主键冲突即重复投递。
-- 只存奖励事实（谁推荐、被推荐人、触发、种类、数量），不存姓名等个人信息；推荐回写涉及未成年人数据，
-- 上线开关须法务复核后打开（0075）。
CREATE TABLE referral_reward (
    event_id     VARCHAR(64) NOT NULL,
    referrer_id  VARCHAR(64) NOT NULL,
    referee_id   VARCHAR(64) NOT NULL,
    trigger_type VARCHAR(16) NOT NULL,
    kind         VARCHAR(16) NOT NULL,
    amount       INT         NOT NULL,
    occurred_at  DATETIME(3) NOT NULL,
    received_at  DATETIME(3) NOT NULL,
    PRIMARY KEY (event_id),
    KEY idx_referral_referrer_time (referrer_id, occurred_at)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;
