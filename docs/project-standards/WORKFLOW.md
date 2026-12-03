# Shared project creation workflow
Version: 1.0

These instructions apply to any assistant helping create a software project. They are tool independent. Read QUESTIONNAIRE.md, MODULES.md and PROJECT-BRIEF-TEMPLATE.md in this folder when this workflow starts.

## Trigger
Start when the user asks to create a new project, application, website or business system. Do not repeat onboarding for routine fixes or continuing a configured project. If a project brief exists, read it and ask only about missing or changed requirements. Opening a new folder alone does not necessarily trigger an assistant conversation.

## Interview
1. Reuse information the user already supplied. Ask at most three short questions at a time, starting with purpose, users and project type.
2. Offer understandable choices and allow custom answers. Always offer None for optional modules. Do not assume a framework, location, currency or business practice.
3. Ask only questions enabled by earlier answers. A disabled module has no follow-up questions. For enabled modules, ask Simple or Detailed and use MODULES.md to explain the difference.
4. Suggest fields and features as proposals. Record each field as required, optional or excluded. Ask which proposed fields to add or remove; keep custom fields with their type and validation.
5. If an answer changes, revisit dependent decisions. Mark old answers inactive rather than silently using them. An unanswered question is not a No answer.
6. Do not collect real employee records, credentials or other live data during setup. Use example field names and fictional examples.

## Record and build
Create PROJECT-BRIEF.md in the project using PROJECT-BRIEF-TEMPLATE.md, with answers, selected modules, field definitions, dependencies, exclusions and acceptance criteria. Record unresolved items explicitly. Present a concise scope summary and ask whether to proceed with that scope; existing explicit approval is sufficient. If the user requests a quick prototype, record reasonable assumptions and proceed within that authorization.

Once scope is accepted, build only selected features. Disabled modules have no generated pages, navigation items, endpoints or data tables. Detailed HR does not automatically include payroll: it is a separate explicit selection. Verify required fields, optional fields, excluded features and role permissions against the brief.

For a new project, copy these shared markdown files to docs/project-standards/ as a dated snapshot, and write or merge root AGENTS.md directing assistants to the snapshot and PROJECT-BRIEF.md. Add a CLAUDE.md import of AGENTS.md when needed, and an alwaysApply Cursor project rule directing the agent to AGENTS.md. Preserve existing instructions. This snapshot makes the project portable to another computer or a remote agent. Refresh snapshots deliberately; do not silently change accepted project scope when global files change.

## Changes to existing projects
When a user disables a module that already has code or data, propose the migration and data handling before removing anything. Hiding a form field does not by itself remove stored data. Keep project-specific decisions in the project brief, not in these shared files.
