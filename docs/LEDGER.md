# Ledger

Open http://localhost:8500/bas/ and sign in with an account created by the Super Admin. Public registration is disabled. Amounts are currency-neutral; use one consistent currency.

Income amounts exclude GST. Each income entry adds 10% GST, rounded half-up to the nearest cent. Net balance = income excluding GST − expenses. GST is not profit. Reports also show income receipts including GST. Expense GST and claimable credits are entered explicitly. Tax filing, bank reconciliation and automatic tax-eligibility decisions are outside scope.

## Database
The application requires ColdFusion 2025, the installed FW/1, and a configured MySQL datasource named `basDSN`. Create `bas_users`, `bas_categories` and `bas_transactions` with `database/schema.sql` before starting. Datasource credentials stay in ColdFusion Administrator; no credentials are embedded in application source.

Accounts, password hashes and all transaction operations use parameterized SQL. Amounts/GST use BIGINT integer cents. Email uniqueness is enforced by MySQL. Transaction updates/deletes check and lock the user-owned row in a database transaction. Each SELECT/UPDATE/DELETE of transaction records includes the authenticated user ID. There is no file-store fallback. Back up the MySQL database privately.

Passwords are individually salted PBKDF2-HMAC-SHA256 (600,000 iterations). Any legacy file is unused. The application does not read, write or initialize a file store. The storage directory continues to deny direct HTTP requests.

Use HTTPS for deployed instances. Session cookies are HttpOnly/SameSite=Lax, and Secure on HTTPS requests. Configure the web server to deny HTTP access to storage, tests, examples, framework, docs and model/controller source paths in production. Keep ColdFusion debugging disabled (the tracker also disables debug output for its requests). Old framework tests/examples remain untouched. There is no password-reset email flow in this version.

## Verification
With ColdFusion running, execute:

```
python3 tests/tracker/test_http.py
python3 tests/tracker/test_database.py
python3 tests/tracker/test_categories.py
python3 tests/tracker/test_bas.py
```

The black-box suite creates fictional `@example.com` accounts and cleans up its fixture records. It exercises login/logout, CSRF rejection, POST-only deletion, invalid money/dates, GST rounding, escaped descriptions, cross-account read/update/delete denial, record editing/deletion and CSV export. The pre-existing FW/1 suite requires TestBox, which is not installed in this checkout.

The database checks create a short-lived token-protected, loopback-only CFML test endpoint, verify rows directly in basDSN and run test mutations inside a rolled-back transaction. The endpoint is removed in a finally block. Checks cover persisted password hashes, a second service instance, BIGINT values, literal searches, SQL injection input, duplicate email, ownership, unchanged updates and deletion.

## Users and profile
The single Super Admin is `peter.tanswell@cleverminds.com.au`. This role manages accounts via Users. New accounts are always ordinary users; posted role fields are ignored. The Super Admin does not gain access to other users’ financial records. Peter was provisioned because the email was absent, with a generated initial password supplied privately in the task response; use Profile to change it.

The fresh-install schema includes role/session-version columns. Existing installations apply `database/migrations/002_user_access.sql` once; it has already been applied to this local basDSN. A unique generated column enforces at most one Super Admin. Existing users retain the ordinary role. There is no public promotion or admin-creation endpoint.

Profile displays account details and changes the signed-in user’s password only. It requires the current password and a confirmed new password (12–128 characters), rejects reusing the current password and limits change attempts to five per 15-minute session window. The new hash/salt are saved atomically with auth_version incremented. The current session rotates and stays signed in; other sessions are rejected on their next request. Account role/session version is read from MySQL on every request.

HTTP tests now set up temporary users through a short-lived local service fixture, then delete their test accounts. To include Super Admin screen checks, provide `LEDGER_TEST_ADMIN_PASSWORD` and optionally `LEDGER_TEST_ADMIN_EMAIL` as environment variables. The admin screen checks create and clean up one ordinary test account. No production password is stored in the tests. Database checks also cover admin authorization and password/session-version changes inside a rollback.

## Categories
Categories is a shared list managed only by the Super Admin. Ordinary users have no Categories navigation, management link or access to its list/edit/save/delete routes. They select from the shared list in transaction forms. Every service-level management operation checks the actor’s current database role.

Names are trimmed, 1–40 characters, without control characters, and unique case-insensitively across the shared list. Renaming updates the displayed label through category-ID joins in transaction lists, reports and exports. Used categories cannot be deleted. Financial records remain private to their owner.

Migration 004 (already applied locally) combines existing per-user category names without deleting transactions. It retains the original table as `bas_categories_legacy_004`. The runtime uses only the new shared `bas_categories` table and no longer seeds categories for new users. Do not rerun migration 003 after this change. The fresh-install schema now uses shared categories.

Category mutations and transaction saves acquire a shared catalog lock on the Super Admin user row. Transactions now reference stable category IDs. Labels are joined on read, including case-only renames, and used-category deletion is restricted.

`test_categories.py` verifies role restrictions, shared options for ordinary users, rename propagation and protected deletion inside a rollback. The HTTP regression suite checks direct management route denial and ordinary-user transaction selection.

## BAS period reporting and expense GST
Dashboard and Reports share the same period resolver: Monthly, Quarterly or Financial year. Financial years start 1 July, with July–September Q1, October–December Q2, January–March Q3, and April–June Q4. Select the starting financial year and quarter, or a specific month. Current month remains the default. Historical periods, leap years, July rollover and end-of-period boundaries are tested. SQL ranges are inclusive at the start and exclusive at the next period’s first date. Charts, cards, category breakdowns, transaction links, detail CSV and BAS summary CSV use those bounds.

Amounts remain **excluding GST** for income and expenses. Income retains automatic 10% GST. On expense entry, copy the actual GST amount from the receipt/invoice (enter 0 for confirmed no GST), then enter the eligible claimable percentage. It starts at 0%, and eligibility/business use must be confirmed separately. GST paid is distinct from credits. The exact percentage is stored as integer basis points to avoid changing it when a rounded credit is edited. Claimable cents are rounded half-up, per transaction.

Existing expenses are **unreviewed**, with no inferred credits or GST. The period banner reports the pending count, marks GST totals provisional, and links to a filtered list of expenses requiring review. Missing GST in a direct service submission also remains unreviewed. The browser form requires explicit GST for expenses. Confirming zero is different from missing data. Income records are marked reviewed and cannot retain expense credits when changing type.

Net business amount is income minus expenses, both excluding GST. It is not an income-tax profit calculation or bank balance. Net GST is GST collected minus entered credits, with a negative value indicating a credit position. Both outputs are for accountant review. Reporting uses recorded transaction dates, not an invoice/accrual subsystem. For cash-basis reporting these dates must be the payment dates. Confirm accounting basis with the accountant before relying on reports for a return.

`database/migrations/005_expense_gst.sql` has been applied locally. The fresh schema includes the same fields. The BAS summary CSV provides selected start/end dates, date basis, business totals, GST paid/collected/credits/net, unreviewed expense count and review status. Detail CSV adds explicit GST columns, exact claimable percentage and review status, preserving formula-injection protection.

## Stable category IDs
Migration `006_category_ids.sql` is applied locally. `bas_transactions.category_id` is required and references `bas_categories.id` through `fk_bas_transactions_category_id`, with `ON DELETE RESTRICT` and `ON UPDATE RESTRICT`. The old transaction `category` name column and its indexes were removed after mapping verification. The new indexes cover category ID and user/category ID.

Transaction forms submit `categoryId`. The service validates it against the shared list, stores only the ID, and returns both `categoryId` and the joined current `category` label. Reports, transaction search and exports still display names. Renaming changes only the category row and does not update transaction history timestamps. Super Admin management restrictions and private financial ownership are unchanged.

For another existing installation, use the guarded runner `python3 tests/tracker/migrate_category_ids.py` after applying earlier migrations, with the local ColdFusion server and basDSN available. It checks for unmapped names before backfill, verifies every ID matches before finalizing, then compares transaction count and amount/GST sums. It can resume after the nullable column was added. A completed migration is a no-op except verification. DDL is not transactional: run with application writes paused. If running the SQL manually, stop if its unmapped-count check is nonzero. The fresh-install schema already uses IDs.

`python3 tests/tracker/test_category_ids.py` verifies the actual foreign-key metadata, absence of the old column, ID persistence, joined rename/search behavior, invalid-ID rejection, name-only submission rejection, and referenced-category deletion protection. Fixtures are rolled back.

## Personal workspace modules
Migrations 007–009 are applied locally, and `database/schema.sql` includes the new tables for fresh installations. Workspace preferences select visible modules and a default landing. Login and the root URL honor the default. Fresh users see Gig economy income, Primary income and Superannuation, with Gig initially selected. At least one module must stay visible and the default must be visible. Hiding a module preserves records and only customizes navigation; authenticated direct access remains available. Workspace/Profile and admin catalogues remain reachable.

Primary income is a manual payslip register, separate from business income and GST. Employer/source, pay date and positive gross are required. Optional period dates must be provided together and in order. Tax withheld, deductions and employer super are nonnegative, with up to two decimals and at most 999,999,999.99 per amount. Net = gross − tax − deductions and cannot be negative. No tax rates are inferred. Employer super is a separate informational figure and does not automatically create super movements. Monthly/quarterly/Australian-FY totals and CSV use pay dates.

Super Admin manages the shared fund directory, including optional postal address and contact fields. Users attach private labelled accounts to funds. Account, snapshot and movement access always checks the user, including when the requesting user is Super Admin. Snapshot/movement foreign keys also enforce ownership. Used funds/accounts cannot be deleted. Shared category usage counts include super movements, so category deletion also protects these references.

Reported super balances are manual dated snapshots (one per account/date). A snapshot includes all movements through its date. The tracked estimate adds only movements strictly after the latest snapshot date; earlier and same-date entries are not added again. An account without a snapshot has no invented estimate. Summary totals exclude unvalued accounts and say how many accounts are valued. Balance dates vary by account. Snapshots/estimates are independent of the selected movement-report period and are labelled accordingly; estimates are not current market valuations.

Movement types: employer/personal contributions, rollover in/out, withdrawal, fee, tax, investment gain/loss. Amounts are positive; type determines inflow/outflow. Categories are optional references to the Super Admin-managed shared catalogue. No bank, employer or fund integrations, automatic employer postings, tax calculations or market forecasts are included. All values use the same user-entered currency units without conversion.

Verification commands: `python3 tests/tracker/test_primary.py`, `python3 tests/tracker/test_superannuation.py`, `python3 tests/tracker/test_workspace.py`, or the entire suite with `python3 -m unittest discover -s tests/tracker -p 'test_*.py' -v`. Service fixtures roll back; HTTP fixtures remove their fictional records. The optional admin-login test still requires environment-provided credentials.
