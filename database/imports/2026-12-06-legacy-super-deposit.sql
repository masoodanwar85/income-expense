-- Run AFTER legacy-super-funds.sql. Select the correct contribution type BEFORE running.
-- Old "deposit" does not identify employer/personal/rollover. NULL deliberately prevents import.
-- Allowed choices for this deposit: 'employer_contribution', 'personal_contribution', 'rollover_in'.
SET @legacy_deposit_type = NULL;
START TRANSACTION;

INSERT INTO bas_categories (id,name) SELECT 'bf3fcba0-bb8c-5548-9768-b57917f1259a','deposit' WHERE NOT EXISTS (SELECT 1 FROM bas_categories WHERE name='deposit');

INSERT INTO `bas_super_movements` (`id`, `user_id`, `account_id`, `entry_date`, `movement_type`, `description`, `amount_cents`, `category_id`, `notes`, `created_at`, `updated_at`)
VALUES ('864a2838-1225-5f8a-9f7f-c3e19f56a3a7', '6A9F6561-BDD0-011B-E57A13CDBB3F28CB', 'e3c4b6e5-523c-5178-a565-516a2bdef588', '2026-12-02', @legacy_deposit_type, 'super deposit', 84044, (SELECT id FROM bas_categories WHERE name='deposit'), 'fortnightly deposit', '2026-12-06', '2026-12-06');

COMMIT;
