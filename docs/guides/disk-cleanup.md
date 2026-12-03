# Mac disk cleanup

`disk-cleanup.sh` reclaims space from developer and app caches on macOS. It is
a chezmoi-managed dotfile (`dot_local/bin/executable_disk-cleanup.sh`, deployed
to `~/.local/bin/disk-cleanup.sh` on macOS only), so it works from any shell
after `chezmoi apply`, and the repo's Taskfile runs the checked-out copy:

| Task | What it does |
| --- | --- |
| `task clean:disk:report` | Sizes common space hogs and names the level that clears each one. Changes nothing. |
| `task clean:disk` | Level 1: garbage only. Safe to run at any time. |
| `task clean:disk:2` | Level 2: level 1, plus caches that rebuild themselves. |
| `task clean:disk:3` | Level 3: level 2, plus larger re-downloads and small installed-state changes. |
| `task clean:disk:4` | Level 4: level 3, then asks before each of four larger deletions. |

Pass flags after `--`. For example, `task clean:disk:3 -- --dry-run` prints every
step without running it. From a shell, use `disk-cleanup.sh --level 2 --dry-run`
or `disk-cleanup.sh --report`.

The deployed copy is on `PATH`, so `disk-cleanup.sh` runs from any directory.
A `task -g` entry point waits on a home-directory Taskfile (issue #87).

## Levels

Levels are cumulative. Levels 1 to 3 never prompt, so `task clean:disk` is safe
to run unattended. Only level 4 asks anything.

1. **Garbage only (the default).** Removes data that nothing references,
   mostly through each tool's own garbage-collection command: `brew cleanup`
   (without its autoremove), `uv cache prune`, `pnpm store prune`,
   `npm cache verify`, `mise cache prune`, and `conda clean --tarballs
   --logfiles`. It also removes dangling Docker images, Docker build cache
   unused for 30 days, simulators whose runtime is gone, and agent
   `*-verify-tmp*` scratch directories in `~/.cache` older than 7 days.
2. **Rebuildable caches.** Clears download and build caches outright, so the
   next install or build fetches or rebuilds what it needs. That covers the
   whole Homebrew, uv, npm/npx (except dirs in use), pnpm metadata, pip,
   virtualenv, mise and Go build caches, and the conda index cache (never
   packages, which envs may link to); Cargo crate archives and sources; the
   Gradle cache (`~/.gradle/caches`, skipped while any Gradle build or daemon
   runs); all
   Docker build cache;
   and the macOS caches: Xcode DerivedData, Simulator caches, the Quick Look
   thumbnail cache, iOS/iPadOS firmware downloads, VS Code and Notion updater
   payloads, and `~/Library/Logs` files older than 30 days.
3. **Larger re-downloads.** Removes Docker images that no container uses, the
   Go module cache, Xcode device support files (rebuilt when a device
   connects), and the Arc, Dia, Chrome, Firefox and Steam caches. It also makes
   two small installed-state changes: `brew autoremove` (unused dependencies)
   and `mise prune --tools` (tool versions no config selects).
4. **Interactive.** Runs levels 1 to 3 without asking, then goes through four
   larger deletions one at a time. Each step lists what it found, prints a
   one-line caveat saying what is lost and what it costs to get back, and
   asks `Proceed? [y/N]`. Anything but a yes skips the step. A step guarded by
   a running app (Overcast, Xcode or Simulator) checks again after the yes,
   because the prompt can wait indefinitely.

   | Step | What it deletes | Cost to get it back |
   | --- | --- | --- |
   | Docker containers | Stopped (exited or dead) containers, by the IDs it listed, then the images no container uses any more. Never with `-f`, never volumes. | Anything written inside them is gone. A devcontainer is recreated, and its setup re-runs, on next open. |
   | Time Machine | Local snapshots named `com.apple.TimeMachine.<date>.local`, one `tmutil deletelocalsnapshots <date>` each, without `sudo`. | Files deleted since a snapshot can no longer be restored from this Mac. Backups on a Time Machine disk are untouched. |
   | Simulator runtimes | Runtimes that `xcrun simctl runtime delete --notUsedSinceDays 90` selects. Its `--dry-run` list is shown first. | Simulators that use a deleted runtime, with their installed apps and data, become unavailable, and the next cleanup's level 1 deletes them. Xcode re-downloads a runtime (several GB) when needed. |
   | Overcast | Unfinished episode downloads older than 7 days, while Overcast is quit. | An episode re-downloads if you play it. Downloaded episodes and Overcast's database are kept. |

   `--yes` answers yes to every prompt. Level 4 never waits on a pipe: when
   stdin is not a terminal it refuses to start, and cleans nothing, unless
   `--yes` or `--dry-run` is given. A dry run lists each step's candidates and
   asks nothing.

## What it never does

At every level, the script never touches these:

- Docker volumes and running containers. Only level 4 removes containers, and
  only stopped ones that it listed and you confirmed.
- macOS update snapshots (`com.apple.os.update-*`). Level 4 deletes only
  snapshots that Time Machine named, by date.
- Git checkouts, AI agent session history (Codex and Claude Code), and model
  stores (Ollama, LM Studio, Hugging Face).
- uv-managed Pythons, conda envs and iOS device backups.
- Downloaded podcast episodes, `~/Downloads` and the Trash.
- System-managed caches.

It never uses `sudo`. `--report` sizes many of these so you can decide about
them yourself.

`docker system prune -a` from issue #139 is not used. Level 3's
`image prune --all` already covers the images, and level 4 covers stopped
containers, with a prompt.

A step is skipped rather than forced in these cases:

- Its tool is not installed.
- No Docker daemon is already running. The script never starts OrbStack,
  Colima or Docker Desktop.
- The app that owns the cache is running (for Xcode caches, `xcodebuild` too).
- The process list is not visible, for example inside an agent sandbox. The
  script then treats every app as running.

Removal is confined to paths at least two levels below `$HOME`, symlinks are
never followed, and a path whose parent resolves outside `$HOME` is skipped.
Every Docker call names the context it checked, and that context's own builder. The script refuses to run as root or on a system other
than macOS.

`task test:disk-cleanup`, part of `task verify`, exercises each level, dry run,
report and guard against a fake `$HOME` with every tool stubbed. Level 4 is
tested with `--yes`, without a terminal (it must refuse), and on a real
pseudo-terminal that answers each prompt. A sandbox without pseudo-terminals
skips that last case.
