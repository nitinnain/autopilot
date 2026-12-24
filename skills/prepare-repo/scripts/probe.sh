#!/usr/bin/env bash
# Read only repo probe for preparing a repository. Usage probe.sh [repo-path]  (default is cwd)
set -euo pipefail
shopt -s nullglob


# Git


# Agent context files (with line counts to check bloat)

  # check nested AGENTS.md (and other context files?)


# Toolchain pins
found .tool-versions .nvmrc .node-version .python-versoin rust-toolchain* global.json


# Manifests & lockfiles
found package.json uv.lock requirements.txt build.gradle  #...
# *xcodeproj *csproj ...


# Manifests in subfolders (monorepos)


# Task runners, hooks


# Local services & envs


# package.json details


# pyproject tool sections


# Rust tools


# Make

