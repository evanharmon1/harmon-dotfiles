# Keeping a Mac up to date

`updateMac.sh` is the one command that brings a Mac current: dotfiles, app
settings, Mac App Store apps, Homebrew packages and pipx tools. It is a
chezmoi-managed dotfile (`dot_local/bin/executable_updateMac.sh`, deployed to
`~/.local/bin/updateMac.sh` on macOS only), so it is on `PATH` after
`chezmoi apply`.

It came from the retired harmon-ops repository. What changed in the move is
listed under [Differences from the harmon-ops version](#differences-from-the-harmon-ops-version).

## Running it

- From a shell: `updateMac.sh`.
- From Raycast: add `~/.local/bin` under Settings → Extensions → Script
  Commands → Add Directories. The script carries the Raycast script-command
  header, so it then appears as **updateMac.sh** and shows its full output.

Do not run it with `sudo`; Homebrew refuses to run as root. The script keeps
the Mac awake for its own duration, so it needs no `caffeinate` wrapper.
`DEBUG=1 updateMac.sh` traces every command except the ones that handle the
Pushover credentials.

Nothing schedules it. Run it when you want it.

## What a run does

Every step is attempted even when an earlier one fails. The failures are
collected and reported together at the end.

| Step | What runs | If it fails |
| --- | --- | --- |
| Dotfiles | `chezmoi git -- pull --autostash --rebase`, then `chezmoi re-add` of the files edited on this Mac, then `chezmoi apply` | the run fails |
| App settings | `mackup backup --force` (copies settings to iCloud; often 15 minutes or more) | the run fails |
| Mac App Store | `mas upgrade` | warning only |
| Homebrew | `brew update`, `brew upgrade --formula`, `brew upgrade --cask`, `brew cleanup`, `brew bundle dump --force --file=~/Brewfile` | the run fails, except the cask upgrade, which only warns |
| Python tools | `pipx upgrade-all` | the run fails |

`mas upgrade` and cask upgrades only warn because they fail routinely for
reasons outside the machine (a changed upstream checksum, an app that updates
itself). Counting them would make almost every run a failure and hide the real
ones.

chezmoi, mackup, mas and pipx are each skipped with a warning when they are
not installed, and notifications are skipped silently. Only Homebrew is
assumed.

### The dotfile sync

The order is deliberate. `re-add` runs before `apply`, so an edit made
directly to a managed plain file is captured into this repository before
`apply` could overwrite it. With `autoCommit` and `autoPush` set in
`chezmoi.toml`, that capture is also committed and pushed.

Only files edited on this Mac are re-added, and they are named one by one.
A bare `chezmoi re-add` copies every live file that differs from the source
back into it. Straight after a pull, that includes every file a merged change
just updated, so the Mac's old copy would replace the new one in the
repository and be pushed. The script asks `chezmoi status` which files changed
since chezmoi last wrote them, and re-adds those alone.

A file edited on this Mac and also changed in the repository since the last
run is still re-added: this Mac's copy wins, and the repository's change to
that one file is overwritten. `~/Brewfile` is the usual case, because every
run rewrites it.

Five guards keep the sync from doing damage or passing quietly:

- **A dirty source tree skips `re-add` and `apply`.** chezmoi's auto-commit
  stages the whole source tree, so an unrelated uncommitted change in the
  clone would be swept into the dotfile commit. The run reports this as a
  failure. Commit or stash the change and run again.
- **If `chezmoi status` fails, nothing is re-added or applied.** Without it
  the script cannot tell an edit made here from an update waiting to be
  applied.
- **If local edits were not captured, the Brewfile is not dumped.** That
  covers the two cases above and a failed `re-add`. The dump would overwrite
  an edit to `~/Brewfile` that is in no commit yet.
- **Unpushed commits in the source clone are a failure.** If a push fails,
  chezmoi keeps the commit locally and no later run retries it. The run says
  how many commits are waiting. Push them from the clone.
- **Drift left after the sync is a failure.** If `chezmoi status` still lists
  files after `apply`, something did not deploy. The usual cause is a
  hand-edited template: `re-add` cannot capture those, so edit them at the
  source with `chezmoi edit <file>`. Review with `chezmoi diff`. Scripts are
  not counted: one that runs on every apply is always listed as pending. A
  drift check that cannot run at all is a failure too.

### The Brewfile

`brew bundle dump` rewrites `~/Brewfile` with what is installed. That file is
chezmoi-managed (`private_Brewfile`), so the next run's `re-add` carries the
new list into this repository.

There is one `private_Brewfile` for every machine. If two Macs both run this
script against the same repository, each run replaces the repository's copy
with that Mac's list. Neither Mac's own `~/Brewfile` is lost, but the
repository holds whichever ran last.

## Checking the last run

Every run is logged under `~/.log/updateMac/`:

- `status.txt` holds the last result: `SUCCESS`, or `FAILED` with the steps
  that failed, plus the date, the elapsed time and the log path.
- `latest.log` points at the newest run's full output.
- One file per run; the 30 newest are kept.

```sh
cat ~/.log/updateMac/status.txt
tail -f ~/.log/updateMac/latest.log
```

A failed run exits 1.

## Notifications

With `terminal-notifier` installed, each stage posts a macOS notification.

[Pushover](https://pushover.net/) pushes are optional. Set `PUSHOVER_TOKEN`
and `PUSHOVER_USER` in the environment, or in `~/.config/updateMac/env`. That
file is per-machine, is not managed by this repository, and is sourced as
shell, so it can read the values from 1Password rather than holding them:

```sh
PUSHOVER_TOKEN=$(op read "op://<vault>/<item>/credential" --no-newline)
PUSHOVER_USER=$(op read "op://<vault>/<item>/credential" --no-newline)
```

Without both values the run skips Pushover and says nothing about it. A
failed run is pushed at high priority. Each push gives up after 15 seconds, so
an unreachable service cannot stall the run. `UPDATE_MAC_ENV` names a
different file.

## Differences from the harmon-ops version

- **It no longer needs a harmon-ops checkout.** The notification helpers and
  the pipx step are part of the one script.
- **It no longer copies the Brewfile into `machines/<host>/` or appends new
  packages to `BrewfileSuperset`.** `~/Brewfile` under chezmoi is the record.
- **Pushover credentials come from `~/.config/updateMac/env`**, not from a
  `.env` beside the script, and reach `curl` on stdin instead of as arguments.
- **`re-add` names the files edited on this Mac** instead of running bare.
  Run bare after a pull, as it was, it put this Mac's old copy of any file a
  merged change had just updated back into the repository.
- **The drift check ignores scripts.** It used to count the script that runs
  on every apply, so every run on a Mac with that script reported `FAILED`.
- **Notifications carry no icon.** The icon files stayed behind.
- **The mackup heartbeat stops with the backup.** Its pending `sleep` used to
  outlive the step.
- **The run is one parsed function.** `chezmoi apply` can now replace the
  script while it runs, and bash would otherwise read the rest of the run from
  the new file.

## Tests

`task test:update-mac`, part of `task verify`, runs the script against a
throwaway `HOME` with every tool stubbed. It covers step order, which failures
fail the run, which files are re-added, the sync guards, a killed run,
missing tools,
Pushover, log pruning, and
the script being replaced mid-run.
