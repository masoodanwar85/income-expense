# Personal workspace, primary income and superannuation

Authorized by the request to implement the remaining client items. Extend ColdFusion FW/1 with basDSN; retain private financial data and existing BAS functionality. Use integer cents, parameterized SQL, POST/CSRF mutation gates, role checks and existing responsive green interface.

## Workspace
Users choose visible modules (Gig Economy, Primary Income, Superannuation) and a default landing module. At least one remains enabled and the default must be enabled. Hiding changes navigation only, preserves data and is not a permission boundary. Fresh users retain Gig as default; all three modules are initially available. Sidebar and workspace tabs show enabled modules. Login and root landing route honor the default. Workspace settings remain reachable.

## Primary income
Private CRUD payslip entries: employer/source required (1–120), pay date required, optional period start/end (both or neither, start<=end), gross pay required positive, tax withheld/deductions/employer super >=0, notes optional up to1000. Gross pay minus tax and deductions is net pay; reject negative net. Employer super is recorded separately, not deducted from net and never auto-posted to funds. Manual figures only, no payroll/tax-rate calculation or GST. Reuse Period resolver for monthly/quarterly/Australian-FY filters, totals and CSV matching the selected range. Historical data editable/deletable by owner only.

## Superannuation
Super Admin manages shared fund directory: required name (1–120); optional address1,address2,suburb,state,postcode,contact person/email/phone. Restrict directory deletion if accounts reference it. Users manage private fund accounts with required fund ID and account label (1–80), optional notes. Users record dated reported balances with notes and dated account movements with type, description, optional shared category_id, positive amount and optional notes. Types: employer_contribution, personal_contribution, rollover_in, rollover_out, withdrawal, fee, tax, investment_gain, investment_loss. No automatic employer contribution/tax/investment calculations.

Balances: keep reported balance snapshots and movements separate. Latest reported balance includes movements through its entire date; only strictly later dated movements adjust a clearly labelled tracked estimate. Do not add same-day or earlier movements twice. Never present estimates as current market valuations. Show latest balance/date per account, unvalued account state, per-period contributions/movements and all-account summary. Manual changes and all CRUD operations owner-scoped; account deletion restricted when snapshots or movements exist. User/account relationships enforced by foreign keys, including composite ownership where suitable. Fund directory details are shared; account balances/movements remain private even from Super Admin.

## Decisions made for first usable version
Manual fund balances/contacts rather than integrations; Super Admin fund directory follows existing shared-category permissions. No member numbers/credentials collected. Employer super in payslips and super movements are independent entries, explicitly labelled to avoid implied synchronization. Currency uses existing app units without conversion. Preserve existing BAS data/calculations and category-ID design.
