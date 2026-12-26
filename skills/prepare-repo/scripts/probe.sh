#!/usr/bin/env bash
# Read-only repository inventory. Usage: probe.sh [repo-path]
set -euo pipefail
[ "$#" -le 1 ] || { echo "Usage: probe.sh [repo-path]" >&2; exit 2; }
cd -- "${1:-.}" || exit 1
printf 'Repository: %s\n' "$PWD"

printf '\n## Git\n'
if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  default=$(git symbolic-ref -q --short refs/remotes/origin/HEAD 2>/dev/null || true)
  default=${default#origin/}
  if [ -z "$default" ]; then
    for b in main master develop; do
      if git show-ref --verify --quiet "refs/heads/$b"; then default=$b; break; fi
    done
  fi
  current=$(git branch --show-current 2>/dev/null || true)
  printf 'Default branch: %s\nCurrent branch: %s\n' "${default:-unknown}" "${current:-detached HEAD}"
  # fsmonitor is a repo-configurable command, so it is switched off here.
  git -c core.fsmonitor=false --no-optional-locks status --short |
    awk 'NR <= 20 { print "  " $0 } END { if (NR > 20) printf "  ... %d more changed paths\n", NR - 20 }'
else
  echo 'No Git worktree'
fi

printf '\n## Context, toolchains, manifests and runners\n'
# Walk once, skipping dependency, build and VCS directories. Never read .env secrets.
packages=()
details=()
while IFS= read -r -d '' path; do
  name=${path##*/}
  case "$path" in */.husky/_/*) continue ;; esac

  # Agent context files, with line counts to spot bloat.
  context=0
  case "$name" in AGENTS.md|CLAUDE.md|CLAUDE.local.md|CONTEXT.md|GEMINI.md|.cursorrules|.windsurfrules) context=1 ;; esac
  case "$path" in */.github/copilot-instructions.md|*/.github/instructions/*.md|*/.cursor/rules/*.md|*/.cursor/rules/*.mdc) context=1 ;; esac
  if [ "$context" -eq 1 ]; then
    link=
    if [ -L "$path" ]; then link=" -> $(readlink "$path")"; fi
    if [ -f "$path" ]; then
      printf '  %s (%s lines)%s\n' "$path" "$(wc -l < "$path" | tr -d ' ')" "$link"
    else
      printf '  %s (broken link)%s\n' "$path" "$link"
    fi
    continue
  fi

  case "$name" in
    package.json) packages+=("$path") ;;
    pyproject.toml|Cargo.toml|Makefile|makefile|GNUmakefile|Justfile|justfile) details+=("$path") ;;
  esac
  case "$path" in
    */.github/workflows/*.yml|*/.github/workflows/*.yaml|*/docs/adr|*/.husky/*|*/.cargo/config|*/.cargo/config.toml|*/.config/nextest.toml)
      printf '  %s\n' "$path"
      continue
      ;;
  esac
  case "$name" in
    # Toolchain pins
    .tool-versions|.nvmrc|.node-version|.python-version|.ruby-version|.java-version|.swift-version|.xcode-version|\
    .terraform-version|.sdkmanrc|rust-toolchain|rust-toolchain.toml|global.json|mise.toml|.mise.toml|\
    package.json|package-lock.json|pnpm-lock.yaml|pnpm-workspace.yaml|yarn.lock|bun.lock|bun.lockb|tsconfig.json|\
    deno.json|turbo.json|nx.json|lerna.json|\
    pyproject.toml|uv.lock|poetry.lock|requirements*.txt|Pipfile|Pipfile.lock|setup.py|setup.cfg|manage.py|\
    Cargo.toml|Cargo.lock|rustfmt.toml|.rustfmt.toml|clippy.toml|.clippy.toml|\
    go.mod|go.sum|go.work|Gemfile|Gemfile.lock|composer.json|pubspec.yaml|mix.exs|*.csproj|*.fsproj|*.sln|*.slnx|\
    pom.xml|build.gradle|build.gradle.kts|settings.gradle|settings.gradle.kts|libs.versions.toml|gradlew|mvnw|\
    Package.swift|Package.resolved|Podfile|Podfile.lock|*.xcodeproj|*.xcworkspace|\
    Makefile|makefile|GNUmakefile|Justfile|justfile|Taskfile.yml|Taskfile.yaml|Rakefile|Fastfile|tox.ini|noxfile.py|\
    .pre-commit-config.yaml|lefthook.yml|lefthook.yaml|\
    compose*.yml|compose*.yaml|docker-compose*.yml|docker-compose*.yaml|Dockerfile|Dockerfile.*|Procfile|devcontainer.json|\
    .envrc|.env.example|.env.sample|.env.template)
      printf '  %s\n' "$path"
      ;;
  esac
done < <(find . \
  \( -type d \( -name .git -o -name node_modules -o -name .venv -o -name venv -o -name target \
     -o -name dist -o -name build -o -name .build -o -name DerivedData -o -name Pods -o -name Carthage \
     -o -name .next -o -name vendor -o -name __pycache__ -o -name .gradle -o -name .tox -o -name .terraform \) -prune \) \
  -o \( -type d \( -name '*.xcodeproj' -o -name '*.xcworkspace' \) -prune -print0 \) \
  -o \( -type d -path '*/docs/adr' -print0 \) \
  -o \( \( -type f -o -type l \) -print0 \) | LC_ALL=C sort -z)

printf '\n## Package scripts and package manager\n'
if [ "${#packages[@]}" -eq 0 ]; then
  echo '  No package.json found'
elif command -v python3 >/dev/null 2>&1; then
  # -I keeps the inspected repo off sys.path, so its json.py is never imported.
  python3 -I - "${packages[@]}" <<'PY'
import json
import sys

for path in sys.argv[1:]:
    try:
        with open(path, encoding='utf-8') as f:
            data = json.load(f)
        print(path)
        if 'packageManager' in data:
            print('  packageManager:', data['packageManager'])
        for key in ('workspaces', 'engines'):
            if key in data:
                print(f'  {key}:', json.dumps(data[key]))
        for name, command in (data.get('scripts') or {}).items():
            print(f'  {name}: {command}')
    except (OSError, ValueError, AttributeError, TypeError) as exc:
        print(f'  Could not parse {path}: {exc}')
PY
else
  echo '  python3 unavailable; inspect package.json scripts manually'
fi
printf '\n## pyproject tool sections, Rust workspaces, task targets\n'
# Files are read as text. "make -qp" is avoided: it runs $(shell ...) in the Makefile.
if [ "${#details[@]}" -gt 0 ]; then
  for path in "${details[@]}"; do
    [ -f "$path" ] || continue
    case "${path##*/}" in
      pyproject.toml)
        found=$(sed -nE 's/^\[\[?(tool\.[^]]+)\]\]?.*/\1/p' "$path" | LC_ALL=C sort -u | tr '\n' ' ')
        label='tool sections'
        ;;
      Cargo.toml)
        found=$(sed -nE 's/^\[(workspace[^]]*)\].*/\1/p' "$path" | tr '\n' ' ')
        label='workspace sections'
        ;;
      Makefile|makefile|GNUmakefile)
        found=$(awk '/^[A-Za-z0-9_][^:=#\t]*:([^=]|$)/ && !/^[^:]*::+=/ {
                       sub(/:.*/, ""); for (i = 1; i <= NF; i++) if (!seen[$i]++ && ++n <= 30) printf "%s ", $i }' "$path")
        label=targets
        ;;
      *)
        found=$(awk '/^@?[A-Za-z_][A-Za-z0-9_-]*[^:]*:([^=]|$)/ && !/^[^:]*:=/ {
                       r = $1; sub(/^@/, "", r); sub(/:.*/, "", r); if (!seen[r]++ && ++n <= 30) printf "%s ", r }' "$path")
        label=recipes
        ;;
    esac
    if [ -n "$found" ]; then printf '  %s %s: %s\n' "$path" "$label" "$found"; fi
  done
fi

printf '\nInspect the listed manifests and runners for exact commands before running them.\n'
