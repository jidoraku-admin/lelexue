-- 纠错评价入口（S-72-a，决定 0092，docs/architecture/shared/feedback.md §1）。
-- account_id 只用于限频与去重，审核接口不返回；不存姓名、电话、照片、录音。
CREATE TABLE identity_feedback (
    id BIGINT NOT NULL AUTO_INCREMENT PRIMARY KEY,
    created_at TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    account_id VARCHAR(64) NOT NULL,
    submitter_role VARCHAR(16) NOT NULL,
    age_band VARCHAR(16) NULL,
    target_kind VARCHAR(16) NOT NULL,
    subject VARCHAR(16) NOT NULL,
    unit VARCHAR(32) NULL,
    lesson VARCHAR(32) NULL,
    target_id VARCHAR(64) NOT NULL,
    position_sec INT NULL,
    kind VARCHAR(16) NOT NULL,
    wrong_target VARCHAR(64) NULL,
    wrong_kind VARCHAR(32) NULL,
    expected VARCHAR(400) NULL,
    textbook_page VARCHAR(32) NULL,
    reasons VARCHAR(255) NULL,
    rating VARCHAR(8) NULL,
    scene_id VARCHAR(64) NULL,
    recent_ops TEXT NULL,
    evidence_complete BOOLEAN NOT NULL,
    category VARCHAR(24) NOT NULL,
    text VARCHAR(800) NULL,
    app_version VARCHAR(32) NULL,
    status VARCHAR(16) NOT NULL DEFAULT 'new',
    adopt_note VARCHAR(800) NULL,
    owner VARCHAR(16) NULL,
    reviewed_by VARCHAR(64) NULL,
    reviewed_at TIMESTAMP(3) NULL,
    INDEX idx_feedback_account_day (account_id, created_at),
    INDEX idx_feedback_status (status, created_at)
);

-- 老师（CLASS_OR_INSTITUTION，20 字符）的会话原先放不进 VARCHAR(16)，签发会失败；加宽后老师才能提交反馈。
ALTER TABLE identity_session MODIFY kind VARCHAR(32) NOT NULL;
