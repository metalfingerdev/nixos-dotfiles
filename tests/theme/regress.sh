#!/usr/bin/env bash
# The filters must render exactly what they rendered at <ref> when no theme tweaks them (docs/adr/0003).
# Run from the repo: tests/theme/regress.sh [<ref>, default HEAD]. Exits non-zero and shows the diff if not.
set -euo pipefail
ref=${1:-HEAD}
tmp=$(mktemp -d)
cleanup() { git worktree remove --force "$tmp/old" > /dev/null 2>&1 || true; }
trap cleanup EXIT
git worktree add --detach "$tmp/old" "$ref" > /dev/null 2>&1
tests/theme/render.sh "$tmp/before" "$tmp/old"
tests/theme/render.sh "$tmp/after" .
diff -r "$tmp/before" "$tmp/after" && echo "filters: identical to $ref with no tweaks"
