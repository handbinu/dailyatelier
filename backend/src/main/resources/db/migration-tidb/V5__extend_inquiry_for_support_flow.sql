ALTER TABLE inquiry
    ADD COLUMN inquiry_type VARCHAR(20) NOT NULL DEFAULT 'OTHER' AFTER content;

ALTER TABLE inquiry
    ADD COLUMN email_alert BIT NOT NULL DEFAULT b'1' AFTER inquiry_type;

ALTER TABLE inquiry
    ADD COLUMN attachment_url VARCHAR(500) NULL AFTER email_alert;

ALTER TABLE inquiry
    ADD COLUMN attachment_name VARCHAR(255) NULL AFTER attachment_url;

ALTER TABLE inquiry
    ADD COLUMN attachment_resource_type VARCHAR(20) NULL AFTER attachment_name;

ALTER TABLE inquiry
    MODIFY COLUMN answer VARCHAR(1000) NULL;

ALTER TABLE inquiry
    ADD INDEX idx_inquiry_user_created (user_id, created_at, inquiry_id);

ALTER TABLE inquiry
    ADD INDEX idx_inquiry_answered_created (answered_at, created_at, inquiry_id);
