---
name: develop
description: Build a feature, resume work, or report its status with a delivery trail.
---
# Develop

Deliver the requested outcome and preserve the decisions and evidence needed to resume or review it. Only fixes what gets recorded; not how to engineer.

## Trail

Use `features/<ID>/plan.md` as the record of intent, acceptance, decisions, evidence and handoff. Start from `assets/plan-template.md` in this skill.

From the target repository, run `bash "<SKILL_DIR>/scripts/trail.sh" status` for the inventory, `show <ID>` for a record, or `next` for the next sequential ID.

Use the supplied ticket ID or the convention in AGENTS.md. Otherwise use the suggested `F<NNN>`. Claim <ID> promptly in plan. If concurrent work claims the same ID, coordinate and use a suffix such as `F007.1` for a new record.

## Flow

1. Start or resume. Read the plan and reconcile its handoff with the working tree, commits and any PR.
2. Plan. Record observable acceptance outcomes. Ask only about consequential ambiguities that are expensive to reverse (such as data models, APIs or migrations). Record reasonable assumptions in Decisions.
3. Build. Implement the request and record evidence for behavior changes. Evidence tied to Acceptance criteria decays fast if it's only pasted summaries. Store command outputs, test exit codes, and target commit SHAs so another developer can verify them.
4. Verify. Run relevant tests and record commands, exit codes, results and revisions. For code changes, seek an independent review against the plan using the tool/harness' available reviewer or diff-auditor. Record the reviewer and findings, or explain why review was unavailable.
5. Finish. Update acceptance and handoff. Commit the code with `<ID> - <description>` if authorized, run the tests on it, record that SHA as `Verified-Commit: <SHA>` in Evidence, then commit the plan and evidence with the same subject format. If you cannot commit, leave `Verified-Commit` unfilled and record the work as unverified. Record who authorized delivery (could be human/AI agent/auto), and any PR links. Push and open a PR titled `<ID> - <description>` when delivery is authorized. Report remaining blockers and unverified outcomes.
Before delivery, the inventory marks verification `stale` when code differs from the recorded revision. Once that revision is on the default branch, only later `<ID> - ` commits make it stale. Plans and evidence files do not count as code. A squash or rebase may show `unconfirmed`.
