# Module catalog and field rules

Simple and Detailed are starting proposals, not fixed requirements. Confirm the chosen subset. Do not enable every module by default.

| Module | Simple proposal | Detailed additions to offer |
| --- | --- | --- |
| HR | Employee directory; optional basic leave requests | Attendance, shifts, leave balances, multi-step approvals, recruitment, onboarding, performance, documents, self-service; payroll separately selected |
| Sales/CRM | Contacts, leads, notes, status | Pipeline stages, activities, assignments, automations and reports |
| Inventory | Items, locations, stock movements | Variants, batches/serials, transfers, reorder rules and valuation |
| Purchasing | Suppliers and purchase orders | Requisitions, approvals, receipts and matching |
| Finance | Income/expense records and summaries | Accounts, ledgers, reconciliation, budgets and verified regional requirements |
| Projects/tasks | Projects, tasks, assignees and status | Dependencies, milestones, time tracking, budgets and approvals |
| Custom | User-defined entities and actions | User-selected advanced workflow and reporting |

## HR field proposals
| Entity | Simple proposal | Detailed optional fields |
| --- | --- | --- |
| Employee | Employee ID, display name, work email (optional unless used for login), department, job title, start date, employment status | Manager, branch, employment type, work schedule, document references |
| Leave request (only if selected) | Employee, leave type, start/end dates, reason (optional), status | Balance, approver, partial days, attachment reference |
| Attendance (only if selected) | None | Employee, work date, clock-in/out, source, approval status |
| Recruitment (only if selected) | None | Candidate name/contact, job opening, hiring stage, interview notes and owner |
| Payroll (only if selected) | None | Pay period, employee, approved pay components and deductions, currency, approval status |

Birth date, home address, national ID, bank details, medical information and salary are excluded by default. Include only explicitly needed fields and define restricted access. Detailed HR does not imply these fields.

For every included field record: name, data type, required/optional, default if any, validation, visibility/edit roles and source. Confirm allowed status values. Derive reference relationships from selected entities; do not generate references to disabled modules.

When adding your own module, define its Simple proposal, Detailed options, fields, conditional questions, dependencies and acceptance criteria here. Keep specific project selections in PROJECT-BRIEF.md.
