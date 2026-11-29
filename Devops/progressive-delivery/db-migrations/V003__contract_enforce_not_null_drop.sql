SET lock_timeout = '2s';

ALTER TABLE orders
    ADD CONSTRAINT chk_orders_currency_code_not_null CHECK (currency_code IS NOT NULL) NOT VALID;

ALTER TABLE orders
    VALIDATE CONSTRAINT chk_orders_currency_code_not_null;

ALTER TABLE orders
    ALTER COLUMN currency_code SET NOT NULL;

ALTER TABLE orders
    DROP CONSTRAINT chk_orders_currency_code_not_null;

ALTER TABLE orders
    DROP COLUMN IF EXISTS legacy_currency;
