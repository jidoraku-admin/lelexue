-- 家长登录凭证（docs/architecture/shared/identity.md §9.1，依据 0019、0020）。
-- 口令只保存 PBKDF2 哈希结果（含随机盐），不保存明文。
-- 登录名放宽到 20 位以容纳家长登录名（6–20 位）；学生登录名仍为 4–16 位，由规则层校验。
ALTER TABLE identity_account
  MODIFY login_name VARCHAR(20) NULL,
  ADD COLUMN password_hash VARCHAR(255) NULL;
