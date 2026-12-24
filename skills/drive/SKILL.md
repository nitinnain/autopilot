---
name: drive
description: Used to build a new feature or resume, report on one in progress.
---
# Drive

Deliver the request end-to-end and leave a trail for audit.

## Trail
`features/<ID>/` contains the plan and evidence. 
The `plan.md` file is the contract for what was requested. It's not a task list.
- Intent
- Acceptance
- Decisions
- Evidence
- Handoff

Make commits with a `Feat: <ticket-ID> - <short description>`

## Flow
1. Start or resume
2. Plan - Write plan.md. Ask only about ambiguities that are expensive to reverse (data models, APIs, Auth, migrations).
  Otherwise record the assumptions in Decisions.
3. Build - Implement, each behavioour change leaves Evidence.
4. Verify - Run tests. For code changes, get an independent audit of the diff (with the tools  `diff-audtor`) against the plan. If you skip audit, record why in Decisions.
5. Finish - Update Acceptance, Handoff, and report what shipped. Commit and push. Record the commit SHA in Evidence. If you have a PR, record the PR URL in Evidence. If you have a reviewer, record their name in Evidence.
