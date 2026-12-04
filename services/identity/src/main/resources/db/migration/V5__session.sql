-- 登录会话（identity.md §3，S-31-a）。只存令牌的 SHA-256，不存令牌原文。
CREATE TABLE identity_session (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    token_hash CHAR(64) NOT NULL,
    user_id VARCHAR(64) NOT NULL,
    kind VARCHAR(16) NOT NULL,
    issued_at TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    expires_at TIMESTAMP(3) NOT NULL,
    revoked_at TIMESTAMP(3) NULL,
    UNIQUE KEY uk_session_token (token_hash),
    KEY idx_session_user (user_id)
);
