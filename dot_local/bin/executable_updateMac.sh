#!/usr/bin/env bash
# updateMac.sh — keep this Mac current in one sweep: dotfiles, app settings,
# Mac App Store apps, Homebrew packages and pipx tools.
#
# Managed by chezmoi from harmon-dotfiles (dot_local/bin/executable_updateMac.sh)
# and deployed to ~/.local/bin/updateMac.sh on macOS only. Run `updateMac.sh`
# from any shell, or from Raycast: the @raycast lines below register it as a
# script command once ~/.local/bin is one of Raycast's script directories.
# See docs/guides/update-mac.md.
#
# Required parameters:
# @raycast.schemaVersion 1
# @raycast.title updateMac.sh
# @raycast.mode fullOutput
#
# Optional parameters:
# @raycast.icon 💻
# @raycast.needsConfirmation false
#
# A run does these in order. There is deliberately no `set -e`: every step is
# attempted even when an earlier one fails, and the failures are reported
# together at the end.
#   1. chezmoi   pull the source repo, re-add files edited on this Mac, apply
#   2. mackup    back up app settings to iCloud
#   3. mas       upgrade Mac App Store apps
#   4. brew      update, upgrade, cleanup, then dump what is installed to
#                ~/Brewfile (chezmoi-managed; the next run's re-add captures it)
#   5. pipx      upgrade-all
#
# Failures that mean real breakage (chezmoi, mackup, a brew formula upgrade,
# pipx) are collected and make the run exit 1. `mas upgrade` and brew cask
# upgrades fail routinely for reasons outside this machine, so they only warn.
#
# Every run is logged under ~/.log/updateMac/: one file per run (the 30 newest
# are kept), `latest.log` pointing at the newest, and `status.txt` holding the
# last result. The script keeps the Mac awake for its own duration.
#
# Do not run it as root or with sudo: Homebrew refuses to run that way.
# `DEBUG=1 updateMac.sh` traces every command except the ones that handle the
# Pushover credentials, so a trace never puts them in the run log.
#
# Pushover notifications are optional. Set PUSHOVER_TOKEN and PUSHOVER_USER in
# the environment or in ~/.config/updateMac/env (a per-machine file this repo
# does not manage, sourced as shell). Without them the run just skips Pushover.
set -uo pipefail

[ -n "${DEBUG:-}" ] && set -x

FAILED=()

# 0 once a run has failed to capture files edited on this Mac into the
# dotfiles repository. The Brewfile dump is skipped then, because it would
# overwrite an edit to ~/Brewfile that exists nowhere else.
LOCAL_EDITS_CAPTURED=1

# Shell tracing is switched off wherever the Pushover credentials are read or
# used, and back on afterwards when DEBUG asked for it.
trace_off() {
    { set +x; } 2>/dev/null
}

trace_on() {
    if [ -n "${DEBUG:-}" ]; then
        set -x
    fi
}

notify() {
    # macOS notification; no-op if terminal-notifier isn't installed.
    if command -v terminal-notifier >/dev/null 2>&1; then
        terminal-notifier "$@"
    fi
}

# Escape a value for a double-quoted curl config string.
curl_quote() {
    # One character at a time, not ${value//...}: how a backslash in that
    # form's replacement is read differs between bash 3.2, 4 and 5.2.
    local value="$1" quoted="" char i
    for ((i = 0; i < ${#value}; i++)); do
        char="${value:i:1}"
        case "$char" in
        '\' | '"') quoted+="\\$char" ;;
        $'\n') quoted+=" " ;;
        *) quoted+="$char" ;;
        esac
    done
    printf '%s' "$quoted"
}

pushover() {
    # $1 = priority, $2 = message; no-op when curl or the credentials are
    # missing. The request reaches curl as a config stream on stdin, so the
    # credentials never appear in the process list as arguments. --max-time
    # keeps an unresponsive notification service from holding up the run.
    trace_off
    if command -v curl >/dev/null 2>&1 && [ -n "${PUSHOVER_TOKEN:-}" ] && [ -n "${PUSHOVER_USER:-}" ]; then
        {
            printf 'form-string = "token=%s"\n' "$(curl_quote "$PUSHOVER_TOKEN")"
            printf 'form-string = "user=%s"\n' "$(curl_quote "$PUSHOVER_USER")"
            printf 'form-string = "priority=%s"\n' "$(curl_quote "$1")"
            printf 'form-string = "message=%s"\n' "$(curl_quote "$2")"
        } | curl -s -o /dev/null --max-time 15 --config - https://api.pushover.net/1/messages.json
    fi
    trace_on
}

sync_dotfiles() {
    local cz_src status_out line drift unpushed
    local local_edits=()

    if ! command -v chezmoi >/dev/null 2>&1 || [ ! -d "$(chezmoi source-path 2>/dev/null)" ]; then
        echo "WARNING: chezmoi not installed or not initialized - skipping (run: chezmoi init https://github.com/evanharmon1/harmon-dotfiles.git)"
        return 0
    fi

    # Sync order matters:
    #   pull    brings the source repo up to date (merged dotfiles PRs land);
    #   re-add  captures files edited on this Mac back into the source FIRST,
    #           so the apply below cannot clobber them (with
    #           git.autoCommit/autoPush in chezmoi.toml it also commits+pushes);
    #   apply   then deploys source-side changes to the live files - without
    #           it, a merged dotfiles PR never actually lands on this machine.
    # Templates are the one blind spot: re-add can never capture live edits to
    # them, so they must be edited at the source (`chezmoi edit <file>`) - the
    # managed-file headers say exactly that. A hand-edited template makes
    # apply prompt (TTY runs) or fail (Raycast runs) instead of clobbering.
    chezmoi git -- pull --autostash --rebase || FAILED+=("chezmoi git pull")
    # chezmoi's autoCommit stages the whole source tree (`git add .`), and the
    # source clone also holds repo tooling. Only re-add when the tree is clean,
    # so an unrelated uncommitted edit can't be swept into the dotfile
    # auto-commit and pushed to main.
    cz_src=$(chezmoi source-path)
    if [ -n "$(git -C "$cz_src" status --porcelain)" ]; then
        echo "WARNING: chezmoi source ($cz_src) has uncommitted changes - skipping re-add + apply so autoCommit can't sweep them:"
        git -C "$cz_src" status --short
        FAILED+=("chezmoi re-add/apply skipped (dirty source tree)")
        LOCAL_EDITS_CAPTURED=0
        return 0
    fi

    # Re-add only what was edited here, by name. A bare `chezmoi re-add`
    # copies EVERY live file that differs from the source back into it, and
    # after the pull that includes files a merged change just updated: this
    # Mac's stale copy would replace the new one in the source and be pushed.
    # An `M` in the first status column means the file changed since chezmoi
    # last wrote it, which only an edit on this machine does.
    if ! status_out=$(chezmoi status --include=files --path-style=absolute); then
        echo "ERROR: 'chezmoi status' failed, so local edits cannot be told from pending updates - skipping re-add + apply"
        FAILED+=("chezmoi status")
        LOCAL_EDITS_CAPTURED=0
        return 0
    fi
    while IFS= read -r line; do
        case "$line" in
        M*) local_edits+=("${line:3}") ;;
        esac
    done <<<"$status_out"
    if [ "${#local_edits[@]}" -gt 0 ]; then
        echo "Re-adding ${#local_edits[@]} file(s) edited on this Mac:"
        printf '  %s\n' "${local_edits[@]}"
        if ! chezmoi re-add -- "${local_edits[@]}"; then
            FAILED+=("chezmoi re-add")
            LOCAL_EDITS_CAPTURED=0
        fi
    fi
    chezmoi apply || FAILED+=("chezmoi apply")
    # Drift after a successful sync means something is still not deployed
    # (e.g. apply refused to overwrite a hand-edited template) - surface it as
    # a failure, not a footnote. Scripts are left out: one that runs on every
    # apply is always listed as pending, so counting it fails every run.
    # A status that fails has not shown there is no drift.
    if ! drift=$(chezmoi status --exclude=scripts); then
        echo "ERROR: 'chezmoi status' failed after the sync, so drift could not be checked"
        FAILED+=("chezmoi drift check")
    elif [ -n "$drift" ]; then
        echo "ERROR: chezmoi still reports drift after sync (review with 'chezmoi diff'):"
        printf '%s\n' "$drift"
        FAILED+=("chezmoi drift after sync")
    fi
    # A push that failed on an earlier run leaves its commit in the source
    # clone and nothing retries it: the tree is clean and the live files
    # match, so later runs would report SUCCESS with the capture unpublished.
    # A clone with no upstream branch prints nothing here and is left alone.
    unpushed=$(git -C "$cz_src" rev-list --count '@{upstream}..HEAD' 2>/dev/null)
    if [ -n "$unpushed" ] && [ "$unpushed" -gt 0 ]; then
        echo "ERROR: the chezmoi source ($cz_src) holds $unpushed commit(s) that are not pushed - push them from that directory"
        FAILED+=("chezmoi unpushed commits")
    fi
}

backup_app_settings() {
    local mackup_start heartbeat_pid

    if ! command -v mackup >/dev/null 2>&1; then
        echo "WARNING: mackup not installed - skipping mackup backup"
        return 0
    fi

    # Mackup prints nothing for its entire runtime (typically 15+ minutes,
    # sometimes hours), which reads as a hang in Raycast. Announce that up
    # front and print a heartbeat every 60s so the run is visibly alive. The
    # heartbeat wakes every 5s to check that this run still exists, so a run
    # that is killed does not leave it looping behind.
    echo "Mackup backup starting - typically 15+ min (sometimes hours); mackup itself is silent while it works, the heartbeat below confirms the run is alive."
    mackup_start=$(date +%s)
    (
        # Take the pending sleep down with the heartbeat, so nothing started
        # here outlives the backup holding the run's output open.
        sleep_pid=""
        ticks=0
        trap '[ -n "$sleep_pid" ] && kill "$sleep_pid" 2>/dev/null; exit 0' TERM
        while kill -0 "$$" 2>/dev/null; do
            sleep 5 &
            sleep_pid=$!
            wait "$sleep_pid"
            ticks=$((ticks + 1))
            if [ $((ticks % 12)) -eq 0 ]; then
                echo "  ...mackup backup still running ($(($(date +%s) - mackup_start))s elapsed - $(date +%T))"
            fi
        done
    ) &
    heartbeat_pid=$!
    # --force avoids confirmation dialogs so the backup can run unattended.
    # Since macOS Sonoma restricted symlinked preferences, `mackup backup`
    # copies files to iCloud as a plain backup instead of linking them.
    mackup backup --force || FAILED+=("mackup backup")
    kill "$heartbeat_pid" 2>/dev/null
    wait "$heartbeat_pid" 2>/dev/null
}

update_app_store() {
    local start_time end_time outdated

    echo -e "\033[0;35m  ......Starting mas update - Checking for and updating any Mac App Store updates......  \033[0m"
    start_time=$(date +%s)

    if ! command -v mas >/dev/null 2>&1; then
        echo "WARNING: mas not installed - skipping Mac App Store updates"
        return 0
    fi

    export MAS_NO_AUTO_INDEX=1 # silence mas's repeated Spotlight auto-index warnings
    outdated=$(timeout 120 mas outdated | wc -l | tr -d ' ')
    printf "Number of outdated Mac App Store apps BEFORE script: %s\n" "$outdated"

    notify -title "Starting mas update - Checking for and updating any Mac App Store updates" \
        -message "$outdated apps are outdated. Attempting to update..." \
        -sound Blow

    # mas is unreliable on current macOS (upgrades often need a TTY/sudo and
    # no-op); a failure only warns so it can't mask genuine failures.
    timeout 600 mas upgrade || echo "WARNING: 'mas upgrade' failed or upgraded nothing (mas is unreliable on current macOS) - not counted as a failure"

    outdated=$(timeout 120 mas outdated | wc -l | tr -d ' ')
    printf "# of outdated Mac App Store apps AFTER script: %s\n" "$outdated"

    end_time=$(date +%s)
    printf "Finished Mac App Store updates in %s seconds.\n" "$((end_time - start_time))"

    notify -title "Finished running mas to upgrade Mac App Store Software" \
        -message "Time elapsed: $((end_time - start_time)) seconds - $(date +%FT%T). $outdated apps are still outdated after running mas upgrade..." \
        -sound Glass

    pushover -2 "Finished Mac App Store (mas) updates. Time elapsed: $((end_time - start_time)) seconds."
}

update_homebrew() {
    local start_time end_time

    echo -e "\033[0;35m  ......Starting Homebrew updates......  \033[0m"
    start_time=$(date +%s)

    notify -title "Starting Homebrew updates" \
        -message "brew update, brew upgrade, brew cleanup, and brew bundle dump to ~/Brewfile" \
        -sound Blow

    # `-v` is intentionally omitted: the verbose per-download curl chatter
    # buries real failures in the log. Plain output still lists what gets
    # upgraded.
    brew update || FAILED+=("brew update")
    # Formulae are hard failures (real breakage). Casks fail routinely on
    # upstream SHA changes and self-updating apps, so they only warn -
    # otherwise the FAILED alarm would fire on nearly every run and mask
    # genuine problems.
    brew upgrade --formula || FAILED+=("brew upgrade --formula")
    brew upgrade --cask || echo "WARNING: 'brew upgrade --cask' had failures (usually upstream SHA/auto-update churn) - not counted as a failure"
    brew cleanup || FAILED+=("brew cleanup")
    # ~/Brewfile is this machine's package list and a chezmoi-managed file
    # (private_Brewfile), so the dump below reaches the dotfiles repo through
    # the next run's `chezmoi re-add`.
    if [ "$LOCAL_EDITS_CAPTURED" -eq 1 ]; then
        brew bundle dump --force --file="$HOME/Brewfile" || FAILED+=("brew bundle dump")
    else
        echo "WARNING: skipping 'brew bundle dump' - this run could not capture files edited on this Mac, and the dump would overwrite any edit to ~/Brewfile"
    fi

    end_time=$(date +%s)
    printf "Finished Homebrew updates in %s seconds.\n" "$((end_time - start_time))"

    notify -title "Finished Homebrew updates" \
        -message "Time elapsed: $((end_time - start_time)) seconds - $(date +%FT%T)." \
        -sound Glass

    pushover -2 "Finished Homebrew updates. Time elapsed: $((end_time - start_time)) seconds."
}

update_python_tools() {
    echo -e "\033[0;35m  ......Starting pipx updates......  \033[0m"
    if command -v pipx >/dev/null 2>&1; then
        pipx upgrade-all || FAILED+=("pipx upgrade-all")
    else
        echo "WARNING: pipx not installed - skipping pipx upgrade-all"
    fi
}

# The whole run lives in main() so bash has parsed all of it before step 1:
# `chezmoi apply` can replace this very file mid-run, and a script still being
# read line by line would carry on from the new file's bytes.
main() {
    local log_dir log_file env_file old_log
    local script_start_time script_end_time start_time end_time elapsed
    local status color finish_priority finish_sound

    cd "$HOME" || exit 1

    # Self-log so there is always a run history however the script was
    # launched. Output still streams to the terminal/Raycast AND lands in a
    # per-run file; latest.log always points at the most recent run. This is
    # what makes a silent failure detectable after the fact.
    log_dir="$HOME/.log/updateMac"
    mkdir -p "$log_dir"
    log_file="$log_dir/$(date +%Y-%m-%dT%H-%M-%S).log"
    : >>"$log_file"
    exec > >(tee -a "$log_file") 2>&1
    ln -sfn "$log_file" "$log_dir/latest.log"

    # Prune to the 30 most recent per-run logs (the latest.log symlink is
    # excluded by -type f, so it is never deleted).
    find "$log_dir" -maxdepth 1 -type f -name '[0-9]*.log' | sort -r | tail -n +31 |
        while IFS= read -r old_log; do rm -f "$old_log"; done

    # Raycast and manual launches have no external `caffeinate` wrapper, so an
    # overnight run could otherwise sleep mid-step (inflating timings and
    # letting the 1Password `op` session expire). Scoped to this script's PID
    # via `-w $$`, so it exits when the script does.
    if command -v caffeinate >/dev/null 2>&1; then
        caffeinate -dimsu -w "$$" &
    fi

    env_file="${UPDATE_MAC_ENV:-${XDG_CONFIG_HOME:-$HOME/.config}/updateMac/env}"
    if [ -f "$env_file" ]; then
        trace_off
        # shellcheck source=/dev/null
        source "$env_file"
        trace_on
    fi

    script_start_time=$(date +%s)
    echo -e "\033[0;35m  ++++++Starting updateMac.sh - $(date +%FT%T)++++++  \033[0m"
    echo "Path var = $PATH"

    notify -title "Starting updateMac.sh Script" \
        -message "A script that updates this Mac's Homebrew, Mackup preferences, Chezmoi dotfiles, etc. " \
        -sound Blow

    pushover 0 "Starting updateMac.sh at $(date +%FT%T)"

    # Chezmoi runs FIRST: it's seconds (fail-fast on a dirty source tree) while
    # mackup can take 15+ minutes, and applying first hands mackup a fresh
    # .mackup.cfg.
    echo -e "\033[0;35m  ......Starting Chezmoi & Mackup backup to sync dotfiles and back up config files......  \033[0m"
    start_time=$(date +%s)

    notify -title "Starting Chezmoi & Mackup backup" \
        -message "chezmoi pull/re-add/apply, then mackup backup --force" \
        -sound Blow

    sync_dotfiles
    backup_app_settings

    end_time=$(date +%s)
    printf "Finished Chezmoi & Mackup backup in %s seconds.\n" "$((end_time - start_time))"

    notify -title "Finished Chezmoi & Mackup backup" \
        -message "Time elapsed: $((end_time - start_time)) seconds - $(date +%FT%T)." \
        -sound Glass

    pushover -2 "Finished chezmoi & mackup backup. Time elapsed: $((end_time - start_time)) seconds."

    update_app_store
    update_homebrew
    update_python_tools

    script_end_time=$(date +%s)
    elapsed=$((script_end_time - script_start_time))

    if [ "${#FAILED[@]}" -gt 0 ]; then
        status="FAILED (${#FAILED[@]} step(s): ${FAILED[*]})"
        color="\033[1;31m" # red
        finish_priority=1  # high priority - a failed update should break through
        finish_sound="Basso"
    else
        status="SUCCESS"
        color="\033[1;32m" # green
        finish_priority=0
        finish_sound="Glass"
    fi

    echo -e "${color}  ======Finished updateMac.sh [${status}] in ${elapsed} seconds - $(date +%FT%T)======  \033[0m"

    # Glanceable last-run status - `cat ~/.log/updateMac/status.txt` to check
    # health without scrolling the full log.
    {
        echo "status:  $status"
        echo "date:    $(date +%FT%T)"
        echo "elapsed: ${elapsed}s"
        echo "log:     $log_file"
    } >"$log_dir/status.txt"

    notify -title "Finished updateMac.sh [${status}]" \
        -message "Time elapsed: ${elapsed} seconds - $(date +%FT%T)." \
        -sound "$finish_sound"

    pushover "$finish_priority" "Finished updateMac.sh [${status}]. Time elapsed: ${elapsed} seconds."

    if [ "${#FAILED[@]}" -gt 0 ]; then
        echo "ERROR: updateMac.sh completed with failures: ${FAILED[*]}" >&2
        exit 1
    fi
    exit 0
}

main "$@"
