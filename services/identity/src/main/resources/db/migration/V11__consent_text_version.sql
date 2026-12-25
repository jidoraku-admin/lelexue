-- S-74-h：同意记录带文书版本。文书正文待律师定稿，现行文本标 v0；换文书只换版本号与数据。
ALTER TABLE identity_guardian_consent ADD COLUMN text_version VARCHAR(16) NOT NULL DEFAULT 'v0';
