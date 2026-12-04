-- 监护人同意记录（S-15-g，0030 第 9 条）。只追加，不更新、不删除；撤回以新行（granted=false）表示。
CREATE TABLE identity_guardian_consent (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    occurred_at TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    parent_id VARCHAR(64) NOT NULL,
    student_id VARCHAR(64) NOT NULL,
    purpose VARCHAR(32) NOT NULL,
    granted BOOLEAN NOT NULL,
    CONSTRAINT fk_consent_parent FOREIGN KEY (parent_id) REFERENCES identity_account (user_id),
    CONSTRAINT fk_consent_student FOREIGN KEY (student_id) REFERENCES identity_account (user_id)
);
CREATE INDEX idx_consent_student ON identity_guardian_consent (student_id, purpose, id);
