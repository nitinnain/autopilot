---
name: drive
description: Used to build a new feature or resume, report on one in progress.
---
# Drive

Deliver the request end-to-end and leave a trail for audit. This only fxes what gets recorded, not how to engineer.

## Trail
`features/<ID>/` contains the plan and evidence. The `plan.md` file is the contract for what was requested. It's not a task list.
- Intent
- Acceptance
- Decisions
- Evidence
- Handoff

Make commits with a `Feat: <ID> - <short description>`.
<ID> is the ticket ID if given or configured in Agents.md, else what `./scripts/trail.sh next` prints.
Write plan.md right away so the ID is taken. If two features end up with the same ID, suffix new onew with `F007.1`, `F007.2`, etc.

## Flow
1. Start or resume - If plan.md exists, check Handoff against working tree, commits, PR before next action.
2. Plan - Write plan.md. Ask only about ambiguities that are expensive to reverse (data models, APIs, Auth, migrations).
  Otherwise record the assumptions in Decisions.
3. Build - Implement, each behavioour change leaves Evidence.
4. Verify - Run tests. For code changes, get an independent audit of the diff against the plan.md (with the tools native reviewer where there is one, else use `diff-audtor`). If you skip audit, record why in Decisions.
5. Finish - Update Acceptance, Handoff, and report what shipped. Commit and push, open PR (with `<ID> title`). Record the commit SHA in Evidence. If you have a PR, record the PR URL in Evidence. If you have a reviewer, record their name in Evidence.
