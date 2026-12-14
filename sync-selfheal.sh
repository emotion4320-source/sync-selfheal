#!/usr/bin/env bash
# sync-selfheal.sh — one-shot rsync sync with SHA-256 spot checks.
# Add-only: never deletes, never overwrites newer destination files.
set -u

SRC_DIR="${SRC_DIR:-$HOME/sync-src/}"
DST_DIR="${DST_DIR:-$HOME/sync-dst/}"
LEDGER="${LEDGER:-$HOME/.local/state/sync-selfheal/ledger.log}"
SSH_CMD="${SSH_CMD:-ssh}"

mkdir -p "$(dirname "$LEDGER")"
ts="$(date '+%Y-%m-%d %H:%M:%S %Z')"
fail=0

rsync -az --update -e "$SSH_CMD" "$SRC_DIR" "$DST_DIR" || fail=1

# Spot-check: hash up to 5 recently modified source files and compare.
checked=0
mismatch=0
while IFS= read -r f; do
  rel="${f#"$SRC_DIR"}"
  [ -f "$DST_DIR$rel" ] || continue
  a="$(sha256sum "$f" | cut -d' ' -f1)"
  b="$(sha256sum "$DST_DIR$rel" | cut -d' ' -f1)"
  checked=$((checked + 1))
  [ "$a" = "$b" ] || mismatch=$((mismatch + 1))
done <<EOF
$(find "$SRC_DIR" -type f -mmin -1440 2>/dev/null | head -5)
EOF

echo "$ts rsync_fail=$fail sha_checked=$checked sha_mismatch=$mismatch" >> "$LEDGER"
[ "$fail" -eq 0 ] && [ "$mismatch" -eq 0 ]
