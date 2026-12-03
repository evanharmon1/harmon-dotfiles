#!/usr/bin/env bash
# disk-cleanup.sh — reclaim disk space from developer and app caches on this Mac.
#
# Managed by chezmoi from harmon-dotfiles (dot_local/bin/executable_disk-cleanup.sh)
# and deployed to ~/.local/bin/disk-cleanup.sh. From the repo, run it through
# `task clean:disk` (level 1), `task clean:disk:2`, `task clean:disk:3`,
# `task clean:disk:4` or `task clean:disk:report`; pass extra flags after `--`
# (e.g. `-- --dry-run`).
#
# Levels are cumulative (level 2 also runs level 1's steps). Levels 1-3 never
# ask anything; only level 4 prompts:
#   1  Garbage only — the default, safe to run without thinking. Removes data
#      nothing references any more, mostly through each tool's own GC command:
#      old Homebrew versions, unreferenced uv/pnpm store entries, dangling
#      Docker images, build cache unused for 30 days, simulators for runtimes that are gone,
#      stale agent verify scratch dirs. Nothing you use gets slower.
#   2  Rebuildable caches. Wipes download and build caches outright; the next
#      install or build re-downloads or rebuilds what it needs (slower once,
#      needs network). Includes macOS caches: Xcode DerivedData, simulator
#      caches, Quick Look thumbnails, iOS firmware downloads, app updater
#      payloads, the Gradle cache, and log files older than 30 days.
#   3  Larger re-downloads and small installed-state changes: unused Docker
#      images, the Go module cache, unused Homebrew dependencies and mise tool
#      versions, Xcode device support files, browser and Steam caches.
#   4  Interactive: each step lists what it found, prints a one-line caveat
#      (what is lost, what it costs to get back) and asks before acting —
#      stopped Docker containers (listed by name; never volumes), Time Machine
#      local snapshots (only com.apple.TimeMachine.* ones, deleted by date),
#      simulator runtimes unused for 90 days, and Overcast's abandoned partial
#      downloads. `--yes` answers yes to every prompt. Without a terminal on
#      stdin, level 4 refuses to start unless --yes or --dry-run is given.
#
# Never touched at any level: Docker volumes and running containers, git
# checkouts, AI session history (~/.codex, ~/.claude), model stores (Ollama,
# LM Studio, Hugging Face), installed Python/Node toolchains and conda envs,
# iOS device backups, macOS update snapshots (com.apple.os.update-*),
# downloaded podcast episodes, ~/Downloads, the Trash, and system-managed
# caches. `--report` sizes many of these so you can decide for yourself.
#
# Every step is skipped, never forced, when its tool is missing, its Docker
# daemon is not already running (no VM is ever started), or the app that owns
# the cache is running. When the process list is not visible (e.g. inside a
# sandbox) every app counts as running, so app-guarded steps are skipped.
# Each removal is confined to paths at least two levels below $HOME.
# "~" in quoted strings below is display text, never a path to expand.
# shellcheck disable=SC2088
set -euo pipefail

PROG="${0##*/}"
LEVEL=1
DRY_RUN=0
REPORT=0
ASSUME_YES=0
LOG_AGE_DAYS=30
SCRATCH_AGE_DAYS=7
RUNTIME_UNUSED_DAYS=90
PARTIAL_AGE_DAYS=7

usage() {
    cat <<EOF
Usage: $PROG [--level 1|2|3|4] [--dry-run] [--yes] | --report

Reclaim disk space from developer and app caches (macOS).

  -1 ... -4, --level N   how far to go (default 1; levels are cumulative)
                         1 garbage only   2 + rebuildable caches
                         3 + larger re-downloads, unused images/deps/tools
                         4 + asks, step by step: stopped Docker containers,
                             Time Machine local snapshots, old simulator
                             runtimes, Overcast partial downloads
  -y, --yes              answer yes to every level-4 prompt
  -n, --dry-run          show what each step would do; change nothing
  -r, --report           size common space hogs and exit; change nothing
  -h, --help             show this help

Levels 1-3 never prompt. Level 4 needs a terminal (or --yes / --dry-run).
Never touches Docker volumes or running containers, AI session history, model
stores, installed toolchains, device backups, macOS update snapshots,
downloaded podcast episodes, ~/Downloads or the Trash.
EOF
}

die() {
    printf '%s: %s\n' "$PROG" "$*" >&2
    exit 2
}

while [ "$#" -gt 0 ]; do
    case "$1" in
    -1 | -2 | -3 | -4) LEVEL="${1#-}" ;;
    -l | --level)
        [ "$#" -ge 2 ] || die "$1 needs a value (1, 2, 3 or 4)"
        LEVEL="$2"
        shift
        ;;
    --level=*) LEVEL="${1#*=}" ;;
    -n | --dry-run) DRY_RUN=1 ;;
    -y | --yes) ASSUME_YES=1 ;;
    -r | --report) REPORT=1 ;;
    -h | --help)
        usage
        exit 0
        ;;
    *)
        usage >&2
        die "unknown argument: $1"
        ;;
    esac
    shift
done

case "$LEVEL" in
1 | 2 | 3 | 4) ;;
*) die "level must be 1, 2, 3 or 4 (got: $LEVEL)" ;;
esac
[ "$(uname -s)" = "Darwin" ] || die "this script is for macOS only"
[ "$(id -u)" -ne 0 ] || die "run as your own user, not root — it only cleans your own caches"
if [ -z "${HOME:-}" ] || [ "$HOME" = "/" ] || [ ! -d "$HOME" ]; then
    die "HOME is unset or unusable"
fi
# Level 4 asks before each step, so it must never sit waiting on a pipe, a
# cron job or an agent: refuse up front, before anything is cleaned.
if [ "$REPORT" -eq 0 ] && [ "$LEVEL" -ge 4 ] && [ "$DRY_RUN" -eq 0 ] &&
    [ "$ASSUME_YES" -eq 0 ] && [ ! -t 0 ]; then
    die "level 4 asks before each step, but stdin is not a terminal — run it in a terminal, or pass --yes (or --dry-run to preview)"
fi

# Run every tool from $HOME so none of them picks up a project's local config
# (a pnpm/yarn/npm/uv workspace) from the caller's working directory.
cd "$HOME"
PHYS_HOME="$(pwd -P)"

# brew cleanup must not uninstall anything below level 3 (newer Homebrew runs
# autoremove as part of cleanup), and must not update itself first.
export HOMEBREW_NO_AUTOREMOVE=1 HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_NO_ENV_HINTS=1

BREW_PREFIX="${HOMEBREW_PREFIX:-/opt/homebrew}"
CARGO_DIR="${CARGO_HOME:-$HOME/.cargo}"
GRADLE_DIR="${GRADLE_USER_HOME:-$HOME/.gradle}"
CACHES="$HOME/Library/Caches"
XCODE="$HOME/Library/Developer/Xcode"
SIMULATOR="$HOME/Library/Developer/CoreSimulator"

# ── helpers ─────────────────────────────────────────────────────────

note() { printf '    %s\n' "$*"; }

tildify() {
    case "$1" in
    "$HOME"/*) printf '~/%s' "${1#"$HOME"/}" ;;
    *) printf '%s' "$1" ;;
    esac
}

human_kb() {
    awk -v k="${1:-0}" 'BEGIN {
        split("KiB MiB GiB TiB", u, " "); i = 1
        while (k >= 1024 && i < 4) { k /= 1024; i++ }
        printf "%.1f %s", k, u[i]
    }'
}

free_kb() { df -Pk "$HOME" | awk 'NR == 2 { print $4 }'; }

# Total KiB used by the given paths (absent ones count as zero).
size_kb() {
    local total=0 path kb
    for path in "$@"; do
        [ -e "$path" ] || continue
        kb="$(du -sk "$path" 2>/dev/null | awk '{ print $1 }' || true)"
        total=$((total + ${kb:-0}))
    done
    printf '%s\n' "$total"
}

have() {
    if command -v "$1" >/dev/null 2>&1; then
        return 0
    fi
    note "skipped: $1 is not installed"
    return 1
}

with_timeout() {
    local secs="$1"
    shift
    if command -v timeout >/dev/null 2>&1; then
        timeout "$secs" "$@"
    else
        "$@"
    fi
}

# Set by run/remove_path when something goes wrong; read by step.
STEP_FAILED=0

# Run a command (stdin closed so nothing can sit on a prompt), indenting its
# output. A failure marks the step failed but never aborts the script.
run() {
    if [ "$DRY_RUN" -eq 1 ]; then
        note "would run: $*"
        return 0
    fi
    note "\$ $*"
    local rc=0
    "$@" </dev/null 2>&1 | sed 's/^/      /' || rc=$?
    if [ "$rc" -ne 0 ]; then
        note "command failed (exit $rc): $*"
        STEP_FAILED=1
    fi
    return 0
}

# Remove one cache path. Refuses anything not at least two levels below $HOME,
# anything with . or .. components, and symlinks (never followed).
# A symlinked ancestor (e.g. ~/.cargo -> elsewhere) must not carry a removal
# outside $HOME: true when <dir>'s physical path is strictly inside it.
physically_in_home() {
    local phys
    phys="$(cd -P -- "$1" 2>/dev/null && pwd -P)" || return 1
    case "$phys/" in
    "$PHYS_HOME"/?*/) return 0 ;;
    esac
    return 1
}

remove_path() {
    local path="$1" rel kb
    case "$path" in
    "$HOME"/?*) ;;
    *)
        note "refused: $path is not inside \$HOME"
        STEP_FAILED=1
        return 0
        ;;
    esac
    rel="${path#"$HOME"/}"
    case "/$rel/" in
    */../* | */./* | *//*)
        note "refused: $path is not a normalized path"
        STEP_FAILED=1
        return 0
        ;;
    esac
    case "$rel" in
    */?*) ;;
    *)
        note "refused: $path is too close to \$HOME"
        STEP_FAILED=1
        return 0
        ;;
    esac
    if [ -L "$path" ]; then
        note "skipped: $(tildify "$path") is a symlink"
        return 0
    fi
    [ -e "$path" ] || return 0
    if ! physically_in_home "${path%/*}"; then
        note "skipped: $(tildify "$path") resolves outside \$HOME (symlinked parent)"
        return 0
    fi
    kb="$(size_kb "$path")"
    if [ "$DRY_RUN" -eq 1 ]; then
        note "would remove $(tildify "$path") ($(human_kb "$kb"))"
        return 0
    fi
    note "removing $(tildify "$path") ($(human_kb "$kb"))"
    if ! rm -rf -- "$path"; then
        note "could not fully remove $(tildify "$path")"
        STEP_FAILED=1
    fi
    return 0
}

# Delete regular files older than <days> under <dir> (symlinks never followed).
remove_old_files() {
    local dir="$1" days="$2" count
    [ -d "$dir" ] || return 0
    if ! physically_in_home "$dir"; then
        note "skipped: $(tildify "$dir") resolves outside \$HOME (symlinked parent)"
        return 0
    fi
    count="$(find "$dir" -type f -mtime +"$days" 2>/dev/null | wc -l | tr -d ' ')"
    if [ "$DRY_RUN" -eq 1 ]; then
        note "would delete $count file(s) older than $days days in $(tildify "$dir")"
        return 0
    fi
    note "deleting $count file(s) older than $days days in $(tildify "$dir")"
    find "$dir" -type f -mtime +"$days" -delete 2>/dev/null || true
    # BSD find -delete can exit 0 after a refused unlink, so judge the result
    # by what is left rather than by find's exit status.
    count="$(find "$dir" -type f -mtime +"$days" 2>/dev/null | wc -l | tr -d ' ')"
    if [ "$count" -gt 0 ]; then
        note "$count file(s) in $(tildify "$dir") could not be deleted"
        STEP_FAILED=1
    fi
    return 0
}

# launchd (pid 1) is always running, so not seeing it means the process list
# is hidden (e.g. a sandbox). -a is required: macOS pgrep otherwise excludes
# its own ancestors, and launchd is everyone's ancestor.
process_list_visible() {
    command -v pgrep >/dev/null 2>&1 || return 1
    pgrep -a -x launchd >/dev/null 2>&1
}

# True when any named process is running — or when we cannot tell.
app_running() {
    local name
    process_list_visible || return 0
    for name in "$@"; do
        if pgrep -x "$name" >/dev/null 2>&1; then
            return 0
        fi
    done
    return 1
}

# guard_app <label> <process>... — succeeds when it is safe to clear the app's
# cache, otherwise says why the step is skipped.
guard_app() {
    local label="$1"
    shift
    if app_running "$@"; then
        note "skipped: $label is running (or the process list is not visible) — quit it and re-run"
        return 1
    fi
    return 0
}

# guard_cmdline <label> <substring>... — like guard_app, for processes that are
# only recognizable by their command line (e.g. a JVM running a Gradle build).
guard_cmdline() {
    local label="$1" pattern
    shift
    if process_list_visible; then
        for pattern in "$@"; do
            if pgrep -a -f "$pattern" >/dev/null 2>&1; then
                note "skipped: $label is running — stop it and re-run"
                return 1
            fi
        done
        return 0
    fi
    note "skipped: $label may be running (the process list is not visible)"
    return 1
}

# ask <caveat> — level 4's gate before a step acts: print what is lost and what
# it costs to get back, then succeed only on an explicit yes. A dry run never
# reads (it only previews), --yes never reads, and end of input counts as no.
# Only ever called from level-4 steps; main refuses level 4 without a terminal.
ask() {
    local answer=""
    note "caveat: $1"
    if [ "$DRY_RUN" -eq 1 ]; then
        note "(dry run: would ask before acting)"
        return 0
    fi
    if [ "$ASSUME_YES" -eq 1 ]; then
        note "--yes: proceeding"
        return 0
    fi
    printf '    Proceed? [y/N] '
    IFS= read -r answer || answer=""
    case "$answer" in
    y | Y | yes | YES | Yes) return 0 ;;
    esac
    note "skipped (answered no)"
    return 1
}

# A Docker daemon is "ready" only if the current context's socket already
# exists and answers: OrbStack, Colima and Docker Desktop are never started.
# The context is captured once and every Docker call names it (and its own
# builder), so neither a context switch mid-run nor BUILDX_BUILDER / `docker
# buildx use` can point a prune at another (possibly remote) daemon.
DOCKER_STATE=""
DOCKER_CTX=""
docker_ready() {
    local host sock
    if [ -z "$DOCKER_STATE" ]; then
        DOCKER_STATE="down"
        if command -v docker >/dev/null 2>&1; then
            DOCKER_CTX="$(docker context show 2>/dev/null || true)"
            host=""
            if [ -n "$DOCKER_CTX" ]; then
                host="$(docker context inspect "$DOCKER_CTX" --format '{{.Endpoints.docker.Host}}' 2>/dev/null || true)"
            fi
            case "$host" in
            unix://*)
                sock="${host#unix://}"
                if [ -S "$sock" ] && with_timeout 20 docker --context "$DOCKER_CTX" info >/dev/null 2>&1; then
                    DOCKER_STATE="up"
                fi
                ;;
            esac
        fi
    fi
    [ "$DOCKER_STATE" = "up" ] && return 0
    if command -v docker >/dev/null 2>&1; then
        note "skipped: no running local Docker daemon for context '${DOCKER_CTX:-unknown}'"
    else
        note "skipped: docker is not installed"
    fi
    return 1
}

FAILED_COUNT=0
FAILED_NAMES=""

# step <level> <title> <function> — run the function if the level is selected.
step() {
    local lvl="$1" title="$2" fn="$3" before after delta
    [ "$lvl" -le "$LEVEL" ] || return 0
    printf '\n==> [L%s] %s\n' "$lvl" "$title"
    STEP_FAILED=0
    before="$(free_kb)"
    "$fn" || true
    if [ "$STEP_FAILED" -ne 0 ]; then
        FAILED_COUNT=$((FAILED_COUNT + 1))
        FAILED_NAMES="${FAILED_NAMES}    - ${title}"$'\n'
    elif [ "$DRY_RUN" -eq 0 ]; then
        after="$(free_kb)"
        delta=$((after - before))
        if [ "$delta" -gt 1024 ]; then
            note "freed ~$(human_kb "$delta")"
        fi
    fi
    return 0
}

# ── level 1: garbage only ───────────────────────────────────────────

l1_brew() {
    have brew && run brew cleanup
    return 0
}
l1_uv() {
    have uv && run uv cache prune
    return 0
}
l1_pnpm() {
    have pnpm && run pnpm store prune
    return 0
}
l1_npm() {
    have npm && run npm cache verify
    return 0
}
l1_mise() {
    have mise && run mise cache prune
    return 0
}
l1_conda() {
    have conda && run conda clean --tarballs --logfiles --yes
    return 0
}

# Build cache goes through buildx itself (not the `docker builder` alias,
# which DOCKER_BUILDKIT=0 turns into the legacy command), with the checked
# context's own builder named so no other selected builder is touched.
prune_build_cache() {
    if ! docker --context "$DOCKER_CTX" buildx version >/dev/null 2>&1; then
        note "skipped build cache: docker buildx is not available"
        return 0
    fi
    run docker --context "$DOCKER_CTX" buildx prune --builder "$DOCKER_CTX" --force "$@"
    return 0
}

l1_docker() {
    docker_ready || return 0
    run docker --context "$DOCKER_CTX" image prune --force
    prune_build_cache --filter until=720h
    return 0
}

l1_simulators() {
    have xcrun || return 0
    if ! xcrun --find simctl >/dev/null 2>&1; then
        note "skipped: simctl is not available (Xcode is not installed)"
        return 0
    fi
    run xcrun simctl delete unavailable
    return 0
}

# Ad-hoc TMPDIRs that agent `task verify` runs leave in ~/.cache.
l1_verify_scratch() {
    local dir found=0
    [ -d "$HOME/.cache" ] || return 0
    while IFS= read -r dir; do
        found=1
        remove_path "$dir"
    done < <(find "$HOME/.cache" -mindepth 1 -maxdepth 1 -type d -name '*-verify-tmp*' \
        -mtime +"$SCRATCH_AGE_DAYS" 2>/dev/null)
    [ "$found" -eq 1 ] || note "nothing older than $SCRATCH_AGE_DAYS days"
    return 0
}

# ── level 2: rebuildable caches ─────────────────────────────────────

l2_brew() {
    have brew && run brew cleanup --prune=all
    return 0
}
l2_uv() {
    have uv && run uv cache clean
    return 0
}
l2_mise() {
    have mise && run mise cache clear
    return 0
}
# Not --all: its --packages part can break envs symlinked into the package
# cache, and the script promises never to touch conda envs.
l2_conda() {
    have conda && run conda clean --index-cache --tarballs --tempfiles --logfiles --yes
    return 0
}
l2_go() {
    have go && run go clean -cache
    return 0
}

# npx run dirs (~/.npm/_npx/<hash>), one at a time: keep any a running process
# was started from (e.g. an npx MCP server) and any touched in the last hour,
# since npx may be installing into it right now (e.g. a commitlint hook).
remove_npx_entries() {
    local dir="$HOME/.npm/_npx" entry
    [ -d "$dir" ] || return 0
    if ! process_list_visible; then
        note "skipped: ~/.npm/_npx (process list not visible, so in-use entries can't be told apart)"
        return 0
    fi
    for entry in "$dir"/*; do
        [ -d "$entry" ] || continue
        # -a: the npx tool running this cleanup is one of our ancestors.
        if pgrep -a -f "_npx/${entry##*/}" >/dev/null 2>&1; then
            note "kept $(tildify "$entry"): a running process uses it"
        elif [ -n "$(find "$entry" -maxdepth 0 -mmin -60 2>/dev/null)" ]; then
            note "kept $(tildify "$entry"): changed in the last hour"
        else
            remove_path "$entry"
        fi
    done
    return 0
}

l2_node() {
    if have npm; then
        run npm cache clean --force
    fi
    remove_npx_entries
    remove_path "$CACHES/pnpm"
    remove_path "$CACHES/node-gyp"
    remove_path "$CACHES/typescript"
    return 0
}

l2_python() {
    remove_path "$CACHES/pip"
    remove_path "$CACHES/virtualenv"
    remove_path "$CACHES/puccinialin"
    return 0
}

l2_cargo() {
    guard_app "cargo" cargo || return 0
    remove_path "$CARGO_DIR/registry/cache"
    remove_path "$CARGO_DIR/registry/src"
    remove_path "$CARGO_DIR/git/checkouts"
    return 0
}

l2_docker() {
    docker_ready || return 0
    prune_build_cache --all
    return 0
}

l2_xcode() {
    guard_app "Xcode or xcodebuild" Xcode xcodebuild || return 0
    remove_path "$XCODE/DerivedData"
    remove_path "$CACHES/com.apple.dt.Xcode"
    return 0
}

l2_simulator_caches() {
    guard_app "Simulator" Simulator || return 0
    remove_path "$SIMULATOR/Caches"
    return 0
}

l2_ios_firmware() {
    remove_path "$HOME/Library/iTunes/iPhone Software Updates"
    remove_path "$HOME/Library/iTunes/iPad Software Updates"
    return 0
}

l2_updaters() {
    guard_app "an app updater (ShipIt)" ShipIt || return 0
    remove_path "$CACHES/com.microsoft.VSCode.ShipIt"
    remove_path "$CACHES/com.microsoft.VSCodeInsiders.ShipIt"
    remove_path "$CACHES/notion.id.ShipIt"
    remove_path "$CACHES/notion-updater"
    return 0
}

# Dependency and wrapper downloads plus transformed jars; the next Gradle build
# re-downloads what it needs. Any running build uses it: a daemon, an
# in-process --no-daemon build (GradleMain), or the wrapper's launcher.
l2_gradle() {
    guard_cmdline "a Gradle build or daemon" GradleDaemon GradleMain GradleWrapperMain || return 0
    remove_path "$GRADLE_DIR/caches"
    return 0
}

l2_quicklook() {
    have qlmanage && run qlmanage -r cache
    return 0
}

l2_logs() {
    remove_old_files "$HOME/Library/Logs" "$LOG_AGE_DAYS"
    return 0
}

# ── level 3: larger re-downloads, small installed-state changes ─────

l3_docker() {
    docker_ready || return 0
    run docker --context "$DOCKER_CTX" image prune --all --force
    return 0
}

l3_go() {
    have go && run go clean -modcache
    return 0
}
l3_brew() {
    have brew && run env -u HOMEBREW_NO_AUTOREMOVE brew autoremove
    return 0
}
l3_mise() {
    have mise && run mise prune --tools --yes
    return 0
}

l3_device_support() {
    local dir found=0
    guard_app "Xcode or xcodebuild" Xcode xcodebuild || return 0
    for dir in "$XCODE"/*DeviceSupport; do
        [ -d "$dir" ] || continue
        found=1
        remove_path "$dir"
    done
    [ "$found" -eq 1 ] || note "nothing to remove"
    return 0
}

l3_browsers() {
    if guard_app "Arc" Arc; then
        remove_path "$CACHES/company.thebrowser.Browser"
        remove_path "$CACHES/Arc"
    fi
    if guard_app "Dia" Dia; then
        remove_path "$CACHES/company.thebrowser.dia"
        remove_path "$CACHES/Dia"
    fi
    if guard_app "Google Chrome" "Google Chrome"; then
        remove_path "$CACHES/Google/Chrome"
    fi
    if guard_app "Firefox" firefox; then
        remove_path "$CACHES/Firefox"
        remove_path "$CACHES/Mozilla"
    fi
    return 0
}

l3_steam() {
    guard_app "Steam" steam_osx || return 0
    remove_path "$CACHES/Steam"
    remove_path "$HOME/Library/Application Support/Steam/appcache/httpcache"
    remove_path "$HOME/Library/Application Support/Steam/depotcache"
    return 0
}

# ── level 4: interactive — list, caveat, ask ────────────────────────

# Only containers that are already stopped (exited or dead — never "created",
# which may be one a `docker run` is still setting up), removed by the exact
# IDs that were listed, without -f (a container started since then is refused)
# and without -v (anonymous volumes stay; named volumes are never touched).
# Level 3's image prune ran while these containers still held their images, so
# the images they alone used are pruned again once they are gone.
l4_docker_containers() {
    local listing ids
    docker_ready || return 0
    if ! listing="$(with_timeout 30 docker --context "$DOCKER_CTX" ps --all --no-trunc \
        --filter status=exited --filter status=dead \
        --format $'{{.ID}}\t{{.Names}}\t{{.Image}}\t{{.Status}}' </dev/null 2>/dev/null)"; then
        note "could not list containers"
        STEP_FAILED=1
        return 0
    fi
    ids="$(printf '%s\n' "$listing" | awk -F'\t' '$1 ~ /^[0-9a-f]+$/ { print $1 }')"
    if [ -z "$ids" ]; then
        note "no stopped containers"
        return 0
    fi
    printf '%s\n' "$listing" | awk -F'\t' '$1 ~ /^[0-9a-f]+$/ { printf "      %s  (%s; %s)\n", $2, $3, $4 }'
    ask "removes the stopped containers listed above, anything written inside them, and then the images no container uses any more; volumes are kept, and a devcontainer is recreated (re-running its setup and image pull) on next open" ||
        return 0
    # shellcheck disable=SC2086 # one word per listed container ID (hex only)
    run docker --context "$DOCKER_CTX" container rm $ids
    run docker --context "$DOCKER_CTX" image prune --all --force
    return 0
}

# Only snapshots named com.apple.TimeMachine.<date>.local, each deleted by its
# date — which tmutil applies to Time Machine snapshots only — so macOS update
# snapshots (com.apple.os.update-*) can never be named. Never the mount-point
# form of deletelocalsnapshots, and no sudo.
l4_time_machine() {
    local listing dates date count
    have tmutil || return 0
    if ! listing="$(tmutil listlocalsnapshots / 2>&1 </dev/null)"; then
        note "could not list Time Machine local snapshots: $(printf '%s\n' "$listing" | tail -n 1)"
        STEP_FAILED=1
        return 0
    fi
    dates="$(printf '%s\n' "$listing" |
        sed -n 's/^com\.apple\.TimeMachine\.\([0-9]\{4\}-[0-9]\{2\}-[0-9]\{2\}-[0-9]\{6\}\)\.local$/\1/p')"
    if [ -z "$dates" ]; then
        note "no Time Machine local snapshots"
        return 0
    fi
    count="$(printf '%s\n' "$dates" | wc -l | tr -d ' ')"
    note "$count Time Machine local snapshot(s), $(printf '%s\n' "$dates" | head -n 1) to $(printf '%s\n' "$dates" | tail -n 1)"
    ask "deletes them, so files deleted since a snapshot can no longer be restored from this Mac; backups on a Time Machine disk are untouched, and macOS takes new snapshots at the next backup" ||
        return 0
    for date in $dates; do
        run tmutil deletelocalsnapshots "$date"
    done
    return 0
}

# simctl's own selection (--notUsedSinceDays), previewed with its --dry-run.
l4_sim_runtimes() {
    local preview rc
    have xcrun || return 0
    if ! xcrun --find simctl >/dev/null 2>&1; then
        note "skipped: simctl is not available (Xcode is not installed)"
        return 0
    fi
    guard_app "Xcode, xcodebuild or Simulator" Xcode xcodebuild Simulator || return 0
    # simctl reports on stderr, and with nothing to delete it prints "No
    # matching images found to delete" and exits non-zero, so read the text
    # (minus its timestamped log noise) before the status.
    rc=0
    preview="$(with_timeout 120 xcrun simctl runtime delete \
        --notUsedSinceDays "$RUNTIME_UNUSED_DAYS" --dry-run </dev/null 2>&1)" || rc=$?
    preview="$(printf '%s\n' "$preview" | grep -v -E \
        '^[[:space:]]*$|^[0-9]{4}-[0-9]{2}-[0-9]{2} [0-9:.]+ simctl\[|^\[-\[' || true)"
    case "$preview" in
    *"No matching images"*) preview="" ;;
    *)
        if [ "$rc" -ne 0 ]; then
            note "could not list simulator runtimes (simctl runtime delete --dry-run exit $rc):"
            printf '%s\n' "$preview" | tail -n 3 | sed 's/^/      /'
            STEP_FAILED=1
            return 0
        fi
        ;;
    esac
    if [ -z "$preview" ]; then
        note "no simulator runtime unused for $RUNTIME_UNUSED_DAYS days"
        return 0
    fi
    printf '%s\n' "$preview" | sed 's/^/      /'
    ask "deletes the runtimes simctl listed above; simulators that use them, with their installed apps and data, become unavailable and the next cleanup (level 1) deletes them; Xcode re-downloads a runtime (several GB) when needed" ||
        return 0
    # The prompt can wait indefinitely, so the guard is checked again.
    guard_app "Xcode, xcodebuild or Simulator" Xcode xcodebuild Simulator || return 0
    run xcrun simctl runtime delete --notUsedSinceDays "$RUNTIME_UNUSED_DAYS"
    return 0
}

# Overcast's Mac app keeps its data in ~/Library/Containers/<UUID>/Data,
# found by the container's bundle identifier (exactly the app, never one of
# its extensions). Prints nothing when it is absent or unreadable.
overcast_data_dir() {
    local meta id
    command -v plutil >/dev/null 2>&1 || return 0
    for meta in "$HOME/Library/Containers"/*/.com.apple.containermanagerd.metadata.plist; do
        [ -f "$meta" ] || continue
        id="$(plutil -extract MCMMetadataIdentifier raw -o - "$meta" 2>/dev/null </dev/null || true)"
        if [ "$id" = "fm.overcast.overcast" ]; then
            [ -d "${meta%/*}/Data" ] && printf '%s\n' "${meta%/*}/Data"
            return 0
        fi
    done
    return 0
}

# Where an unfinished episode download lives until it completes: Overcast's
# own downloader scratch dir and its background-session download dir.
overcast_partial_dirs() {
    printf '%s\n' "$1/tmp/Stratotanker.OCDownloader" \
        "$1/Library/Caches/com.apple.nsurlsessiond/Downloads/fm.overcast.overcast"
}

# Only files untouched for PARTIAL_AGE_DAYS in the partial-download dirs;
# downloaded episodes (Documents) and Overcast's databases are never touched.
l4_overcast() {
    local data dir count=0 kb=0 n k
    data="$(overcast_data_dir)"
    if [ -z "$data" ]; then
        note "skipped: Overcast is not installed (or its data is not readable)"
        return 0
    fi
    guard_app "Overcast" Overcast || return 0
    while IFS= read -r dir; do
        [ -d "$dir" ] || continue
        n="$(find "$dir" -type f -mtime +"$PARTIAL_AGE_DAYS" 2>/dev/null | wc -l | tr -d ' ')"
        k="$(find "$dir" -type f -mtime +"$PARTIAL_AGE_DAYS" -exec du -k {} + 2>/dev/null |
            awk '{ s += $1 } END { print s + 0 }')"
        count=$((count + n))
        kb=$((kb + k))
    done < <(overcast_partial_dirs "$data")
    if [ "$count" -eq 0 ]; then
        note "no partial downloads older than $PARTIAL_AGE_DAYS days"
        return 0
    fi
    note "$count partial download(s) older than $PARTIAL_AGE_DAYS days ($(human_kb "$kb"))"
    ask "deletes unfinished episode downloads only; downloaded episodes and Overcast's database are kept, and an episode re-downloads if you play it" ||
        return 0
    # The prompt can wait indefinitely, so the guard is checked again.
    guard_app "Overcast" Overcast || return 0
    while IFS= read -r dir; do
        remove_old_files "$dir" "$PARTIAL_AGE_DAYS"
    done < <(overcast_partial_dirs "$data")
    return 0
}

# ── report ──────────────────────────────────────────────────────────

# row <action> <label> <path>... — one line per location that exists.
row() {
    local action="$1" label="$2" path any=0
    shift 2
    for path in "$@"; do
        if [ -e "$path" ]; then
            any=1
        fi
    done
    [ "$any" -eq 1 ] || return 0
    printf '  %11s  %-36s %s\n' "$(human_kb "$(size_kb "$@")")" "$label" "$action"
    return 0
}

section() { printf '\n%s\n' "$1"; }

# Largest children of a directory (for spotting culprits not listed above).
top_children() {
    local dir="$1" n="$2"
    [ -d "$dir" ] || return 0
    (du -sk "$dir"/* "$dir"/.[!.]* 2>/dev/null || true) | sort -rn | head -n "$n" |
        while IFS=$'\t' read -r kb path; do
            printf '  %11s  %s\n' "$(human_kb "$kb")" "$(tildify "$path")"
        done || true
    return 0
}

report() {
    local snaps overcast
    printf 'Disk report for %s — %s free\n' "$(tildify "$HOME")" "$(human_kb "$(free_kb)")"
    printf '(levels: which cleanup level clears it; "report" = never touched by this script)\n'

    section "Package managers"
    row "L1 old · L2 all" "Homebrew downloads" "$CACHES/Homebrew"
    row "report (installed apps)" "Homebrew Caskroom" "$BREW_PREFIX/Caskroom"
    row "L1 prune · L2 all" "uv cache" "$HOME/.cache/uv"
    row "report" "uv-managed Pythons" "$HOME/.local/share/uv/python"
    row "L1 prune" "pnpm store" "$HOME/Library/pnpm/store"
    row "L2" "pnpm metadata cache" "$CACHES/pnpm"
    row "L1 verify · L2 all" "npm cache" "$HOME/.npm"
    row "L2" "pip + virtualenv caches" "$CACHES/pip" "$CACHES/virtualenv"
    row "L1-L2 tarballs/index" "conda package cache" "$BREW_PREFIX/anaconda3/pkgs" \
        "$BREW_PREFIX/Caskroom/miniconda/base/pkgs" "$HOME/miniconda3/pkgs" \
        "$HOME/anaconda3/pkgs" "$HOME/.conda/pkgs"
    row "L2" "Go build cache" "$CACHES/go-build"
    row "L3" "Go module cache" "$HOME/go/pkg/mod"
    row "L2" "Cargo registry + git checkouts" "$CARGO_DIR/registry" "$CARGO_DIR/git"
    row "L2 (Gradle daemon stopped)" "Gradle caches" "$GRADLE_DIR/caches"
    row "L3 (unused versions)" "mise tool installs" "$HOME/.local/share/mise/installs"
    row "L2" "node-gyp + TypeScript caches" "$CACHES/node-gyp" "$CACHES/typescript"

    section "Containers (disk images: shrink via docker prune, never deleted)"
    row "L1-L3 via docker prune" "OrbStack data" "$HOME/Library/Group Containers/HUAQ24HBR6.dev.orbstack" "$HOME/.orbstack"
    row "L1-L3 via docker prune" "Docker Desktop data" "$HOME/Library/Containers/com.docker.docker" \
        "$HOME/Library/Group Containers/group.com.docker"
    row "report" "Colima / Lima VMs" "$HOME/.colima" "$HOME/.lima"
    row "report" "Podman machines + storage" "$HOME/.local/share/containers"
    if command -v docker >/dev/null 2>&1 && DOCKER_STATE="" && docker_ready >/dev/null; then
        printf '  docker system df (context %s):\n' "$DOCKER_CTX"
        (with_timeout 30 docker --context "$DOCKER_CTX" system df 2>/dev/null || true) | sed 's/^/    /'
    else
        printf '  (no running Docker daemon — image/volume breakdown unavailable)\n'
    fi

    section "Xcode and Apple devices"
    row "L2" "Xcode DerivedData" "$XCODE/DerivedData"
    row "report" "Xcode Archives" "$XCODE/Archives"
    row "L3" "Xcode device support" "$XCODE/iOS DeviceSupport" "$XCODE/watchOS DeviceSupport" \
        "$XCODE/tvOS DeviceSupport" "$XCODE/visionOS DeviceSupport"
    row "L1 unavailable only" "Simulator devices" "$SIMULATOR/Devices"
    row "L2" "Simulator caches" "$SIMULATOR/Caches"
    row "L2" "iOS/iPadOS firmware downloads" "$HOME/Library/iTunes/iPhone Software Updates" \
        "$HOME/Library/iTunes/iPad Software Updates"
    row "report" "iOS device backups" "$HOME/Library/Application Support/MobileSync/Backup"

    section "Apps"
    row "L3 (when quit)" "Arc / Dia caches" "$CACHES/company.thebrowser.Browser" "$CACHES/Arc" \
        "$CACHES/company.thebrowser.dia" "$CACHES/Dia"
    row "L3 (when quit)" "Chrome cache" "$CACHES/Google/Chrome"
    row "L3 (when quit)" "Firefox cache" "$CACHES/Firefox" "$CACHES/Mozilla"
    row "L2" "App updater payloads" "$CACHES/com.microsoft.VSCode.ShipIt" \
        "$CACHES/com.microsoft.VSCodeInsiders.ShipIt" "$CACHES/notion.id.ShipIt" "$CACHES/notion-updater"
    row "L3 (when quit)" "Steam caches" "$CACHES/Steam" \
        "$HOME/Library/Application Support/Steam/appcache/httpcache" \
        "$HOME/Library/Application Support/Steam/depotcache"
    row "report" "Steam games" "$HOME/Library/Application Support/Steam/steamapps"
    overcast="$(overcast_data_dir)"
    if [ -n "$overcast" ]; then
        row "report" "Overcast downloaded episodes" "$overcast/Documents"
        row "L4 asks (>${PARTIAL_AGE_DAYS}d old)" "Overcast partial downloads" \
            "$overcast/tmp/Stratotanker.OCDownloader" \
            "$overcast/Library/Caches/com.apple.nsurlsessiond/Downloads/fm.overcast.overcast"
    fi

    section "AI tools and models (report only)"
    row "report" "Ollama models" "$HOME/.ollama/models"
    row "report" "LM Studio" "$HOME/.lmstudio" "$HOME/.cache/lm-studio"
    row "report" "Hugging Face cache" "$HOME/.cache/huggingface"
    row "report" "Codex sessions" "$HOME/.codex/sessions"
    row "report" "Claude Code projects" "$HOME/.claude/projects"
    row "report" "Codex runtimes" "$HOME/.cache/codex-runtimes"

    section "General"
    row "L2 (>${LOG_AGE_DAYS}d)" "~/Library/Logs" "$HOME/Library/Logs"
    row "mixed (see above)" "~/Library/Caches (all)" "$CACHES"
    row "mixed (see above)" "~/.cache (all)" "$HOME/.cache"
    row "report" "~/Downloads" "$HOME/Downloads"
    row "report" "Trash" "$HOME/.Trash"
    if command -v tmutil >/dev/null 2>&1; then
        snaps="$(tmutil listlocalsnapshots / 2>/dev/null | grep -c 'com\.apple\.TimeMachine' || true)"
        printf '  %11s  %-36s %s\n' "${snaps:-0} snap(s)" "Time Machine local snapshots" \
            "L4 asks (Time Machine-named only)"
    fi

    section "Largest in ~/Library/Caches"
    top_children "$CACHES" 10
    section "Largest in ~/.cache"
    top_children "$HOME/.cache" 6
    return 0
}

# ── main ────────────────────────────────────────────────────────────

if [ "$REPORT" -eq 1 ]; then
    report
    exit 0
fi

START_KB="$(free_kb)"
mode="cleaning"
[ "$DRY_RUN" -eq 0 ] || mode="dry run"
printf 'disk-cleanup: level %s, %s — %s free\n' "$LEVEL" "$mode" "$(human_kb "$START_KB")"

step 1 "Homebrew: old versions and downloads older than 120 days" l1_brew
step 1 "uv: prune unused cache entries" l1_uv
step 1 "pnpm: prune unreferenced store packages" l1_pnpm
step 1 "npm: verify cache (garbage-collects it)" l1_npm
step 1 "mise: prune stale cache files" l1_mise
step 1 "conda: remove extracted package tarballs and logs" l1_conda
step 1 "Docker: dangling images and build cache unused for 30 days" l1_docker
step 1 "Xcode: delete simulators whose runtime is gone" l1_simulators
step 1 "Stale agent verify scratch dirs in ~/.cache (>${SCRATCH_AGE_DAYS}d)" l1_verify_scratch

step 2 "Homebrew: entire download cache" l2_brew
step 2 "uv: entire cache" l2_uv
step 2 "Node: npm/npx, pnpm metadata, node-gyp and TypeScript caches" l2_node
step 2 "Python: pip, virtualenv and puccinialin caches" l2_python
step 2 "mise: entire cache" l2_mise
step 2 "conda: index cache and temp files (never packages)" l2_conda
step 2 "Go: build cache" l2_go
step 2 "Cargo: crate archives, extracted sources, git checkouts" l2_cargo
step 2 "Gradle: dependency, wrapper and transform caches" l2_gradle
step 2 "Docker: all build cache" l2_docker
step 2 "Xcode: DerivedData and Xcode cache" l2_xcode
step 2 "Simulator caches" l2_simulator_caches
step 2 "iOS/iPadOS firmware downloads" l2_ios_firmware
step 2 "App updater payloads (VS Code, Notion)" l2_updaters
step 2 "Quick Look thumbnail cache" l2_quicklook
step 2 "Log files older than ${LOG_AGE_DAYS} days in ~/Library/Logs" l2_logs

step 3 "Docker: all images not used by a container" l3_docker
step 3 "Go: module cache" l3_go
step 3 "Homebrew: uninstall dependencies nothing needs" l3_brew
step 3 "mise: uninstall tool versions no config uses" l3_mise
step 3 "Xcode: device support files (rebuilt when a device connects)" l3_device_support
step 3 "Browser caches (Arc, Dia, Chrome, Firefox)" l3_browsers
step 3 "Steam caches (not games)" l3_steam

step 4 "Docker: stopped containers (asks; never volumes)" l4_docker_containers
step 4 "Time Machine: local snapshots (asks; never macOS update snapshots)" l4_time_machine
step 4 "Xcode: simulator runtimes unused for ${RUNTIME_UNUSED_DAYS} days (asks)" l4_sim_runtimes
step 4 "Overcast: partial downloads older than ${PARTIAL_AGE_DAYS} days (asks)" l4_overcast

END_KB="$(free_kb)"
printf '\n'
if [ "$DRY_RUN" -eq 1 ]; then
    printf 'Dry run complete — nothing was changed. %s free.\n' "$(human_kb "$END_KB")"
else
    delta=$((END_KB - START_KB))
    [ "$delta" -ge 0 ] || delta=0
    printf 'Done: freed ~%s — %s free now.\n' "$(human_kb "$delta")" "$(human_kb "$END_KB")"
fi
if [ "$LEVEL" -lt 4 ]; then
    printf 'More is available at level %s (preview: --level %s --dry-run; sizes: --report).\n' \
        "$((LEVEL + 1))" "$((LEVEL + 1))"
fi
if [ "$FAILED_COUNT" -gt 0 ]; then
    printf '%s step(s) reported problems:\n%s' "$FAILED_COUNT" "$FAILED_NAMES"
    exit 1
fi
