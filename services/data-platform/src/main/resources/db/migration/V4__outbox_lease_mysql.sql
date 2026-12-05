-- 发件箱多实例轮询：租约列（multi-instance-polling.md §3、§5；0037：租约默认 60 秒）。
ALTER TABLE outbox_event
    ADD COLUMN lease_owner VARCHAR(64) NULL,
    ADD COLUMN lease_until DATETIME(3) NULL,
    ADD KEY idx_outbox_status_lease (status, lease_until);
