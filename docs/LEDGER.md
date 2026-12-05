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

Names are trimmed, 1–40 characters, without control characters, and unique case-insensitively across the shared list. Renaming updates all linked transaction labels, reports and exports across users. Used categories cannot be deleted. Financial records remain private to their owner.

Migration 004 (already applied locally) combines existing per-user category names without deleting transactions. It retains the original table as `bas_categories_legacy_004`. The runtime uses only the new shared `bas_categories` table and no longer seeds categories for new users. Do not rerun migration 003 after this change. The fresh-install schema now uses shared categories.

Category mutations and transaction saves acquire a shared catalog lock on the Super Admin user row. The foreign key from transaction category to category name cascades renames and restricts used-category deletion. Case-only renames explicitly update labels as well.

`test_categories.py` verifies role restrictions, shared options for ordinary users, rename propagation and protected deletion inside a rollback. The HTTP regression suite checks direct management route denial and ordinary-user transaction selection.

## BAS period reporting and expense GST
Dashboard and Reports share the same period resolver: Monthly, Quarterly or Financial year. Financial years start 1 July, with July–September Q1, October–December Q2, January–March Q3, and April–June Q4. Select the starting financial year and quarter, or a specific month. Current month remains the default. Historical periods, leap years, July rollover and end-of-period boundaries are tested. SQL ranges are inclusive at the start and exclusive at the next period’s first date. Charts, cards, category breakdowns, transaction links, detail CSV and BAS summary CSV use those bounds.

Amounts remain **excluding GST** for income and expenses. Income retains automatic 10% GST. On expense entry, copy the actual GST amount from the receipt/invoice (enter 0 for confirmed no GST), then enter the eligible claimable percentage. It starts at 0%, and eligibility/business use must be confirmed separately. GST paid is distinct from credits. The exact percentage is stored as integer basis points to avoid changing it when a rounded credit is edited. Claimable cents are rounded half-up, per transaction.

Existing expenses are **unreviewed**, with no inferred credits or GST. The period banner reports the pending count, marks GST totals provisional, and links to a filtered list of expenses requiring review. Missing GST in a direct service submission also remains unreviewed. The browser form requires explicit GST for expenses. Confirming zero is different from missing data. Income records are marked reviewed and cannot retain expense credits when changing type.

Net business amount is income minus expenses, both excluding GST. It is not an income-tax profit calculation or bank balance. Net GST is GST collected minus entered credits, with a negative value indicating a credit position. Both outputs are for accountant review. Reporting uses recorded transaction dates, not an invoice/accrual subsystem. For cash-basis reporting these dates must be the payment dates. Confirm accounting basis with the accountant before relying on reports for a return.

`database/migrations/005_expense_gst.sql` has been applied locally. The fresh schema includes the same fields. The BAS summary CSV provides selected start/end dates, date basis, business totals, GST paid/collected/credits/net, unreviewed expense count and review status. Detail CSV adds explicit GST columns, exact claimable percentage and review status, preserving formula-injection protection.
