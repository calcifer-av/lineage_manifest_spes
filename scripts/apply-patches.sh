#!/bin/bash
# Apply patches/series to a synced tree; safe to run again (already-applied patches are skipped).
# A `repo sync` resets the patched projects, so build.sh runs this before every build.
set -euo pipefail
TOP=${TOP:-$HOME/lineage24}; HERE=$(cd "$(dirname "$0")/.." && pwd)
grep -vE '^\s*(#|$)' "$HERE/patches/series" | while read -r path patch; do
  p=$HERE/patches/$patch
  if git -C "$TOP/$path" apply --reverse --check "$p" 2>/dev/null; then echo "already applied: $patch"
  elif git -C "$TOP/$path" apply --check "$p"; then git -C "$TOP/$path" apply "$p"; echo "applied: $patch"
  else echo "does not apply: $patch (in $path)" >&2; exit 1; fi
done
