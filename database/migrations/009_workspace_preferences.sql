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
