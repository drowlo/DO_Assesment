SET lock_timeout = '2s';
SET statement_timeout = '10s';

ALTER TABLE orders
    ADD COLUMN IF NOT EXISTS currency_code CHAR(3) NULL;
