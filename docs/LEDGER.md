# Ledger

Open http://localhost:8500/bas/ and sign in with an account created by the Super Admin. Public registration is disabled. Amounts are currency-neutral; use one consistent currency.

Income amounts exclude GST. Each income entry adds 10% GST, rounded half-up to the nearest cent. Net balance = income excluding GST − expenses. GST is not profit. Reports also show income receipts including GST. No expense credits, tax filing, bank reconciliation or jurisdiction-specific rules are calculated.

## Database
The application requires ColdFusion 2025, the installed FW/1, and a configured MySQL datasource named `basDSN`. Create `bas_users` and `bas_transactions` with `database/schema.sql` before starting. Datasource credentials stay in ColdFusion Administrator; no credentials are embedded in application source.

Accounts, password hashes and all transaction operations use parameterized SQL. Amounts/GST use BIGINT integer cents. Email uniqueness is enforced by MySQL. Transaction updates/deletes check and lock the user-owned row in a database transaction. Each SELECT/UPDATE/DELETE of transaction records includes the authenticated user ID. There is no file-store fallback. Back up the MySQL database privately.

Passwords are individually salted PBKDF2-HMAC-SHA256 (600,000 iterations). Any legacy file is unused. The application does not read, write or initialize a file store. The storage directory continues to deny direct HTTP requests.

Use HTTPS for deployed instances. Session cookies are HttpOnly/SameSite=Lax, and Secure on HTTPS requests. Configure the web server to deny HTTP access to storage, tests, examples, framework, docs and model/controller source paths in production. Keep ColdFusion debugging disabled (the tracker also disables debug output for its requests). Old framework tests/examples remain untouched. There is no password-reset email flow in this version.

## Verification
With ColdFusion running, execute:

```
python3 tests/tracker/test_http.py
python3 tests/tracker/test_database.py
```

The black-box suite creates fictional `@example.com` accounts and cleans up its fixture records. It exercises login/logout, CSRF rejection, POST-only deletion, invalid money/dates, GST rounding, escaped descriptions, cross-account read/update/delete denial, record editing/deletion and CSV export. The pre-existing FW/1 suite requires TestBox, which is not installed in this checkout.

The database checks create a short-lived token-protected, loopback-only CFML test endpoint, verify rows directly in basDSN and run test mutations inside a rolled-back transaction. The endpoint is removed in a finally block. Checks cover persisted password hashes, a second service instance, BIGINT values, literal searches, SQL injection input, duplicate email, ownership, unchanged updates and deletion.

## Users and profile
The single Super Admin is `peter.tanswell@cleverminds.com.au`. This role manages accounts via Users. New accounts are always ordinary users; posted role fields are ignored. The Super Admin does not gain access to other users’ financial records. Peter was provisioned because the email was absent, with a generated initial password supplied privately in the task response; use Profile to change it.

The fresh-install schema includes role/session-version columns. Existing installations apply `database/migrations/002_user_access.sql` once; it has already been applied to this local basDSN. A unique generated column enforces at most one Super Admin. Existing users retain the ordinary role. There is no public promotion or admin-creation endpoint.

Profile displays account details and changes the signed-in user’s password only. It requires the current password and a confirmed new password (12–128 characters), rejects reusing the current password and limits change attempts to five per 15-minute session window. The new hash/salt are saved atomically with auth_version incremented. The current session rotates and stays signed in; other sessions are rejected on their next request. Account role/session version is read from MySQL on every request.

HTTP tests now set up temporary users through a short-lived local service fixture, then delete their test accounts. To include Super Admin screen checks, provide `LEDGER_TEST_ADMIN_PASSWORD` and optionally `LEDGER_TEST_ADMIN_EMAIL` as environment variables. The admin screen checks create and clean up one ordinary test account. No production password is stored in the tests. Database checks also cover admin authorization and password/session-version changes inside a rollback.
