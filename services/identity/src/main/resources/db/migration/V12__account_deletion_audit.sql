-- 账号数据删除审计（S-74-b）。只记时间、操作者、目标编号，不记被删内容；追加写。
CREATE TABLE identity_account_deletion_audit (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    occurred_at TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    actor_id VARCHAR(64) NOT NULL,
    target_id VARCHAR(64) NOT NULL,
    KEY idx_deletion_audit_target (target_id)
);
