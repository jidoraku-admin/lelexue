-- 未成年人模式（identity.md §10，S-36-b）。只存出生年份，不存月日。
ALTER TABLE identity_account ADD COLUMN birth_year INT NULL;

CREATE TABLE identity_birth_year_audit (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    occurred_at TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    operator_id VARCHAR(64) NOT NULL,
    target_id VARCHAR(64) NOT NULL
);
