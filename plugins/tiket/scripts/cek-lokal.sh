#!/usr/bin/env bash
# Runs the project's local checks once per commit and records the result (ADR-0005).
# Usage, from the repository root:
#   bash cek-lokal.sh           run verifyCommand, then e2eCommand when the config sets it. When both pass on a
#                               clean working tree, record a pass for the current commit.
#   bash cek-lokal.sh --status  run nothing. Exit 0 when a pass is recorded for the current commit and the
#                               working tree is clean, 1 otherwise.
# The last line is always "CEK-LOKAL: PASS <commit>", "CEK-LOKAL: FAIL <reason>" or "CEK-LOKAL: NONE <reason>".
# The record lives inside the git folder, per worktree, so it is never committed.
set -uo pipefail

CFG=.github/jalankan-tiket.json
RECORD=$(git rev-parse --git-path jalankan-tiket/cek-lokal) || {
  echo "CEK-LOKAL: FAIL this folder is not a git repository"
  exit 1
}
HEAD_SHA=$(git rev-parse HEAD)
clean() { [ -z "$(git status --porcelain)" ]; }

if [ "${1:-}" = "--status" ]; then
  if [ ! -f "$RECORD" ]; then
    echo "CEK-LOKAL: NONE no pass is recorded in this worktree"
    exit 1
  fi
  if [ "$(cut -d' ' -f1 "$RECORD")" != "$HEAD_SHA" ]; then
    echo "CEK-LOKAL: NONE the recorded pass is for $(cut -d' ' -f1 "$RECORD"), not for $HEAD_SHA"
    exit 1
  fi
  if ! clean; then
    echo "CEK-LOKAL: NONE the working tree has uncommitted changes"
    exit 1
  fi
  echo "CEK-LOKAL: PASS $HEAD_SHA (recorded $(cut -d' ' -f2 "$RECORD"))"
  exit 0
fi

if [ ! -f "$CFG" ]; then
  echo "CEK-LOKAL: FAIL $CFG is missing"
  exit 1
fi
VERIFY=$(jq -r '.verifyCommand // empty' "$CFG")
E2E=$(jq -r '.e2eCommand // empty' "$CFG")
if [ -z "$VERIFY" ]; then
  echo "CEK-LOKAL: FAIL verifyCommand is not set in $CFG"
  exit 1
fi

rm -f "$RECORD"
echo "== verify: $VERIFY"
if ! bash -c "$VERIFY"; then
  echo "CEK-LOKAL: FAIL verify is red: $VERIFY"
  exit 1
fi
if [ -n "$E2E" ]; then
  echo "== e2e: $E2E"
  if ! bash -c "$E2E"; then
    echo "CEK-LOKAL: FAIL end-to-end tests are red: $E2E"
    exit 1
  fi
fi

if [ "$(git rev-parse HEAD)" != "$HEAD_SHA" ]; then
  echo "CEK-LOKAL: FAIL the commit changed while the checks ran; run them again"
  exit 1
fi
if ! clean; then
  echo "CEK-LOKAL: NONE both checks passed, but the working tree has uncommitted changes, so nothing was recorded. Commit, then run the checks again."
  exit 1
fi
mkdir -p "$(dirname "$RECORD")"
printf '%s %s\n' "$HEAD_SHA" "$(date -Iseconds)" >"$RECORD"
echo "CEK-LOKAL: PASS $HEAD_SHA"
