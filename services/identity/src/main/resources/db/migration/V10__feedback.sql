-- 纠错评价入口（S-72-a，决定 0092，docs/architecture/shared/feedback.md 第 1 节）。
-- account_id 只用于限频与去重，审核接口不返回；不存姓名、电话、照片、录音。
CREATE TABLE identity_feedback (
    id BIGINT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    created_at TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    account_id VARCHAR(64) NOT NULL,
    dedup_key CHAR(64) NOT NULL,
    submitter_role VARCHAR(16) NOT NULL,
    age_band VARCHAR(16) NULL,
    target_kind VARCHAR(16) NOT NULL,
    subject VARCHAR(16) NOT NULL,
    unit VARCHAR(64) NULL,
    lesson VARCHAR(64) NULL,
    target_id VARCHAR(64) NULL,
    position_sec INT NULL,
    kind VARCHAR(16) NOT NULL,
    wrong_target VARCHAR(64) NULL,
    wrong_kind VARCHAR(32) NULL,
    expected VARCHAR(100) NULL,
    textbook_page VARCHAR(32) NULL,
    reasons VARCHAR(255) NULL,
    rating VARCHAR(8) NULL,
    scene_id VARCHAR(64) NULL,
    recent_ops VARCHAR(255) NULL,
    evidence_complete BOOLEAN NOT NULL,
    category VARCHAR(16) NOT NULL,
    text VARCHAR(200) NULL,
    app_version VARCHAR(32) NULL,
    status VARCHAR(16) NOT NULL DEFAULT 'new',
    adopt_note VARCHAR(500) NULL,
    owner VARCHAR(16) NULL,
    reviewed_by VARCHAR(64) NULL,
    reviewed_at TIMESTAMP(3) NULL,
    INDEX idx_feedback_account (account_id, created_at),
    INDEX idx_feedback_dedup (account_id, dedup_key),
    INDEX idx_feedback_status (status, subject)
);

-- 会话表 kind 原为 VARCHAR(16)，装不下 CLASS_OR_INSTITUTION（20 字符），老师会话无法签发；与 identity_account.kind 对齐为 32。
ALTER TABLE identity_session MODIFY kind VARCHAR(32) NOT NULL;
