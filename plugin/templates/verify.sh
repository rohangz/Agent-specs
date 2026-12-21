#!/usr/bin/env bash
# perform-task verify script — per-repo plugin. Copy to <your-repo>/.claude/verify.sh,
# `chmod +x` it, and replace the TODO steps with this project's real checks.
#
# Contract (what /perform-task relies on):
#   - Run from the repo root, non-interactively. Never prompts.
#   - Exit 0  = the change is verified.  Non-zero = it isn't.
#   - Print each step's name before running it, so the failing step is obvious
#     in the log. perform-task saves all output to <change dir>/verify-<round>.log
#     and sends the tail of it to the engineer on failure.
#   - Save screenshots/recordings/reports only under $CAPTURE_DIR (outside the
#     repo). Never write into the repo; restore any device/env state you change.
#
# Environment provided by perform-task:
#   CHANGE_NAME   kebab-case change name
#   CAPTURE_DIR   out-of-repo dir for evidence (already created)
#   BASE_REF      the branch the change is diffed against (e.g. origin/main)

set -euo pipefail
CAPTURE_DIR="${CAPTURE_DIR:-$(mktemp -d)}"

step() { printf '\n==> %s\n' "$*"; }

step "build"
# TODO: e.g. ./gradlew assembleDebug  |  npm run build  |  go build ./...
echo "TODO: build command" >&2; exit 1

step "unit tests"
# TODO: e.g. ./gradlew test  |  npm test  |  pytest -q

step "integration / e2e / device checks (optional)"
# TODO: e.g. ./gradlew connectedDebugAndroidTest  |  npx playwright test
#       Save screenshots/videos to "$CAPTURE_DIR".

step "done"
echo "verify: PASS"
