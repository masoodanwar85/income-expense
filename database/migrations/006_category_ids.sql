-- Apply after 005. Backfill and verify before removing the old name column.
ALTER TABLE bas_transactions
    ADD COLUMN category_id VARCHAR(36) CHARACTER SET ascii COLLATE ascii_bin NULL;
UPDATE bas_transactions t JOIN bas_categories c ON c.name=t.category
    SET t.category_id=c.id,t.updated_at=t.updated_at;

-- Required preflight: this query MUST return zero before the final ALTER.
SELECT COUNT(*) AS unmapped FROM bas_transactions WHERE category_id IS NULL;

-- FINALIZE
ALTER TABLE bas_transactions
    MODIFY category_id VARCHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
    DROP FOREIGN KEY fk_bas_transactions_category,
    DROP INDEX ix_bas_transactions_category,
    DROP INDEX ix_bas_transactions_user_category,
    ADD KEY ix_bas_transactions_category_id (category_id),
    ADD KEY ix_bas_transactions_user_category_id (user_id,category_id),
    ADD CONSTRAINT fk_bas_transactions_category_id FOREIGN KEY (category_id)
        REFERENCES bas_categories(id) ON UPDATE RESTRICT ON DELETE RESTRICT,
    DROP COLUMN category;
