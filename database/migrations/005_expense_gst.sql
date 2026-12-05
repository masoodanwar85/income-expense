-- Preserve all legacy expenses as GST unreviewed rather than infer GST.
ALTER TABLE bas_transactions
    ADD COLUMN claimable_gst_cents BIGINT UNSIGNED NOT NULL DEFAULT 0,
    ADD COLUMN gst_claimable_bps INT UNSIGNED NOT NULL DEFAULT 0,
    ADD COLUMN gst_reviewed TINYINT(1) NOT NULL DEFAULT 0;
UPDATE bas_transactions SET gst_reviewed=1 WHERE transaction_type='income';
