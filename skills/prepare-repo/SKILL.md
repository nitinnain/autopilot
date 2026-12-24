---
name: prepare-repo
description: Inspects a codebase to create, audit, or update AGENTS.md (and an optional CONTEXT.md if needed).
---
# Prepare Repo

Produce the smallest set of files an agent needs.
Add verified commands and non-obvious codebase specific facts that a quick manifest read wouldn't reveal.

1. Probe. Run `bash ./scripts/probe.sh` (read-only), then read the manfiests and runners it finds (including those in subfolders) for exact commands and quirks (watch-mode defaults, non-default package manager, required codegen, generated dirs)
2. Ask, unless an existing context file already answers it, whether features use sequential `F<NNN>` IDs or issue-tracker IDs, and whether a board (Jira, Linear...) is in use (record the board and it's columns if it is).
3. If AGENTS.md, CLAUDE.md, CONTEXT.md exist audit it instead of overwriting. Propose removing stale paths and commands, moves mechanical style rules to a linter or CI, cuts generic advice and duplicates, and adds missing essentials.
  Add `@AGENTS.md` to `CLAUDE.md` if it has none. If there's only CLAUDE.md, propose moving its tool-neutral facts to a new AGENTS.md.
4. Otherwise write AGENTS.md (~20-60 lines) in the shape of ./references/agents-template.md
5. CONTEXT.md is optional, create it from ./references/context-template.md only if running or testing needs local services/env/simulators, or the repo has non-obvious module boundaries or schema workflows that would push AGENTS.md past ~50 lines. Don't repeat anything already in AGENTS.md
6. Verify that every path you wrote exists. Run the commands that are safe locally (lint, typecheck, focused test, build); don't run ones that install, deploy, migrate or need services you don't have. Report what was created or pruned and any command you couldn't infer.
