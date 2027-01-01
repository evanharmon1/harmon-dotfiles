# Guides

Calm, repeatable how-tos read *in advance* (the crisis counterpart is
[runbooks/](../runbooks/index.md)).

- [onboarding.md](onboarding.md) — get a new dev or agent productive: setup,
  where things live, the dev loop. The human entry procedure.
- [deploying.md](deploying.md) — how to cut/promote a release (the calm
  procedure); cross-links a rollback runbook for when it goes wrong.
- [troubleshooting.md](troubleshooting.md) — symptom → cause → fix for **dev**
  problems (broken build, failing local setup). Distinct from runbooks, which
  cover prod incidents.
- [devflow.md](devflow.md) — the `rigor`/`strategy` execution-policy model
  behind `.devflow.toml`: what each axis means, how they resolve and
  conflict, role-tier overrides, budgets, reviewer selection, registry
  ownership boundaries, and the natural-language interface.
- [codex-review.md](codex-review.md) — second-model review via the OpenAI
  Codex CLI: `task challenge` / `task review`, the automatic Claude → Codex
  stop-gate toggle, and where the finding-adjudication protocol lives.
- [worktrees.md](worktrees.md) — when a piece of work earns its own git
  worktree (the three-question rule: commits, repo tooling, durability) and
  the one sanctioned way to create and remove one (`task worktree:new` /
  `task worktree:rm`), including how it pairs with Herdr.
- [herdr.md](herdr.md) — using Herdr for real work: workspaces, tabs, panes,
  agents and sessions and how they relate; everyday workflows; worktrees;
  fanning out many worker sessions from one orchestrator (subagents vs pane
  workers, lifecycle, cleanup); and running several harnesses — Claude Code,
  Codex, Antigravity, OpenCode — side by side on their own subscriptions.
- [disk-cleanup.md](disk-cleanup.md) — reclaiming Mac disk space with
  `task clean:disk` (levels 1–3) and `task clean:disk:report`: what each level
  clears, what is never touched, and how the steps guard themselves.
- [update-mac.md](update-mac.md) — keeping a Mac current with `updateMac.sh`:
  what a run does, which failures fail it, where the logs are, and optional
  Pushover notifications.
- [new-mac.md](new-mac.md) — the checklist for a new Mac, from a fresh macOS
  install through Homebrew, these dotfiles and packages to the settings that
  have to be set by hand.

TODO: add more guides, e.g. "local development setup", "add a feature", "how X works".
