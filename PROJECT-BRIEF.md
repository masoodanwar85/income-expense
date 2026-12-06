# Ledger — project brief
Standards snapshot: 2026-12-04. Status: Accepted scope; implementation authorized in chat.

Build a simple responsive income/expense tracker in the existing ColdFusion FW/1 installation. Each admin-created user can log in and manage only their own records.

## First version
- Super Admin-created accounts only; public registration is removed. Login, POST logout, session rotation, CSRF validation, password hashing and throttled login attempts. Exactly one Super Admin: peter.tanswell@cleverminds.com.au. Only this role may list accounts or create ordinary users.
- Required account fields: display name (1–60), valid email (maximum 254), password (12–128). Email is unique, case insensitive.
- Required transaction fields: type (income/expense), date (ISO calendar date), description (1–120), category (required, selected from the shared list), amount (positive, maximum 999999999.99, at most two decimals). Optional notes (maximum 1000).
- Shared categories managed only by the Super Admin: required name (1–40 characters), case-insensitive global uniqueness, transaction usage counts across all users, rename updates all linked history, used categories cannot be deleted. Ordinary users only select categories when recording transactions.
- Per-user dashboard, transaction search/type/month/review filters and edit/delete. Dashboard and Reports support monthly, quarterly and Australian financial-year date ranges, historical periods, matching detail exports and an accountant summary CSV.
- All amount fields remain GST-exclusive. Income GST is 10%, rounded to cents per entry. Expenses capture explicit GST paid (including confirmed zero) and a 0–100% claimable portion (defaults 0). Store exact basis points and rounded credit cents. Net business amount = income excluding GST minus expenses excluding GST. Net GST = collected minus entered claimable credits. Legacy/missing expense GST remains unreviewed and reports are marked provisional until reviewed. No automated eligibility determination.
- No shared accounts or admin access to other users’ financial records. Currency-neutral amounts (no currency conversion or assumed country).
- Profile page: name/email/role display and current/new/confirm password fields. Password changes require the current password, validate length/confirmation, replace the salted hash, rotate the current session, and invalidate other sessions via auth_version.
- MySQL persistence through the ColdFusion datasource `basDSN`, using `bas_users`, `bas_categories` and `bas_transactions`. Parameterized SQL, integer cents, unique email index and transactional ownership checks. File storage functionality has been removed. The legacy file is preserved pending a migration decision.
- No HR, payroll tax engine, inventory, purchasing, banking integrations, password-reset email, multi-currency, or statutory filing.
- Personal workspace preferences: visible Gig/Primary/Super modules and enabled default landing, per user. Hiding preserves data and does not change authorization.
- Primary income: private payslip CRUD, employer/pay date, optional paired period dates, gross/tax/deductions/employer-super/notes, net=gross-tax-deductions, period totals and CSV. Manual figures only, separate from BAS.
- Superannuation: Super Admin fund directory CRUD (name and optional address/contact fields); private user fund accounts, reported balance snapshots and typed movements with optional shared category ID. Owner/account composite foreign keys. Monthly/quarter/FY movement filters/CSV. Latest reported balance includes movements through its date; strictly later movements adjust a labelled tracked estimate. No automatic payroll posting, tax or investment forecasting.

## Acceptance
Two accounts cannot view or mutate each other's records. Invalid money/dates and missing CSRF are rejected. A 1000 income produces 100 GST and 1100 receipts. Empty accounts have useful empty states. Forms and tables work on mobile and desktop. Data survives application restart.

## Follow-up decisions
Currency and GST-inclusive entry may be changed later; current UI explicitly labels amounts as excluding GST. Hosting must use HTTPS; cookie secure flag follows the request scheme for local HTTP development.

## Changes
- 2026-12-04: User requested switching all persistence to the configured basDSN after creating the schema. No fallback file reads or writes remain. Sessions reset at cutover so authentication uses the database.

- 2026-12-04: Replaced registration with Super Admin account management, applied migration 002 to basDSN, and added Profile/password changes. Peter’s designated email did not exist, so it was provisioned with a generated initial password. Existing ordinary users/transactions are preserved.

- 2026-12-05: Added Categories CRUD with owner-scoped storage, default/legacy-label migration and composite foreign-key integrity. All existing financial records preserved.

- 2026-12-05: User restricted Categories CRUD to Super Admin and made the list shared for all users. Migration 004 merges duplicate category names, preserves all transactions, and retains the original category table as bas_categories_legacy_004. No new per-user defaults are seeded.

- 2026-12-05: Implemented BAS reporting phase. Australian FY runs July–June with Q1 Jul–Sep, Q2 Oct–Dec, Q3 Jan–Mar and Q4 Apr–Jun. Default stays current month, with current-quarter shortcut and historical selection. Range membership uses recorded transaction dates (payment dates required if accounting on cash basis). Accrual/invoice timing remains unresolved and is not inferred. Migration 005 preserves old data and flags legacy expenses for review. Payroll, workspace customization and superannuation remain deferred.

- 2026-12-06: Transactions now store required category_id referencing bas_categories.id. Migration 006 verified all existing name-to-ID mappings and preserved row count, amount/GST totals and transaction timestamps before dropping the redundant category name column. Forms submit IDs; displays, search, reports and exports join current category names. Category renames never rewrite transaction rows. Super Admin-only category management and used-category deletion protection remain enforced.

- 2026-12-06: User authorized all remaining client modules. Added Primary Income, Superannuation and Workspace preferences, with migrations 007–009 applied. Default decisions: manual payslip amounts, admin-managed shared fund directory, private accounts/balances/movements, and snapshot estimates only from later dated movements. Fresh users see all three modules with Gig as default. Existing BAS records/calculations preserved. Employer super on payslips does not auto-post to super movements.
