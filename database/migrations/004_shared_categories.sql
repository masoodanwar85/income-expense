-- Apply once after 003. Preserve the original per-user categories as a backup table.
CREATE TABLE bas_categories_shared (
    id VARCHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
    name VARCHAR(40) NOT NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uq_bas_categories_name (name)
) ENGINE=InnoDB DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

INSERT INTO bas_categories_shared (id,name,created_at,updated_at)
SELECT MIN(id),name,MIN(created_at),MAX(updated_at) FROM bas_categories GROUP BY name;

ALTER TABLE bas_transactions DROP FOREIGN KEY fk_bas_transactions_category;
RENAME TABLE bas_categories TO bas_categories_legacy_004,
    bas_categories_shared TO bas_categories;
ALTER TABLE bas_transactions
    ADD KEY ix_bas_transactions_category (category),
    ADD CONSTRAINT fk_bas_transactions_category FOREIGN KEY (category)
        REFERENCES bas_categories(name) ON UPDATE CASCADE ON DELETE RESTRICT;
