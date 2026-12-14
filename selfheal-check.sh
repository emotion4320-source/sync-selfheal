#!/usr/bin/env bash
# selfheal-check.sh — restore systemd units wiped by a VM replacement.
# Healthy: exit 0 silently. Restored or failed: print one line.
set -u

UNIT_DIR="${UNIT_DIR:-/etc/systemd/system}"
BACKUP_DIR="${BACKUP_DIR:-$HOME/sync-selfheal/systemd}"
UNITS="sync-selfheal.service sync-selfheal.timer"

missing=0
for u in $UNITS; do
  [ -f "$UNIT_DIR/$u" ] || missing=1
done
systemctl is-enabled sync-selfheal.timer >/dev/null 2>&1 || missing=1

[ "$missing" -eq 0 ] && exit 0

for u in $UNITS; do
  sudo cp "$BACKUP_DIR/$u" "$UNIT_DIR/$u" || { echo "selfheal: copy $u failed"; exit 1; }
done
sudo systemctl daemon-reload
sudo systemctl enable --now sync-selfheal.timer >/dev/null 2>&1 \
  && echo "selfheal: units restored and timer enabled" \
  || { echo "selfheal: enable failed"; exit 1; }
