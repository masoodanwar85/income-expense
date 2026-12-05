-- Apply once to basDSN. Existing transactions and users are preserved.
CREATE TABLE IF NOT EXISTS bas_categories (
    id VARCHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
    user_id VARCHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
    name VARCHAR(40) NOT NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (id),
    UNIQUE KEY uq_bas_categories_user_name (user_id,name),
    CONSTRAINT fk_bas_categories_user FOREIGN KEY (user_id) REFERENCES bas_users(id)
        ON DELETE CASCADE ON UPDATE RESTRICT
) ENGINE=InnoDB DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

INSERT INTO bas_categories (id,user_id,name)
SELECT UUID(),u.id,defaults.name FROM bas_users u
CROSS JOIN (
    SELECT 'Salary' AS name UNION ALL SELECT 'Freelance' UNION ALL SELECT 'Business'
    UNION ALL SELECT 'Investments' UNION ALL SELECT 'Food & dining' UNION ALL SELECT 'Transport'
    UNION ALL SELECT 'Shopping' UNION ALL SELECT 'Housing' UNION ALL SELECT 'Utilities'
    UNION ALL SELECT 'Health' UNION ALL SELECT 'Entertainment' UNION ALL SELECT 'Other'
) defaults
LEFT JOIN bas_categories c ON c.user_id=u.id AND c.name=defaults.name
WHERE c.id IS NULL;

-- Preserve any transaction labels that were created outside the original fixed list.
INSERT INTO bas_categories (id,user_id,name)
SELECT UUID(),used.user_id,used.category FROM
    (SELECT DISTINCT user_id,category FROM bas_transactions) used
LEFT JOIN bas_categories c ON c.user_id=used.user_id AND c.name=used.category
WHERE c.id IS NULL;

ALTER TABLE bas_transactions
    ADD KEY ix_bas_transactions_user_category (user_id,category),
    ADD CONSTRAINT fk_bas_transactions_category FOREIGN KEY (user_id,category)
        REFERENCES bas_categories(user_id,name)
        ON UPDATE CASCADE ON DELETE RESTRICT;
