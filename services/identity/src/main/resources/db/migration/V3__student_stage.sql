-- 学生学段（0029 第 3 条，hub-contract §8.2）。可空；null 表示学科使用自身起步学段。
ALTER TABLE identity_account ADD COLUMN stage VARCHAR(16) NULL;
