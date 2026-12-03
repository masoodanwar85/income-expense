# Ledger — project brief
Standards snapshot: 2026-12-04. Status: Accepted scope; implementation authorized in chat.

Build a simple responsive income/expense tracker in the existing ColdFusion FW/1 installation. Each admin-created user can log in and manage only their own records.

## First version
- Super Admin-created accounts only; public registration is removed. Login, POST logout, session rotation, CSRF validation, password hashing and throttled login attempts. Exactly one Super Admin: peter.tanswell@cleverminds.com.au. Only this role may list accounts or create ordinary users.
- Required account fields: display name (1–60), valid email (maximum 254), password (12–128). Email is unique, case insensitive.
- Required transaction fields: type (income/expense), date (ISO calendar date), description (1–120), category (allowlist), amount (positive, maximum 999999999.99, at most two decimals). Optional notes (maximum 1000).
- Per-user dashboard, transaction search/type/month filters, edit/delete, monthly reports and CSV export.
- Income excludes GST. Round 10% GST per income transaction to cents. Expense GST credits are excluded. Profit = income excluding GST minus expenses; receipts = income + GST.
- No shared accounts or admin access to other users’ financial records. Currency-neutral amounts (no currency conversion or assumed country).
- Profile page: name/email/role display and current/new/confirm password fields. Password changes require the current password, validate length/confirmation, replace the salted hash, rotate the current session, and invalidate other sessions via auth_version.
- MySQL persistence through the ColdFusion datasource `basDSN`, using `bas_users` and `bas_transactions`. Parameterized SQL, integer cents, unique email index and transactional ownership checks. File storage functionality has been removed. The legacy file is preserved pending a migration decision.
- No HR, inventory, purchasing, banking integrations, password-reset email, custom categories, multi-currency, or statutory filing.

## Acceptance
Two accounts cannot view or mutate each other's records. Invalid money/dates and missing CSRF are rejected. A 1000 income produces 100 GST and 1100 receipts. Empty accounts have useful empty states. Forms and tables work on mobile and desktop. Data survives application restart.

## Follow-up decisions
Currency and GST-inclusive entry may be changed later; current UI explicitly labels amounts as excluding GST. Hosting must use HTTPS; cookie secure flag follows the request scheme for local HTTP development.

## Changes
- 2026-12-04: User requested switching all persistence to the configured basDSN after creating the schema. No fallback file reads or writes remain. Sessions reset at cutover so authentication uses the database.

- 2026-12-04: Replaced registration with Super Admin account management, applied migration 002 to basDSN, and added Profile/password changes. Peter’s designated email did not exist, so it was provisioned with a generated initial password. Existing ordinary users/transactions are preserved.
