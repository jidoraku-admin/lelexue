-- 运营人工重置家长口令（identity.md §9.8，S-16-b）。
ALTER TABLE identity_account ADD COLUMN must_change_password BOOLEAN NOT NULL DEFAULT FALSE;

-- 追加写审计。不含口令、临时口令及核验信息原文；verified_items 只存项目名。
CREATE TABLE identity_password_reset_audit (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    occurred_at TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    operator_id VARCHAR(64) NULL,
    target_parent_id VARCHAR(64) NOT NULL,
    ticket_id VARCHAR(64) NULL,
    verified_items VARCHAR(128) NOT NULL,
    result VARCHAR(32) NOT NULL,
    KEY idx_reset_audit_target (target_parent_id, occurred_at)
);
