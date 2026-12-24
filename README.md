# Autopilot

An AI coding workflow that leaves a reliable delivery trail without impairing how the coding model thinks.

## How to Use

```text
/drive <Your Prompt>
/drive <Feature-ID>
```

## What It Does

Autopilot aims for consistency across agents, sessions, and developers without overriding an agent's engineering judgment. Agents are capable—so don't interrupt how they decide to implement a change. Instead, Autopilot standardizes evidence, handoffs, and authorized delivery.

Rigid `spec > plan > build > verify > ship` workflow skills add overhead without helping; what matters is recording outcomes rather than managing internal agent tasks.

* **Decision trail:** Preserve why choices were made.
* **Clear authorization:** Record who approved delivery and scope.
* **Acceptance evidence:** Tie proof directly to acceptance criteria.
* **Findable records:** Keep artifacts easy to inspect and resume.

## Skills

* `drive` — Your daily driver. One prompt to a finished feature with an audit trail in `features/<ID>/`. Also resumes prior sessions, inspects work in progress, or reports status. For diff checks, `drive` calls `diff-auditor` only against `plan.md`.

### One-Time Setup / Audit Skill

* `prepare-repo` — Inspects a codebase to create, audit, or update `AGENTS.md` (and an optional `CONTEXT.md` if needed).

## Agents

* `diff-auditor` — A read-only subagent (`Read`, `Grep`, `Glob`, `Bash`) that audits a diff against `plan.md` for drift, missing evidence, and missing tests. It is the only agent Autopilot runs.

