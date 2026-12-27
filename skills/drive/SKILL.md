---
name: drive
description: Build a feature, resume work, or report its status with a delivery trail.
---
# Drive

Deliver the requested outcome and preserve the decisions and evidence needed to resume or review it. Only fixes what gets recorded; not how to engineer.

## Trail

Use `features/<ID>/plan.md` as the record of intent, acceptance, decisions, evidence and handoff. Start from `assets/plan-template.md` in this skill.

Run `bash scripts/trail.sh status` for the inventory, `bash scripts/trail.sh show <ID>` for a record, or `bash scripts/trail.sh next` for the next sequential ID.

Use the supplied ticket ID or the convention in AGENTS.md. Otherwise use the suggested `F<NNN>`. Claim <ID> promptly in plan. If concurrent work claims the same ID, coordinate and use a suffix such as `F007.1` for a new record.

## Flow

1. Start or resume. Read the plan and reconcile its handoff with the working tree, commits and any PR.
2. Plan. Record observable acceptance outcomes. Ask only about consequential ambiguities that are expensive to reverse (such as data models, APIs or migrations). Record reasonable assumptions in Decisions.
3. Build. Implement the request and record evidence for behavior changes. Evidence tied to Acceptance criteria decays fast if it's only pasted summaries. Store command outputs, test exit codes, and target commit SHAs so another developer can verify them.
4. Verify. Run relevant tests and record commands, exit codes, results and revisions. For code changes, seek an independent review against the plan using the tool/harness' available reviewer or diff-auditor. Record the reviewer and findings, or explain why review was unavailable.
5. Finish. Update acceptance and handoff. Record the tested code revision as `Verified-Commit: <SHA>` in Evidence. Record relevant PR links if present. Commit with `<ID> - <description>` when authorized. Push and open a PR titled with the ID when delivery is authorized. Report remaining blockers and unverified outcomes.
The inventory marks verification stale when code outside `features/` differs from the recorded revision. It checks local Git ancestry for merge status, so squash merges may require manual confirmation.
