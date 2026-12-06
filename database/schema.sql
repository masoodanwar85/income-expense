-- Ledger schema for MySQL 5.7+ / MySQL 8.x (InnoDB).
-- Run in the existing database selected by the ColdFusion datasource basDSN.
-- This script creates tables only; it does not create/drop a database or migrate data.
-- All monetary values are integer cents. Income amounts EXCLUDE GST.

SET NAMES utf8mb4;

CREATE TABLE IF NOT EXISTS bas_users (
    id VARCHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
    display_name VARCHAR(60) NOT NULL,
    email VARCHAR(254) NOT NULL,
    password_hash VARCHAR(128) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
    password_salt VARCHAR(128) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
    password_algorithm VARCHAR(40) CHARACTER SET ascii COLLATE ascii_bin
        NOT NULL DEFAULT 'PBKDF2WithHmacSHA256',
    password_iterations INT UNSIGNED NOT NULL DEFAULT 600000,
    role ENUM('user', 'super_admin') NOT NULL DEFAULT 'user',
    auth_version INT UNSIGNED NOT NULL DEFAULT 1,
    super_admin_slot TINYINT GENERATED ALWAYS AS
        (CASE WHEN role = 'super_admin' THEN 1 ELSE NULL END) STORED,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uq_bas_users_email (email),
    UNIQUE KEY uq_bas_users_single_super_admin (super_admin_slot)
) ENGINE=InnoDB DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS bas_categories (
    id VARCHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
    name VARCHAR(40) NOT NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uq_bas_categories_name (name)
) ENGINE=InnoDB DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS bas_transactions (
    id VARCHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
    user_id VARCHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
    transaction_type ENUM('income', 'expense') NOT NULL,
    transaction_date DATE NOT NULL,
    description VARCHAR(120) NOT NULL,
    category_id VARCHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
    amount_cents BIGINT UNSIGNED NOT NULL,
    gst_cents BIGINT UNSIGNED NOT NULL DEFAULT 0,
    claimable_gst_cents BIGINT UNSIGNED NOT NULL DEFAULT 0,
    gst_claimable_bps INT UNSIGNED NOT NULL DEFAULT 0,
    gst_reviewed TINYINT(1) NOT NULL DEFAULT 0,
    notes VARCHAR(1000) NOT NULL DEFAULT '',
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    KEY ix_bas_transactions_category_id (category_id),
    KEY ix_bas_transactions_user_category_id (user_id,category_id),
    KEY ix_bas_transactions_user_date (user_id, transaction_date, id),
    KEY ix_bas_transactions_user_type_date (user_id, transaction_type, transaction_date),
    CONSTRAINT fk_bas_transactions_user
        FOREIGN KEY (user_id) REFERENCES bas_users (id)
        ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_bas_transactions_category_id FOREIGN KEY (category_id)
        REFERENCES bas_categories(id)
        ON UPDATE RESTRICT ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

-- Application validation remains required:
-- amount_cents: 1 through 99999999999 (0.01 through 999,999,999.99).
-- Income GST: FLOOR((amount_cents + 5) / 10). Expense GST is explicitly entered.
-- Claimable expense GST: FLOOR((gst_cents * gst_claimable_bps + 5000) / 10000).
-- gst_claimable_bps is 0 through 10000. Unreviewed legacy expense GST is never inferred.
-- Categories are shared. Only the Super Admin manages the list.
-- Names are unique globally. Labels are joined by stable IDs, and used categories cannot be deleted.
-- Normalize email addresses to lowercase and trim whitespace before saving.
-- Every transaction SELECT/UPDATE/DELETE must include the authenticated user_id.
-- The foreign key enforces ownership references, not per-user access control.
-- Example: income 1000.05 => amount_cents 100005, gst_cents 10001.

-- Personal workspace modules (migrations 007–009).
CREATE TABLE IF NOT EXISTS bas_primary_income (
 id VARCHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
 user_id VARCHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
 employer VARCHAR(120) NOT NULL,
 pay_date DATE NOT NULL,
 period_start DATE NULL,
 period_end DATE NULL,
 gross_cents BIGINT NOT NULL,
 tax_cents BIGINT NOT NULL DEFAULT 0,
 deductions_cents BIGINT NOT NULL DEFAULT 0,
 employer_super_cents BIGINT NOT NULL DEFAULT 0,
 notes VARCHAR(1000) NOT NULL DEFAULT '',
 created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
 updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
 PRIMARY KEY(id),
 KEY ix_bas_primary_owner_date(user_id,pay_date),
 CONSTRAINT fk_bas_primary_owner FOREIGN KEY(user_id) REFERENCES bas_users(id) ON DELETE CASCADE,
 CONSTRAINT ck_bas_primary_money CHECK(gross_cents>0 AND tax_cents>=0 AND deductions_cents>=0 AND employer_super_cents>=0 AND gross_cents>=tax_cents+deductions_cents),
 CONSTRAINT ck_bas_primary_period CHECK((period_start IS NULL AND period_end IS NULL) OR (period_start IS NOT NULL AND period_end IS NOT NULL AND period_start<=period_end))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS bas_super_funds (
 id VARCHAR(36) CHARACTER SET ascii COLLATE ascii_bin PRIMARY KEY,
 created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
 name VARCHAR(120) NOT NULL,address1 VARCHAR(120) NOT NULL DEFAULT '',address2 VARCHAR(120) NOT NULL DEFAULT '',
 suburb VARCHAR(80) NOT NULL DEFAULT '',state VARCHAR(80) NOT NULL DEFAULT '',postcode VARCHAR(20) NOT NULL DEFAULT '',
 contact_person VARCHAR(120) NOT NULL DEFAULT '',contact_email VARCHAR(254) NOT NULL DEFAULT '',contact_phone VARCHAR(40) NOT NULL DEFAULT ''
) ENGINE=InnoDB DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS bas_super_accounts (
 id VARCHAR(36) CHARACTER SET ascii COLLATE ascii_bin PRIMARY KEY,
 created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
 user_id VARCHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
 fund_id VARCHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,label VARCHAR(80) NOT NULL,notes VARCHAR(1000) NOT NULL DEFAULT '',
 UNIQUE KEY ux_super_account_owner(user_id,id),
 CONSTRAINT fk_super_account_user FOREIGN KEY(user_id) REFERENCES bas_users(id) ON DELETE RESTRICT,
 CONSTRAINT fk_super_account_fund FOREIGN KEY(fund_id) REFERENCES bas_super_funds(id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS bas_super_snapshots (
 id VARCHAR(36) CHARACTER SET ascii COLLATE ascii_bin PRIMARY KEY,
 created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
 user_id VARCHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,account_id VARCHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
 entry_date DATE NOT NULL,amount_cents BIGINT NOT NULL,notes VARCHAR(1000) NOT NULL DEFAULT '',
 UNIQUE KEY ux_super_snapshot_date(account_id,entry_date),
 CONSTRAINT fk_super_snapshot_owner FOREIGN KEY(user_id,account_id) REFERENCES bas_super_accounts(user_id,id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE TABLE IF NOT EXISTS bas_super_movements (
 id VARCHAR(36) CHARACTER SET ascii COLLATE ascii_bin PRIMARY KEY,
 created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
 user_id VARCHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,account_id VARCHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
 entry_date DATE NOT NULL,movement_type VARCHAR(32) NOT NULL,description VARCHAR(120) NOT NULL,amount_cents BIGINT NOT NULL,
 category_id VARCHAR(36) CHARACTER SET ascii COLLATE ascii_bin NULL,notes VARCHAR(1000) NOT NULL DEFAULT '',
 KEY ix_super_movements_owner_date(user_id,entry_date),
 CONSTRAINT fk_super_movement_owner FOREIGN KEY(user_id,account_id) REFERENCES bas_super_accounts(user_id,id) ON DELETE RESTRICT,
 CONSTRAINT fk_super_movement_category FOREIGN KEY(category_id) REFERENCES bas_categories(id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS bas_workspace_preferences (
    user_id VARCHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
    gig_enabled TINYINT(1) NOT NULL DEFAULT 1,
    primary_enabled TINYINT(1) NOT NULL DEFAULT 1,
    super_enabled TINYINT(1) NOT NULL DEFAULT 1,
    default_module ENUM('gig','primary','super') NOT NULL DEFAULT 'gig',
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY(user_id),
    CONSTRAINT fk_bas_workspace_user FOREIGN KEY(user_id) REFERENCES bas_users(id) ON DELETE CASCADE ON UPDATE RESTRICT
) ENGINE=InnoDB DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
