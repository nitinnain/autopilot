# Autopilot

An AI coding workflow that leaves a reliable delivery trail without impairing how the coding model thinks.

Most agentic harnesses over-engineer internal state machines while leaving git history, approvals, and test proof ambiguous. Autopilot treats the repo's audit trail as the contract—instead of micromanaging how the model thinks.

## How to Use

```text
/develop <Your Prompt>
/develop <Feature-ID>
```

```bash
# Develop skill's read-only helper.
# The inventory uses local worktrees and fetched refs.
# Sequential IDs are suggestions until a plan is created.
bash /path/to/autopilot/skills/develop/scripts/trail.sh status   # or: next, show <ID>
```

## What It Does

Autopilot aims for consistency across agents, sessions, and developers without overriding an agent's engineering judgment. Agents are capable—so don't interrupt how they decide to implement a change. Instead, Autopilot standardizes evidence, handoffs, and authorized delivery.

Rigid `spec > plan > build > verify > ship` workflow skills add overhead without helping; what matters is recording outcomes rather than managing internal agent tasks.

* **Decision trail:** Preserve why choices were made.
* **Clear authorization:** Record who approved delivery and scope.
* **Acceptance evidence:** Tie proof directly to acceptance criteria.
* **Findable records:** Keep artifacts easy to inspect and resume.

## Skills

* `develop` — Your daily driver. One prompt to a finished feature with an audit trail in `features/<ID>/`. Also resumes prior sessions, inspects work in progress, or reports status. For diff checks, `develop` calls `diff-auditor` only against `plan.md`.

### One-Time Setup / Audit Skill

* `prepare-repo` — Inspects a codebase to create, audit, or update `AGENTS.md` (and an optional `CONTEXT.md` if needed).

## Agents

* `diff-auditor` — A read-only subagent (`Read`, `Grep`, `Glob`, `Bash`) that audits a diff against `plan.md` for drift, missing evidence, and missing tests. It is the only agent Autopilot runs.

## Install

### 1. One real copy
mkdir -p ~/.agents/skills ~/.agents/agents
mkdir -p ~/.gemini/config/skills ~/.gemini/config/agents
mkdir -p ~/.claude/skills ~/.claude/agents

unzip ~/Downloads/autopilot.zip -d ~/.agents/autopilot
or
ln -s autopilot ~/.agents/autopilot

### 2. Link into the common folders
ln -s ~/.agents/autopilot/skills/develop          ~/.agents/skills/develop
ln -s ~/.agents/autopilot/skills/prepare-repo   ~/.agents/skills/prepare-repo
ln -s ~/.agents/autopilot/agents/diff-auditor.md ~/.agents/agents/diff-auditor.md

### 3. Link the common folders to various Coding Harnesses

#### Antigravity:
ln -s ~/.agents/skills/develop           ~/.gemini/config/skills/develop
ln -s ~/.agents/skills/prepare-repo    ~/.gemini/config/skills/prepare-repo
ln -s ~/.agents/agents/diff-auditor.md ~/.gemini/config/agents/diff-auditor.md

#### Claude
ln -s ~/.agents/skills/develop           ~/.claude/skills/develop
ln -s ~/.agents/skills/prepare-repo    ~/.claude/skills/prepare-repo
ln -s ~/.agents/agents/diff-auditor.md ~/.claude/agents/diff-auditor.md

#### Codex
* Picks Skills from .agents
* but defines custom agents as standalone TOML files

```bash
cd ~/.agents/autopilot/agents
{
  printf '%s\n' 'name = "diff-auditor"' \
    'description = "Read-only audit of a git diff against plan.md."' \
    'sandbox_mode = "read-only"' \
    "developer_instructions = '''"
  awk 'n>=2; /^---$/{n++}' diff-auditor.md
  echo "'''"
} > diff-auditor.toml

mkdir -p ~/.codex/agents
ln -s ~/.agents/autopilot/agents/diff-auditor.toml ~/.codex/agents/diff-auditor.toml
```
