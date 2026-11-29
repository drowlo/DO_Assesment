DO $$
DECLARE
    rows_updated INTEGER;
BEGIN
    LOOP
        WITH batch AS (
            SELECT order_id
            FROM orders
            WHERE currency_code IS NULL
            LIMIT 1000
            FOR UPDATE SKIP LOCKED
        )
        UPDATE orders o
        SET currency_code = UPPER(TRIM(o.legacy_currency))
        FROM batch b
        WHERE o.order_id = b.order_id;

        GET DIAGNOSTICS rows_updated = ROW_COUNT;
        EXIT WHEN rows_updated = 0;
        PERFORM pg_sleep(0.1);
    END LOOP;
END $$;
