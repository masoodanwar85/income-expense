# Categories CRUD

Scope: per-user categories with create/list/edit/delete, a 1–40 character name, case-insensitive uniqueness per user, transaction counts and navigation matching Ledger. Defaults remain available initially. Renames update existing transaction labels; used categories cannot be deleted. Empty category lists are allowed; transaction entry directs the user to add a category.

1. Add real database tests for ownership, uniqueness, rename propagation, protected deletion, persistence and transaction validation. Establish failure before implementation.
2. Add bas_categories and migrate every existing user's defaults and used transaction labels. Link bas_transactions(user_id,category) to bas_categories(user_id,name) with cascading renames and restricted deletion. Preserve users/transactions.
3. Replace hard-coded category reads/validation with owner-scoped queries. Seed defaults atomically only when creating a user; implement category CRUD with parameterized SQL and ownership checks.
4. Add Categories controller, templates, POST/CSRF gates, navigation and delete confirmation. Keep dashboard, reports, exports and transaction dropdowns consistent.
5. Verify database and HTTP suites; inspect desktop/mobile UI; request independent review.
