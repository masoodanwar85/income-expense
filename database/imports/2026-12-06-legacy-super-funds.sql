-- Converted from supplied legacy export, 2026-12-06.
-- Run against the latest schema in the database selected by basDSN.
-- This is a one-time import: existing transaction IDs cause an error; no rows are overwritten.
-- Use a SQL client that STOPS on the first error. On any error, run ROLLBACK, not COMMIT.
-- Existing user 6A9F6561-BDD0-011B-E57A13CDBB3F28CB must exist. No user/credentials are created.
SET NAMES utf8mb4;
START TRANSACTION;

INSERT INTO `bas_super_funds` (`id`, `name`, `address1`, `address2`, `suburb`, `postcode`, `state`, `contact_person`, `contact_email`, `contact_phone`)
VALUES ('25b6a210-cc40-552f-881a-688daeea8082', 'IOOF', 'Level 1', '800 Bourke Street', 'Docklamds ', '3008', 'Victoria', '', '', '');

INSERT INTO `bas_super_funds` (`id`, `name`, `address1`, `address2`, `suburb`, `postcode`, `state`, `contact_person`, `contact_email`, `contact_phone`)
VALUES ('d8e1daca-3205-513c-a9e6-7db9ffece737', 'BT Panorama', 'GPO', 'Box 3917', 'Sydney', '2001', 'NSW', '', '', '');

INSERT INTO `bas_super_funds` (`id`, `name`, `address1`, `address2`, `suburb`, `postcode`, `state`, `contact_person`, `contact_email`, `contact_phone`)
VALUES ('767e9bad-368c-5c66-85e4-679fb262f4d1', 'UniSuper', 'Level 1', '385 Bourke Street', 'Melbourne', '3000', 'Victoria', '', '', '1800 331 685');

INSERT INTO `bas_super_accounts` (`id`, `user_id`, `fund_id`, `label`, `notes`)
VALUES ('e3c4b6e5-523c-5178-a565-516a2bdef588', '6A9F6561-BDD0-011B-E57A13CDBB3F28CB', '25b6a210-cc40-552f-881a-688daeea8082', 'IOOF', 'Imported legacy fund account (old sf_id=1). No opening balance supplied.');

COMMIT;
-- No snapshots imported: the source does not contain a balance.
