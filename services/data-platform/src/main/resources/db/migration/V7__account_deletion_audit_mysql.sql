-- D-32 账号数据删除审计：只记时间、操作者、目标编号与删除行数，不记内容。
-- 删除后是否保留本审计、保留多久【待律师定】；缺省不删（保留期配置项见 data-inventory.md）。
CREATE TABLE account_deletion_audit (
    id             BIGINT      NOT NULL AUTO_INCREMENT,
    target_user_id VARCHAR(64) NOT NULL,
    operator       VARCHAR(32) NOT NULL,
    rows_deleted   INT         NOT NULL,
    deleted_at     DATETIME(3) NOT NULL,
    PRIMARY KEY (id),
    KEY idx_deletion_audit_target (target_user_id)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;
