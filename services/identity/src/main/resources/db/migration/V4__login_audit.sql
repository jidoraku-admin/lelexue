-- 登录审计（identity.md §9.4、§9.7，S-15-d）。不记录口令或其任何片段。
CREATE TABLE identity_login_audit (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    occurred_at TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    user_id VARCHAR(64) NULL,
    success BOOLEAN NOT NULL,
    source_ip VARCHAR(64) NULL
);
