-- Converted from supplied legacy export, 2026-12-06.
-- Run against the latest schema in the database selected by basDSN.
-- This is a one-time import: existing transaction IDs cause an error; no rows are overwritten.
-- Use a SQL client that STOPS on the first error. On any error, run ROLLBACK, not COMMIT.
-- Existing user 6A9F6561-BDD0-011B-E57A13CDBB3F28CB must exist. No user/credentials are created.
SET NAMES utf8mb4;
START TRANSACTION;

INSERT INTO bas_categories (id,name,created_at,updated_at)
SELECT 'c46024f2-f08a-11f1-a348-022bd4a4b9b4', 'Fuel', '2026-12-05 14:03:41', '2026-12-06 21:49:45'
WHERE NOT EXISTS (SELECT 1 FROM bas_categories WHERE name='Fuel');

INSERT INTO bas_categories (id,name,created_at,updated_at)
SELECT 'c4602538-f08a-11f1-a348-022bd4a4b9b4', 'Phone', '2026-12-05 14:03:41', '2026-12-06 21:50:08'
WHERE NOT EXISTS (SELECT 1 FROM bas_categories WHERE name='Phone');

INSERT INTO bas_categories (id,name,created_at,updated_at)
SELECT 'c4602556-f08a-11f1-a348-022bd4a4b9b4', 'Internet', '2026-12-05 14:03:41', '2026-12-06 21:50:19'
WHERE NOT EXISTS (SELECT 1 FROM bas_categories WHERE name='Internet');

INSERT INTO bas_categories (id,name,created_at,updated_at)
SELECT 'c460256a-f08a-11f1-a348-022bd4a4b9b4', 'Insurance', '2026-12-05 14:03:41', '2026-12-06 21:50:28'
WHERE NOT EXISTS (SELECT 1 FROM bas_categories WHERE name='Insurance');

INSERT INTO bas_categories (id,name,created_at,updated_at)
SELECT 'c460257e-f08a-11f1-a348-022bd4a4b9b4', 'Tolls', '2026-12-05 14:03:41', '2026-12-06 21:50:39'
WHERE NOT EXISTS (SELECT 1 FROM bas_categories WHERE name='Tolls');

INSERT INTO bas_categories (id,name,created_at,updated_at)
SELECT 'c4602592-f08a-11f1-a348-022bd4a4b9b4', 'Uber Service Fee', '2026-12-05 14:03:41', '2026-12-06 21:51:30'
WHERE NOT EXISTS (SELECT 1 FROM bas_categories WHERE name='Uber Service Fee');

INSERT INTO bas_categories (id,name,created_at,updated_at)
SELECT 'c46025a6-f08a-11f1-a348-022bd4a4b9b4', 'Uber Other Charges', '2026-12-05 14:03:41', '2026-12-06 21:51:28'
WHERE NOT EXISTS (SELECT 1 FROM bas_categories WHERE name='Uber Other Charges');

INSERT INTO bas_categories (id,name,created_at,updated_at)
SELECT 'c46025ba-f08a-11f1-a348-022bd4a4b9b4', '3rd Party Charges', '2026-12-05 14:03:41', '2026-12-06 21:51:58'
WHERE NOT EXISTS (SELECT 1 FROM bas_categories WHERE name='3rd Party Charges');

INSERT INTO bas_categories (id,name,created_at,updated_at)
SELECT 'c46025ce-f08a-11f1-a348-022bd4a4b9b4', 'Ref Books', '2026-12-05 14:03:41', '2026-12-06 21:52:07'
WHERE NOT EXISTS (SELECT 1 FROM bas_categories WHERE name='Ref Books');

INSERT INTO bas_categories (id,name,created_at,updated_at)
SELECT 'c46025e2-f08a-11f1-a348-022bd4a4b9b4', 'Freelancer Software Development', '2026-12-05 14:03:41', '2026-12-06 21:52:16'
WHERE NOT EXISTS (SELECT 1 FROM bas_categories WHERE name='Freelancer Software Development');

INSERT INTO bas_categories (id,name,created_at,updated_at)
SELECT '8f30de02-d04d-5ec2-9108-2d7fec3b8968', 'Transport', '2026-12-06 00:00:00', '2026-12-06 00:00:00'
WHERE NOT EXISTS (SELECT 1 FROM bas_categories WHERE name='Transport');

INSERT INTO bas_categories (id,name,created_at,updated_at)
SELECT '4cdeb123-c064-5484-84a8-b1ec214e11f1', 'Other', '2026-12-06 00:00:00', '2026-12-06 00:00:00'
WHERE NOT EXISTS (SELECT 1 FROM bas_categories WHERE name='Other');

INSERT INTO bas_categories (id,name,created_at,updated_at)
SELECT '6ead9b7f-eeb5-5510-9b5a-ddf38be5b82f', 'Utilities', '2026-12-06 00:00:00', '2026-12-06 00:00:00'
WHERE NOT EXISTS (SELECT 1 FROM bas_categories WHERE name='Utilities');

-- Preserve original labels (including Other/Utilities); descriptions are not used to recategorize.
-- Income GST is preserved and reviewed; legacy expense GST remains unreviewed, with no credit inferred.

INSERT INTO `bas_transactions` (`id`, `user_id`, `transaction_type`, `transaction_date`, `description`, `category_id`, `amount_cents`, `gst_cents`, `claimable_gst_cents`, `gst_claimable_bps`, `gst_reviewed`, `notes`, `created_at`, `updated_at`)
VALUES ('6F4129A5-0777-82D9-4414ED1C0EEC789F', '6A9F6561-BDD0-011B-E57A13CDBB3F28CB', 'income', '2026-07-31', 'Uber Rider Fares', '', 422900, 42290, 0, 0, 1, 'Rider fares', '2026-12-04 10:52:57', '2026-12-04 10:52:57');

INSERT INTO `bas_transactions` (`id`, `user_id`, `transaction_type`, `transaction_date`, `description`, `category_id`, `amount_cents`, `gst_cents`, `claimable_gst_cents`, `gst_claimable_bps`, `gst_reviewed`, `notes`, `created_at`, `updated_at`)
VALUES ('6F6626EC-91DF-B2BE-6D6F8A2B52A725C4', '6A9F6561-BDD0-011B-E57A13CDBB3F28CB', 'income', '2026-08-31', 'Uber Rider Fares', '', 487200, 48720, 0, 0, 1, 'Uber rider fares', '2026-12-04 10:56:59', '2026-12-04 10:57:59');

INSERT INTO `bas_transactions` (`id`, `user_id`, `transaction_type`, `transaction_date`, `description`, `category_id`, `amount_cents`, `gst_cents`, `claimable_gst_cents`, `gst_claimable_bps`, `gst_reviewed`, `notes`, `created_at`, `updated_at`)
VALUES ('6F8E90BF-B4FB-9CED-BA751D233C2C475E', '6A9F6561-BDD0-011B-E57A13CDBB3F28CB', 'expense', '2026-07-04', 'Fuel', '', 9300, 0, 0, 0, 0, 'Fuel for car', '2026-12-04 11:01:24', '2026-12-04 11:01:24');

INSERT INTO `bas_transactions` (`id`, `user_id`, `transaction_type`, `transaction_date`, `description`, `category_id`, `amount_cents`, `gst_cents`, `claimable_gst_cents`, `gst_claimable_bps`, `gst_reviewed`, `notes`, `created_at`, `updated_at`)
VALUES ('6F98A138-F5D8-A46F-BBC9817EEC4F127A', '6A9F6561-BDD0-011B-E57A13CDBB3F28CB', 'expense', '2026-07-08', 'Fuel', '', 9700, 0, 0, 0, 0, 'Fuel for vehicle', '2026-12-04 11:02:30', '2026-12-04 11:02:30');

INSERT INTO `bas_transactions` (`id`, `user_id`, `transaction_type`, `transaction_date`, `description`, `category_id`, `amount_cents`, `gst_cents`, `claimable_gst_cents`, `gst_claimable_bps`, `gst_reviewed`, `notes`, `created_at`, `updated_at`)
VALUES ('6FBBD15F-EEC5-06FE-676B27894EC2D150', '6A9F6561-BDD0-011B-E57A13CDBB3F28CB', 'expense', '2026-07-09', 'Insurance', '', 24000, 0, 0, 0, 0, 'Insurance', '2026-12-04 11:06:21', '2026-12-04 11:06:21');

INSERT INTO `bas_transactions` (`id`, `user_id`, `transaction_type`, `transaction_date`, `description`, `category_id`, `amount_cents`, `gst_cents`, `claimable_gst_cents`, `gst_claimable_bps`, `gst_reviewed`, `notes`, `created_at`, `updated_at`)
VALUES ('6FCDE70E-C501-776F-77FFBEDACB76D27C', '6A9F6561-BDD0-011B-E57A13CDBB3F28CB', 'expense', '2026-07-12', 'Fuel', '', 9700, 0, 0, 0, 0, 'Fuel', '2026-12-04 11:08:19', '2026-12-04 11:08:19');

INSERT INTO `bas_transactions` (`id`, `user_id`, `transaction_type`, `transaction_date`, `description`, `category_id`, `amount_cents`, `gst_cents`, `claimable_gst_cents`, `gst_claimable_bps`, `gst_reviewed`, `notes`, `created_at`, `updated_at`)
VALUES ('6FD766D0-AC8D-2349-FBDBABF823CC0432', '6A9F6561-BDD0-011B-E57A13CDBB3F28CB', 'expense', '2026-07-15', 'Internet', '', 11400, 0, 0, 0, 0, 'Internet', '2026-12-04 11:09:21', '2026-12-04 11:09:21');

INSERT INTO `bas_transactions` (`id`, `user_id`, `transaction_type`, `transaction_date`, `description`, `category_id`, `amount_cents`, `gst_cents`, `claimable_gst_cents`, `gst_claimable_bps`, `gst_reviewed`, `notes`, `created_at`, `updated_at`)
VALUES ('704A52C3-E530-501D-2F0A95F14C2BA0FE', '6A9F6561-BDD0-011B-E57A13CDBB3F28CB', 'expense', '2026-07-15', 'Internet', '', 8300, 0, 0, 0, 0, 'Internet', '2026-12-04 11:21:55', '2026-12-04 11:21:55');

INSERT INTO `bas_transactions` (`id`, `user_id`, `transaction_type`, `transaction_date`, `description`, `category_id`, `amount_cents`, `gst_cents`, `claimable_gst_cents`, `gst_claimable_bps`, `gst_reviewed`, `notes`, `created_at`, `updated_at`)
VALUES ('7057D7D9-CD41-5F5D-5F22AAC6754EDDA0', '6A9F6561-BDD0-011B-E57A13CDBB3F28CB', 'expense', '2026-07-16', 'Freelancer - software development', '', 100000, 0, 0, 0, 0, 'Freelancer - software development', '2026-12-04 11:23:23', '2026-12-04 11:23:23');

INSERT INTO `bas_transactions` (`id`, `user_id`, `transaction_type`, `transaction_date`, `description`, `category_id`, `amount_cents`, `gst_cents`, `claimable_gst_cents`, `gst_claimable_bps`, `gst_reviewed`, `notes`, `created_at`, `updated_at`)
VALUES ('705F6E1D-0E3F-A4A3-DE8CD3A53AD9538F', '6A9F6561-BDD0-011B-E57A13CDBB3F28CB', 'expense', '2026-07-18', 'Fuel', '', 11600, 0, 0, 0, 0, 'Fuel', '2026-12-04 11:24:13', '2026-12-04 11:24:13');

INSERT INTO `bas_transactions` (`id`, `user_id`, `transaction_type`, `transaction_date`, `description`, `category_id`, `amount_cents`, `gst_cents`, `claimable_gst_cents`, `gst_claimable_bps`, `gst_reviewed`, `notes`, `created_at`, `updated_at`)
VALUES ('70720056-C162-3423-E7C6FAC0CDB1DF81', '6A9F6561-BDD0-011B-E57A13CDBB3F28CB', 'expense', '2026-07-18', 'Software license fee', '', 3200, 0, 0, 0, 0, 'software licensing fee', '2026-12-04 11:26:15', '2026-12-04 11:26:15');

INSERT INTO `bas_transactions` (`id`, `user_id`, `transaction_type`, `transaction_date`, `description`, `category_id`, `amount_cents`, `gst_cents`, `claimable_gst_cents`, `gst_claimable_bps`, `gst_reviewed`, `notes`, `created_at`, `updated_at`)
VALUES ('707A3B81-F158-C5E0-F321614376BD38F3', '6A9F6561-BDD0-011B-E57A13CDBB3F28CB', 'expense', '2026-07-21', 'Fuel', '', 10600, 0, 0, 0, 0, 'Fuel', '2026-12-04 11:27:09', '2026-12-04 11:27:09');

INSERT INTO `bas_transactions` (`id`, `user_id`, `transaction_type`, `transaction_date`, `description`, `category_id`, `amount_cents`, `gst_cents`, `claimable_gst_cents`, `gst_claimable_bps`, `gst_reviewed`, `notes`, `created_at`, `updated_at`)
VALUES ('D91D15AB-AB1D-B322-4714680338677149', '6A9F6561-BDD0-011B-E57A13CDBB3F28CB', 'expense', '2026-07-25', 'Fuel', '', 5000, 0, 0, 0, 0, 'Fuel', '2026-12-06 12:12:59', '2026-12-06 12:12:59');

INSERT INTO `bas_transactions` (`id`, `user_id`, `transaction_type`, `transaction_date`, `description`, `category_id`, `amount_cents`, `gst_cents`, `claimable_gst_cents`, `gst_claimable_bps`, `gst_reviewed`, `notes`, `created_at`, `updated_at`)
VALUES ('D92BF4A4-0DEB-6EB7-1BF4020EA2C10879', '6A9F6561-BDD0-011B-E57A13CDBB3F28CB', 'expense', '2026-07-26', 'Phone', '', 33000, 0, 0, 0, 0, 'Phone', '2026-12-06 12:14:36', '2026-12-06 12:14:36');

INSERT INTO `bas_transactions` (`id`, `user_id`, `transaction_type`, `transaction_date`, `description`, `category_id`, `amount_cents`, `gst_cents`, `claimable_gst_cents`, `gst_claimable_bps`, `gst_reviewed`, `notes`, `created_at`, `updated_at`)
VALUES ('D9327A93-C367-0F6A-ADF06FD8372FBEEA', '6A9F6561-BDD0-011B-E57A13CDBB3F28CB', 'expense', '2026-07-27', 'Fuel', '', 5000, 0, 0, 0, 0, 'Fuel', '2026-12-06 12:15:19', '2026-12-06 12:15:19');

INSERT INTO `bas_transactions` (`id`, `user_id`, `transaction_type`, `transaction_date`, `description`, `category_id`, `amount_cents`, `gst_cents`, `claimable_gst_cents`, `gst_claimable_bps`, `gst_reviewed`, `notes`, `created_at`, `updated_at`)
VALUES ('D93C6637-CE20-CBD4-CF683CE51382F0E9', '6A9F6561-BDD0-011B-E57A13CDBB3F28CB', 'expense', '2026-07-28', 'Freelancer - software development', '', 120000, 0, 0, 0, 0, 'Freelancer - software development', '2026-12-06 12:16:24', '2026-12-06 12:16:24');

INSERT INTO `bas_transactions` (`id`, `user_id`, `transaction_type`, `transaction_date`, `description`, `category_id`, `amount_cents`, `gst_cents`, `claimable_gst_cents`, `gst_claimable_bps`, `gst_reviewed`, `notes`, `created_at`, `updated_at`)
VALUES ('D9439B1D-AB2F-2F4E-59FAF05B23DD1BF1', '6A9F6561-BDD0-011B-E57A13CDBB3F28CB', 'expense', '2026-07-30', 'Fuel', '', 10400, 0, 0, 0, 0, 'Fuel', '2026-12-06 12:17:11', '2026-12-06 12:17:11');

INSERT INTO `bas_transactions` (`id`, `user_id`, `transaction_type`, `transaction_date`, `description`, `category_id`, `amount_cents`, `gst_cents`, `claimable_gst_cents`, `gst_claimable_bps`, `gst_reviewed`, `notes`, `created_at`, `updated_at`)
VALUES ('D94A7A31-BA73-233F-20FA97FEC6B7F579', '6A9F6561-BDD0-011B-E57A13CDBB3F28CB', 'expense', '2026-07-30', 'Fuel', '', 13000, 0, 0, 0, 0, 'Fuel', '2026-12-06 12:17:56', '2026-12-06 12:17:56');

INSERT INTO `bas_transactions` (`id`, `user_id`, `transaction_type`, `transaction_date`, `description`, `category_id`, `amount_cents`, `gst_cents`, `claimable_gst_cents`, `gst_claimable_bps`, `gst_reviewed`, `notes`, `created_at`, `updated_at`)
VALUES ('D950A670-F4E8-7F51-D9A87F1F652BBD58', '6A9F6561-BDD0-011B-E57A13CDBB3F28CB', 'expense', '2026-07-31', 'Tolls', '', 20000, 0, 0, 0, 0, 'Tolls', '2026-12-06 12:18:37', '2026-12-06 12:18:37');

COMMIT;
