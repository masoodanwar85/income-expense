-- Apply once to the existing basDSN database. Existing users remain ordinary users.
ALTER TABLE bas_users
    ADD COLUMN role ENUM('user','super_admin') NOT NULL DEFAULT 'user',
    ADD COLUMN auth_version INT UNSIGNED NOT NULL DEFAULT 1,
    ADD COLUMN super_admin_slot TINYINT GENERATED ALWAYS AS
        (CASE WHEN role = 'super_admin' THEN 1 ELSE NULL END) STORED,
    ADD UNIQUE KEY uq_bas_users_single_super_admin (super_admin_slot);
-- The app provisions/promotes only the explicitly designated Super Admin account.
-- The unique generated column permits at most one Super Admin.
