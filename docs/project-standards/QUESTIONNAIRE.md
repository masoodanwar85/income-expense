# Conditional project questionnaire

## Always ask, unless already answered
- What should the project accomplish, and who will use it?
- Which type: website, internal business system, online store, SaaS product, mobile app, API/automation, or custom?
- What belongs in the first version, and what should wait?

## Branch by project type
| Type | Relevant follow-ups |
| --- | --- |
| Website | Pages, content, branding, contact form, languages; ask about accounts or payments only if relevant. |
| Internal business system | Departments, workflows, user roles, approvals, reports, imports; offer HR, inventory, sales/CRM, purchasing, finance and custom modules. |
| Online store | Products and variants, stock, checkout, payment methods, delivery, tax regions and returns; offer HR only if staff management is requested. |
| SaaS | Organizations/tenants, roles, onboarding, subscriptions if needed, usage limits and integrations. |
| Mobile app | Platforms, offline behavior, notifications, device features and backend needs. |
| API/automation | Inputs, outputs, authentication, integrations, scheduling, retry behavior and logs. |
| Custom | Main entities, user actions and workflow; derive further questions from those answers. |

## Optional modules
Ask which modules are needed. For each selected module ask Simple or Detailed, explain the proposed scope, and ask about its relevant fields. Modules absent from a project type can still be selected by the user.

## HR branch
1. Do you want an HR module? None / Simple / Detailed.
2. Simple: employee directory only, or directory plus basic leave requests? Which proposed employee fields should be required, optional or removed?
3. Detailed: which additions do you want: attendance, shifts, leave balances/approvals, recruitment, onboarding, performance, documents, employee self-service, payroll?
4. Attendance selected: working calendar, time zone, entry method and approval rules?
5. Recruitment selected: hiring stages, candidate fields and access roles?
6. Payroll selected: country/region, currency, pay frequency, calculation scope, existing payroll integration and approvers? Keep jurisdiction rules unresolved until verified; never invent tax calculations.
7. Documents or sensitive HR fields selected: who can view/edit them, retention expectations and export needs?

## Cross-cutting questions, only where relevant
- Roles and permitted actions; login/identity provider if accounts are needed.
- Single organization or multiple organizations; branches if needed.
- Language, dates, time zones and currencies if used.
- Existing data, imports/exports, external services and notifications.
- Accessibility, branding, devices, hosting preference and delivery priorities.
- Technical preferences: use existing choices or offer understandable recommendations after the scope is known.

Finish with a short summary of selected modules, included/excluded fields, unresolved decisions and first-version acceptance criteria.
