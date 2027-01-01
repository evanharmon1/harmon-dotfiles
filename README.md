# Harmon Dotfiles

My dotfiles (.zshrc, .gitconfig, terminal config, ghostty, starship, etc.) managed with Chezmoi

[Harmon Dotfiles](https://github.com/evanharmon1/harmon-dotfiles)

Author: Evan Harmon

[![Build & Validate](https://github.com/evanharmon1/harmon-dotfiles/actions/workflows/build.yml/badge.svg)](https://github.com/evanharmon1/harmon-dotfiles/actions/workflows/build.yml)
[![Latest Release](https://img.shields.io/github/v/release/evanharmon1/harmon-dotfiles?sort=semver)](https://github.com/evanharmon1/harmon-dotfiles/releases)
[![Renovate](https://img.shields.io/badge/maintained%20with-renovate-blue?logo=renovatebot)](https://github.com/apps/renovate)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](./LICENSE)
[![Copier](https://img.shields.io/endpoint?url=https://raw.githubusercontent.com/copier-org/copier/master/img/badge/badge-grayscale-inverted-border-orange.json)](https://github.com/copier-org/copier)
[![Known Vulnerabilities](https://snyk.io/test/github/evanharmon1/harmon-dotfiles/badge.svg?style=flat-square)](https://snyk.io/test/github/evanharmon1/harmon-dotfiles)

## Part of harmon-platform

This repo is part of **harmon-platform** — my custom development platform with machine configuration, DevOps systems, homelab infrastructure, and automation repos that work together to help me develop software and manage my homelab.

| Repo | What it is |
| --- | --- |
| [harmon-init](https://github.com/evanharmon1/harmon-init) | Copier template that bootstraps & standardizes new repos (CI/CD, devcontainers, AI steering, tooling). |
| [harmon-devkit](https://github.com/evanharmon1/harmon-devkit) | Reusable boilerplates & code templates, standalone scripts, and AI assets (skills, prompts, agents). |
| [**harmon-dotfiles**](https://github.com/evanharmon1/harmon-dotfiles) **(this repo)** | Shell & app dotfiles, managed declaratively with chezmoi. |
| [harmon-infra](https://github.com/harmonops/harmon-infra) | Homelab infrastructure as code — Terraform, Ansible, and Docker Compose services. |

## Setup & Installation

### Requirements

- [Homebrew](https://brew.sh/)
- [chezmoi](https://www.chezmoi.io/) (applies the dotfiles to your home directory)
- [go-task](https://taskfile.dev/) (task runner)
- Python 3 (`python3` on PATH) is a hard prerequisite for
  `private_dot_claude/hooks/executable_git-merge-guard.py` (the guard this
  repo registers). If Python is unavailable or the guard crashes, its registered invocation asks with the generic message
  `git-merge-guard failed to run`.
- [uv](https://docs.astral.sh/uv/) (runs the pinned Semgrep CE baseline)

### Usage

```bash
task bootstrap   # one-time machine setup (Homebrew)
task install     # .Brewfile deps + lefthook git hooks
task verify      # confirm everything passes
```

Or open the repo in the devcontainer (VS Code "Reopen in Container", or a
[Coder](https://coder.com) workspace).

New here? Start with [docs/guides/onboarding.md](docs/guides/onboarding.md) and the
post-generation [docs/CHECKLIST.md](docs/CHECKLIST.md).

## Project Structure

```text
.
├── .claude/             # Claude Code settings + skills
├── .github/             # Workflows, templates, CODEOWNERS, branch ruleset
├── docs/                # Documentation (see docs/index.md)
├── scripts/             # Repo utility scripts (hygiene, status, summaries)
├── specs/               # Specifications
├── tests/               # Tests
├── AGENTS.md            # AI agent guidance (CLAUDE.md/GEMINI.md symlink here)
├── DESIGN.md            # Design / UX intent (AI-facing)
├── Taskfile.yml         # Task runner — single source of truth for commands
├── lefthook.yml         # Git hooks (delegate to Taskfile tasks)
└── todo.md              # Scratch todos (gitignored)
```

## Commands

`task` (or `task menu`) shows the interactive picker. Key targets:

| Command | What it does |
|---|---|
| `task check` | Fast gate: all linters, in parallel |
| `task verify` | Definition-of-done gate: check + validate + tests |
| `task fix` | Auto-format, then lint |
| `task test` | Run tests (see [docs/architecture/tests.md](docs/architecture/tests.md)) |
| `task security` | Free local baseline: Semgrep CE + gitleaks + dependency audit |
| `task security:sast` / `security:sca` | Semgrep CE / package-manager dependency audit |
| `task security:sast:snyk` / `security:sca:snyk` | Optional Snyk second-opinion scans (manual or explicitly scheduled) |
| `task challenge` / `task review` | Codex second-model reviews: adversarial / verification checkpoint (advisory, local-only) |
| `task codex:gate:enable` | Automatic Claude → Codex stop-gate for this repo + machine (also `:disable` / `:status`) |
| `task release:patch` | Tag + GitHub release (also `:minor` / `:major`) |
| `task status` | Project status dashboard (also `status:git`/`:gh`/`:creds`/`:code`/`:env`) |
| `task status:creds` | Credential logins (gh, Codex, Claude Code) + the gh token's scopes — local probes plus one bounded 3s scope check (`STATUS_NO_NETWORK=1` skips it); also run at session start |
| `task status:setup` | Setup audit: local credentials, GitHub config, toolchain, devcontainer, dev env |

## Mac disk cleanup

`disk-cleanup.sh` is deployed to `~/.local/bin` on macOS, so it runs from any
directory. In this repo, use `task clean:disk*`. Each level includes the ones
before it:

| Level | Task | What it clears | Asks? |
| --- | --- | --- | --- |
| report | `task clean:disk:report` | Nothing. It sizes the usual space hogs. | no |
| 1 | `task clean:disk` | Garbage: each tool's own garbage collection | no, safe unattended |
| 2 | `task clean:disk:2` | Caches that rebuild themselves | no |
| 3 | `task clean:disk:3` | Larger re-downloads, unused images and tools | no |
| 4 | `task clean:disk:4` | Stopped Docker containers, Time Machine local snapshots, old simulator runtimes, Overcast partial downloads | yes, per step (`-- --yes` skips) |

It never touches:

- Docker volumes or running containers
- macOS update snapshots
- model stores
- agent session history
- conda envs or uv Pythons
- device backups
- downloaded episodes
- `~/Downloads` or the Trash

It never uses `sudo`. See [docs/guides/disk-cleanup.md](docs/guides/disk-cleanup.md).

## Mac updates and new-Mac setup

`updateMac.sh` is deployed to `~/.local/bin` on macOS. One run syncs these
dotfiles (`chezmoi` pull, re-add, apply), backs up app settings with `mackup`,
and upgrades Mac App Store apps, Homebrew packages and pipx tools. It logs
every run under `~/.log/updateMac/` and exits 1 when a step that means real
breakage fails. See [docs/guides/update-mac.md](docs/guides/update-mac.md).

[docs/guides/new-mac.md](docs/guides/new-mac.md) is the checklist for setting
up a new Mac, from a fresh macOS install to a working machine.

Three small utilities are deployed beside it: `check_for_pattern.sh` (find
file names matching a pattern; exits 1 on a match), and on macOS
`getSystemInfo.sh` (network, kernel, hardware and OS details) and
`move_line_to_bottom.sh` (move one line of a file to its end).

## Testing

See [docs/architecture/tests.md](docs/architecture/tests.md). Tests live in `tests/`; CI runs the
same `task` targets as local hooks.

## CI/CD

| Workflow | Purpose |
|---|---|
| `build.yml` | check, repo-guards, security → aggregate `verify` gate |
| `claude-plan/implement/review.yml` | Mention-only: an `@claude` mention naming `plan`/`implement`/`review` from an authorized sender; each run holds `claim:claude`, except a review of a target that is already claimed |
| `release.yml` | release-please maintains a release PR; merging it cuts the release |

Branch protection: `main` requires a PR with code-owner approval and the
`verify` + `security` checks (importable ruleset in `.github/`; see
[docs/architecture/branch-protection.md](docs/architecture/branch-protection.md)).
**Releases are intentional** — release-please keeps a rolling release PR from
conventional commits; merging it cuts the tag, GitHub release, and CHANGELOG.
Nothing auto-releases on a normal merge. `task release:*` stays as a manual
override.

## License

See [LICENSE](LICENSE).
