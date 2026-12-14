# sync-selfheal

Self-healing systemd timer toolkit for reliable rsync file synchronization.

Long-running sync jobs often fail for boring reasons: the scheduler worker
never starts, a VM restart wipes `/etc/systemd/system` units, or a job's
time budget is consumed by startup overhead before the actual sync runs.
The sync itself usually takes seconds. This toolkit moves the work into a
plain script driven directly by a systemd timer, and adds a self-heal
check that restores missing units automatically.

## What it does

- `sync-selfheal.sh` — one-shot rsync sync with SHA-256 spot checks and a
  run ledger. Add-only: never deletes, never overwrites newer files.
- `selfheal-check.sh` — verifies the systemd service/timer units exist and
  are enabled; restores them from local copies when missing (for example
  after a VM replacement wipes `/etc`).
- Example systemd units under `systemd/`.

## Quick start

1. Copy `sync-selfheal.sh` somewhere stable and edit the source/destination
   variables at the top.
2. Install the units:

   ```sh
   sudo cp systemd/sync-selfheal.service systemd/sync-selfheal.timer /etc/systemd/system/
   sudo systemctl daemon-reload
   sudo systemctl enable --now sync-selfheal.timer
   ```

3. Keep copies of the units next to the script so `selfheal-check.sh` can
   restore them after a machine replacement. Run the check from any
   surviving scheduler (cron, a hook, or another timer) every few minutes.

## Design notes

- The script is the unit of work, not an agent or worker process. Startup
  overhead stays near zero, so a 5-second sync cannot time out at 300s.
- Verification is part of the run: exit codes plus SHA-256 spot checks are
  written to a ledger file every round.
- Failure is loud, success is quiet. The self-heal check exits silently
  when healthy and only reports when it had to restore something or failed.

## License

MIT
