# BAS reporting phase

Authorized: dashboard and Reports monthly/quarterly/Australian financial-year selectors, expense GST capture, accountant summaries and matching exports. Defer payroll, workspace modules, superannuation and statutory filing.

Defaults: keep current month at first load and income amounts excluding 10% GST. All amount fields remain excluding GST to preserve existing data. Expense GST is entered explicitly, with an explicit claimable percentage (0–100, defaults to 0). Old expenses are marked GST unreviewed and never inferred from their amounts. Period membership uses existing transaction dates; label this basis and ask accountant to confirm payment dates/basis separately. No accrual ledger or automatic tax eligibility decisions.

1. Test date boundaries, financial-year quarters, exact GST cents, partial credits, legacy review status and scoped date-range queries.
2. Add gst_reviewed and claimable_gst_cents columns; preserve existing data and income GST.
3. Implement common validated Period service with inclusive start/exclusive end, historical selection, parameterized range queries and totals.
4. Implement reusable period selector, dashboard fifth card, Reports GST paid/credits/net GST and accountant CSV; synchronize cards, tables, chart, links and exports.
5. Update expense form/preview and transaction detail export. Test server validation and user isolation; visually verify responsive layouts and request review.
