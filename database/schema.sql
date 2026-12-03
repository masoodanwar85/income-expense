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

CREATE TABLE IF NOT EXISTS bas_transactions (
    id VARCHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
    user_id VARCHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
    transaction_type ENUM('income', 'expense') NOT NULL,
    transaction_date DATE NOT NULL,
    description VARCHAR(120) NOT NULL,
    category VARCHAR(40) NOT NULL,
    amount_cents BIGINT UNSIGNED NOT NULL,
    gst_cents BIGINT UNSIGNED NOT NULL DEFAULT 0,
    notes VARCHAR(1000) NOT NULL DEFAULT '',
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    KEY ix_bas_transactions_user_date (user_id, transaction_date, id),
    KEY ix_bas_transactions_user_type_date (user_id, transaction_type, transaction_date),
    CONSTRAINT fk_bas_transactions_user
        FOREIGN KEY (user_id) REFERENCES bas_users (id)
        ON DELETE RESTRICT ON UPDATE RESTRICT
) ENGINE=InnoDB DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

-- Application validation remains required:
-- amount_cents: 1 through 99999999999 (0.01 through 999,999,999.99).
-- income GST: FLOOR((amount_cents + 5) / 10); expense GST: 0.
-- Categories use the application's fixed allowlist; no custom category table is needed.
-- Normalize email addresses to lowercase and trim whitespace before saving.
-- Every transaction SELECT/UPDATE/DELETE must include the authenticated user_id.
-- The foreign key enforces ownership references, not per-user access control.
-- Example: income 1000.05 => amount_cents 100005, gst_cents 10001.
