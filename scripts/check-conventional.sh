#!/bin/sh
# Validate a commit / PR title against Conventional Commits.
# Usage: check-conventional.sh "feat: bump duckdb to 1.5.4"
# Used by .githooks/commit-msg and the PR-title CI workflow (single source).
set -eu

title="$*"
pattern='^(feat|fix|refactor|docs|test|ci|chore|perf|build|revert)(\([a-z0-9][a-z0-9 _./-]*\))?!?: .+'
revert_pattern='^Revert ".+"$'

if printf '%s' "$title" | grep -Eq "$pattern" || printf '%s' "$title" | grep -Eq "$revert_pattern"; then
    exit 0
fi

cat >&2 <<EOF
ERROR: title does not follow Conventional Commits: $title

Expected format: <type>(<optional scope>)!?: <description>
Types:         feat fix refactor docs test ci chore perf build revert
Examples:
  feat: bump duckdb to 1.5.4
  fix: don't override duckdb defaults
  perf(chess): static pre-compile regexes
EOF
exit 1
