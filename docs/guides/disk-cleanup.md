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

Pass flags after `--`. For example, `task clean:disk:3 -- --dry-run` prints every
step without running it. From a shell, use `disk-cleanup.sh --level 2 --dry-run`
or `disk-cleanup.sh --report`.

## Levels

Levels are cumulative.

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
   packages, which envs may link to); Cargo crate archives and sources; all Docker build cache;
   and the macOS caches: Xcode DerivedData, Simulator caches, the Quick Look
   thumbnail cache, iOS/iPadOS firmware downloads, VS Code and Notion updater
   payloads, and `~/Library/Logs` files older than 30 days.
3. **Larger re-downloads.** Removes Docker images that no container uses, the
   Go module cache, Xcode device support files (rebuilt when a device
   connects), and the Arc, Dia, Chrome, Firefox and Steam caches. It also makes
   two small installed-state changes: `brew autoremove` (unused dependencies)
   and `mise prune --tools` (tool versions no config selects).

## What it never does

The script never touches Docker containers or volumes, git checkouts, AI
agent session history (Codex and Claude Code), model stores (Ollama, LM Studio,
Hugging Face), uv-managed Pythons, conda envs, iOS device backups, Time Machine
local snapshots, `~/Downloads`, the Trash, or system-managed caches.
`--report` sizes many of these so you can decide about them yourself.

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
report and guard against a fake `$HOME` with every tool stubbed.
