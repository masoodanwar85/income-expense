# Personal Finance Implementation Plan

**Goal:** Deliver the remaining workspace, salary and superannuation features.
**Architecture:** Separate PrimaryIncome and Superannuation services/controllers/views; shared existing authentication, layout, Period and category options. Workspace service controls per-user display preferences and landing.
**Stack:** ColdFusion FW/1, MySQL basDSN, local CSS/JS, Python HTTP/CF integration tests.
**Spec:** docs/superpowers/specs/2026-12-06-personal-finance.md

## Global constraints
Preserve existing financial data. No file storage. Financial records always scoped to user. Super Admin only manages shared catalogues. Manual monetary entries in integer cents. No tax or investment forecasts. No changes to existing Ledger/BAS computation.

## Review focus
Cross-user forged IDs; one-owner composite account relations; same-day snapshot/movement double-counting; stale dates/negative net/invalid money; disabling all modules or defaulting to a hidden module; CSV injection and range mismatch.

## Tasks and ownership
1. Primary income worker owns model/PrimaryIncome.cfc, controllers/primary.cfc, views/primary/*, assets/primary.css, database/migrations/007_primary_income.sql, tests/tracker/test_primary.py. Write service and HTTP tests first. init(datasource="basDSN"), records(owner,startDate,endDate), get(owner,id), save(owner,fields), remove(owner,id), totals(records). Controller calls application.primary and application.periods. Views use rc.period and existing shared selector with rc.totals.pendingGst=0.
2. Super worker owns model/Superannuation.cfc, controllers/superannuation.cfc, controllers/funds.cfc, views/superannuation/* views/funds/*, assets/superannuation.css, database/migrations/008_superannuation.sql, tests/tracker/test_superannuation.py. Write tests first. Controller calls application.superannuation, application.periods and application.ledger.categoryOptions. Service implements private account/snapshot/movement CRUD and admin fund directory. Schema and exact interface chosen within this ownership and documented in report.
3. Root owns model/Workspace.cfc, controllers/workspace.cfc, views/workspace/*, Application.cfc, auth/layout changes, shared CSS integration, migration009, schema/docs integration. Apply migrations007–009 after worker SQL exists. No worker edits shared integration files or executes schema changes.
4. Integrate and run complete tracker suite, independently review each bounded module, verify UI at desktop/mobile, remove all fictional test fixtures. Do not commit unrelated existing changes.
