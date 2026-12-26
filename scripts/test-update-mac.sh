#!/usr/bin/env bash
# test-update-mac.sh — behavioral test for the chezmoi-managed Mac update
# script (dot_local/bin/executable_updateMac.sh). Run via
# `task test:update-mac`.
#
# The script under test upgrades packages, syncs dotfiles and sends push
# notifications, so it never sees the real $HOME, a real tool or the network.
# HOME is a throwaway fixture, the environment is emptied, and PATH holds only
# two directories built here: stubs for every tool the script drives, each of
# which only logs its arguments, and links to the few base utilities it needs.
# Nothing else on the machine is reachable by name — which is also how a case
# makes a tool "not installed", on a Mac and on a Linux CI runner alike.
set -euo pipefail

exec </dev/null

repo="$(git rev-parse --show-toplevel)"
script="$repo/dot_local/bin/executable_updateMac.sh"

fail() {
    echo "TEST FAIL: $*" >&2
    exit 1
}

tmp="$(mktemp -d "${TMPDIR:-/tmp}/update-mac-test.XXXXXX")"
trap 'rm -rf "$tmp"' EXIT
bin="$tmp/bin"
sysbin="$tmp/sysbin"
mkdir -p "$bin" "$sysbin"

# ── base utilities ──────────────────────────────────────────────────

for tool in bash env date mkdir tee ln find sort tail rm wc tr cat; do
    tool_path="$(command -v "$tool")" || fail "base utility '$tool' is not on PATH"
    ln -s "$tool_path" "$sysbin/$tool"
done

# ── stubs ───────────────────────────────────────────────────────────

# Every stub logs "<tool> <args>" to $CALLS. FAIL_ON holds ';'-separated
# command-line prefixes; a stub whose own line starts with one exits 1.
cat >"$tmp/stub-lib.sh" <<'EOF'
name="${0##*/}"
line="$name $*"
printf '%s\n' "$line" >>"$CALLS"
stub_fails() {
    local entry old_ifs="$IFS"
    IFS=';'
    for entry in ${FAIL_ON:-}; do
        case "$line" in "$entry"*)
            IFS="$old_ifs"
            return 0
            ;;
        esac
    done
    IFS="$old_ifs"
    return 1
}
EOF

for tool in brew pipx terminal-notifier caffeinate; do
    cat >"$bin/$tool" <<'EOF'
#!/usr/bin/env bash
. "$STUB_LIB"
stub_fails && exit 1
exit 0
EOF
done

# MACKUP_KILLS_RUN makes the backup step the moment the run is killed.
cat >"$bin/mackup" <<'EOF'
#!/usr/bin/env bash
. "$STUB_LIB"
stub_fails && exit 1
[ -z "${MACKUP_KILLS_RUN:-}" ] || kill -TERM "$PPID"
exit 0
EOF

# The script's only sleep is the mackup heartbeat's. This one lasts 60s
# whatever it was asked for, so a run that waits on it is plainly slow, unless
# STUB_SLEEP says otherwise. Each start is recorded in $SLEEP_PIDS.
real_sleep="$(command -v sleep)" || fail "base utility 'sleep' is not on PATH"
cat >"$bin/sleep" <<EOF
#!/usr/bin/env bash
printf '%s\n' "\$\$" >>"\${SLEEP_PIDS:-/dev/null}"
exec "$real_sleep" "\${STUB_SLEEP:-60}"
EOF

cat >"$bin/mas" <<'EOF'
#!/usr/bin/env bash
. "$STUB_LIB"
stub_fails && exit 1
[ "${1:-}" = outdated ] && printf '1 Fake App (1.0 -> 2.0)\n2 Other App (3.0 -> 3.1)\n'
exit 0
EOF

# Drops the duration and runs the rest, so the wrapped tool's own stub logs.
cat >"$bin/timeout" <<'EOF'
#!/usr/bin/env bash
shift
exec "$@"
EOF

# CZ_SRC is the source path it reports, CZ_LOCAL_EDITS what the per-file
# `status --include=files` query prints, CZ_DRIFT what is still pending after
# an apply, and CZ_APPLY_CLOBBERS a file `apply` overwrites in place. Like the
# real repository, it has a script that runs on every apply, which a `status`
# that does not exclude scripts always lists.
cat >"$bin/chezmoi" <<'EOF'
#!/usr/bin/env bash
. "$STUB_LIB"
stub_fails && exit 1
case "${1:-}" in
source-path) printf '%s\n' "$CZ_SRC" ;;
status)
    case "${2:-}" in
    --include=files) [ -z "${CZ_LOCAL_EDITS:-}" ] || printf '%s\n' "$CZ_LOCAL_EDITS" ;;
    --exclude=scripts) [ -z "${CZ_DRIFT:-}" ] || printf '%s\n' "$CZ_DRIFT" ;;
    *)
        [ -z "${CZ_DRIFT:-}" ] || printf '%s\n' "$CZ_DRIFT"
        printf ' R .chezmoiscripts/every-apply.sh\n'
        ;;
    esac
    ;;
apply) [ -z "${CZ_APPLY_CLOBBERS:-}" ] || printf 'echo CLOBBERED\nexit 99\n' >"$CZ_APPLY_CLOBBERS" ;;
esac
exit 0
EOF

# Called as `git -C <dir> <subcommand> ...`. GIT_DIRTY is what `git status`
# prints for the chezmoi source tree, and GIT_AHEAD how many of its commits
# `git rev-list --count` finds unpushed.
cat >"$bin/git" <<'EOF'
#!/usr/bin/env bash
. "$STUB_LIB"
case "${3:-}" in
status) [ -z "${GIT_DIRTY:-}" ] || printf '%s\n' "$GIT_DIRTY" ;;
rev-list) printf '%s\n' "${GIT_AHEAD:-0}" ;;
esac
exit 0
EOF

# Arguments go to $CALLS like every stub; what arrives on stdin goes to
# $CURL_STDIN, so a test can tell which of the two carried a credential.
cat >"$bin/curl" <<'EOF'
#!/usr/bin/env bash
. "$STUB_LIB"
cat >>"$CURL_STDIN"
exit 0
EOF

chmod +x "$bin"/*

# ── harness ─────────────────────────────────────────────────────────

n=0
home=""
calls=""
out=""
rc=0
run_path="$bin:$sysbin"
script_under_test="$script"

make_home() {
    n=$((n + 1))
    home="$tmp/home.$n"
    calls="$home/calls.log"
    mkdir -p "$home/src"
    : >"$calls"
}

# path_without TOOL... — a PATH whose stub directory lacks those tools.
path_without() {
    local dir stub name missing skip
    n=$((n + 1))
    dir="$tmp/bin.$n"
    mkdir -p "$dir"
    for stub in "$bin"/*; do
        name="${stub##*/}"
        skip=0
        for missing in "$@"; do
            [ "$missing" != "$name" ] || skip=1
        done
        [ "$skip" -eq 1 ] || ln -s "$stub" "$dir/$name"
    done
    printf '%s:%s' "$dir" "$sysbin"
}

# run_in_home [VAR=value ...] — run the script in the current $home with only
# the given variables added to an empty environment. Sets $out and $rc.
run_in_home() {
    set +e
    out="$(env -i HOME="$home" PATH="$run_path" TERM=dumb \
        STUB_LIB="$tmp/stub-lib.sh" CALLS="$calls" CZ_SRC="$home/src" \
        CURL_STDIN="$home/curl-stdin" "$@" bash "$script_under_test" 2>&1)"
    rc=$?
    set -e
}

# run [VAR=value ...] — the same, in a fresh $home.
run() {
    make_home
    run_in_home "$@"
}

called() { grep -Fxq -- "$1" "$calls"; }

expect_call() {
    called "$1" || fail "$2: expected the call '$1'; calls were:
$(cat "$calls")"
}

refute_call() {
    ! called "$1" || fail "$2: unexpected call '$1'"
}

line_of() { awk -v want="$1" '$0 == want { print NR; exit }' "$calls"; }

# expect_order LABEL CALL... — every call happened, in this order.
expect_order() {
    local label="$1" previous=0 current call
    shift
    for call in "$@"; do
        expect_call "$call" "$label"
        current="$(line_of "$call")"
        [ "$current" -gt "$previous" ] || fail "$label: '$call' ran out of order; calls were:
$(cat "$calls")"
        previous="$current"
    done
}

expect_out() {
    grep -Fq -- "$1" <<<"$out" || fail "$2: output lacks '$1'; output was:
$out"
}

refute_out() {
    ! grep -Fq -- "$1" <<<"$out" || fail "$2: output must not contain '$1'"
}

status_line() { sed -n 's/^status:  //p' "$home/.log/updateMac/status.txt"; }

expect_status() {
    local got
    got="$(status_line)"
    [ "$got" = "$1" ] || fail "$2: status.txt says '$got', expected '$1'"
}

expect_rc() {
    [ "$rc" -eq "$1" ] || fail "$2: exit code $rc, expected $1; output was:
$out"
}

# ── cases ───────────────────────────────────────────────────────────

echo "==> a clean run does every step once, in order, and reports SUCCESS"
SECONDS=0
run
expect_rc 0 "clean run"
expect_status "SUCCESS" "clean run"
expect_order "clean run" \
    "chezmoi git -- pull --autostash --rebase" \
    "chezmoi status --include=files --path-style=absolute" \
    "chezmoi apply" \
    "chezmoi status --exclude=scripts" \
    "mackup backup --force" \
    "mas upgrade" \
    "brew update" \
    "brew upgrade --formula" \
    "brew upgrade --cask" \
    "brew cleanup" \
    "brew bundle dump --force --file=$home/Brewfile" \
    "pipx upgrade-all"
expect_out "Finished updateMac.sh [SUCCESS]" "clean run"
grep -q '^chezmoi re-add' "$calls" && fail "clean run: re-add ran with nothing edited on this Mac"
grep -Eq '^caffeinate -dimsu -w [0-9]+$' "$calls" ||
    fail "clean run: the script did not keep the Mac awake for its own PID"
grep -q '^curl ' "$calls" && fail "clean run: Pushover was called with no credentials configured"
[ -L "$home/.log/updateMac/latest.log" ] || fail "clean run: latest.log is not a symlink"
grep -Fq "Finished updateMac.sh [SUCCESS]" "$home/.log/updateMac/latest.log" ||
    fail "clean run: the per-run log does not hold the run's output"
# The stubbed sleep lasts 60s. A run that waits for the mackup heartbeat's
# sleep after the backup has finished shows up here as a minute, not a second.
[ "$SECONDS" -lt 30 ] || fail "clean run took ${SECONDS}s: something outlived its step"

echo "==> a failed formula upgrade fails the run, and the later steps still run"
run FAIL_ON="brew upgrade --formula"
expect_rc 1 "formula failure"
expect_status "FAILED (1 step(s): brew upgrade --formula)" "formula failure"
expect_call "brew cleanup" "formula failure"
expect_call "pipx upgrade-all" "formula failure"
expect_out "ERROR: updateMac.sh completed with failures: brew upgrade --formula" "formula failure"

echo "==> a failed cask upgrade and a failed mas upgrade only warn"
run FAIL_ON="brew upgrade --cask;mas upgrade"
expect_rc 0 "flaky steps"
expect_status "SUCCESS" "flaky steps"
expect_out "WARNING: 'brew upgrade --cask' had failures" "flaky steps"
expect_out "WARNING: 'mas upgrade' failed or upgraded nothing" "flaky steps"

echo "==> every step that means real breakage is named in the result"
while IFS='|' read -r failing reported; do
    run FAIL_ON="$failing"
    expect_rc 1 "'$failing' failing"
    expect_status "FAILED (1 step(s): $reported)" "'$failing' failing"
    expect_call "pipx upgrade-all" "'$failing' failing"
done <<'EOF'
chezmoi git|chezmoi git pull
chezmoi apply|chezmoi apply
mackup backup|mackup backup
brew update|brew update
brew cleanup|brew cleanup
brew bundle dump|brew bundle dump
EOF
run FAIL_ON="pipx upgrade-all"
expect_rc 1 "pipx failing"
expect_status "FAILED (1 step(s): pipx upgrade-all)" "pipx failing"

echo "==> several failures are all reported"
run FAIL_ON="brew update;mackup backup"
expect_rc 1 "two failures"
expect_status "FAILED (2 step(s): mackup backup brew update)" "two failures"

echo "==> a dirty chezmoi source tree skips re-add and apply, and fails the run"
run GIT_DIRTY=" M Taskfile.yml"
expect_rc 1 "dirty source"
expect_status "FAILED (1 step(s): chezmoi re-add/apply skipped (dirty source tree))" "dirty source"
expect_call "chezmoi git -- pull --autostash --rebase" "dirty source"
grep -q '^chezmoi re-add' "$calls" && fail "dirty source: re-add ran against a dirty source tree"
refute_call "chezmoi apply" "dirty source"
expect_out " M Taskfile.yml" "dirty source"
expect_call "mackup backup --force" "dirty source"
# An edit to ~/Brewfile was not captured, so the dump must not overwrite it.
grep -q '^brew bundle dump' "$calls" && fail "dirty source: the Brewfile was dumped over edits this run did not capture"
expect_out "WARNING: skipping 'brew bundle dump'" "dirty source"
expect_call "brew cleanup" "dirty source"

echo "==> only files edited on this Mac are re-added, by name, before apply"
make_home
# Status lines as chezmoi prints them: an M in the first column is an edit made
# here; a blank first column is an update still to be applied from the source.
edits="MM $home/Brewfile
 M $home/.claude/hooks/git-merge-guard.py
M  $home/.config/some app/settings.json
DA $home/.gone"
run_in_home CZ_LOCAL_EDITS="$edits"
expect_rc 0 "local edits"
expect_order "local edits" \
    "chezmoi git -- pull --autostash --rebase" \
    "chezmoi status --include=files --path-style=absolute" \
    "chezmoi re-add -- $home/Brewfile $home/.config/some app/settings.json" \
    "chezmoi apply"
refute_call "chezmoi re-add" "local edits"
grep -Fq "git-merge-guard.py" "$calls" &&
    fail "local edits: a file only the source changed was re-added, which would revert the merged change"
grep -Fq ".gone" "$calls" && fail "local edits: a file deleted on this Mac was passed to re-add"
expect_out "Re-adding 2 file(s) edited on this Mac:" "local edits"

echo "==> a failed re-add fails the run"
make_home
run_in_home CZ_LOCAL_EDITS="MM $home/Brewfile" FAIL_ON="chezmoi re-add"
expect_rc 1 "re-add failing"
expect_status "FAILED (1 step(s): chezmoi re-add)" "re-add failing"
expect_call "chezmoi apply" "re-add failing"
grep -q '^brew bundle dump' "$calls" && fail "re-add failing: the Brewfile was dumped over edits this run did not capture"

echo "==> when local edits cannot be listed, nothing is re-added or applied"
run FAIL_ON="chezmoi status --include"
expect_rc 1 "status failing"
expect_status "FAILED (1 step(s): chezmoi status)" "status failing"
grep -q '^chezmoi re-add' "$calls" && fail "status failing: re-add ran without knowing what was edited"
refute_call "chezmoi apply" "status failing"
expect_call "mackup backup --force" "status failing"
grep -q '^brew bundle dump' "$calls" && fail "status failing: the Brewfile was dumped over edits this run did not capture"

echo "==> drift left after the sync fails the run"
run CZ_DRIFT=" M .zshrc"
expect_rc 1 "drift"
expect_status "FAILED (1 step(s): chezmoi drift after sync)" "drift"
expect_out "ERROR: chezmoi still reports drift after sync" "drift"

echo "==> a drift check that cannot run fails the run"
run FAIL_ON="chezmoi status --exclude"
expect_rc 1 "drift check failing"
expect_status "FAILED (1 step(s): chezmoi drift check)" "drift check failing"

echo "==> commits left unpushed in the chezmoi source fail the run"
run GIT_AHEAD=2
expect_rc 1 "unpushed commits"
expect_status "FAILED (1 step(s): chezmoi unpushed commits)" "unpushed commits"
expect_out "holds 2 commit(s) that are not pushed" "unpushed commits"

echo "==> the heartbeat stops by itself when the run is killed"
make_home
set +e
env -i HOME="$home" PATH="$run_path" TERM=dumb \
    STUB_LIB="$tmp/stub-lib.sh" CALLS="$calls" CZ_SRC="$home/src" \
    CURL_STDIN="$home/curl-stdin" SLEEP_PIDS="$home/sleep-pids" STUB_SLEEP=1 \
    MACKUP_KILLS_RUN=1 bash "$script_under_test" >"$home/out.txt" 2>&1
rc=$?
set -e
expect_rc 143 "killed run"
: >>"$home/sleep-pids"
# Any sleep already started ends within a second. A heartbeat that is still
# looping keeps starting new ones.
sleep 3
sleeps_then="$(wc -l <"$home/sleep-pids")"
sleep 2
sleeps_now="$(wc -l <"$home/sleep-pids")"
[ "$sleeps_then" -eq "$sleeps_now" ] ||
    fail "killed run: the mackup heartbeat kept running after the run was killed"

echo "==> an uninitialized chezmoi is skipped, not failed"
run CZ_SRC="$tmp/no-such-source"
expect_rc 0 "uninitialized chezmoi"
expect_out "WARNING: chezmoi not installed or not initialized" "uninitialized chezmoi"
refute_call "chezmoi git -- pull --autostash --rebase" "uninitialized chezmoi"
refute_call "chezmoi apply" "uninitialized chezmoi"

echo "==> optional tools that are not installed are skipped with a warning"
run_path="$(path_without chezmoi mackup mas pipx terminal-notifier caffeinate curl)"
run
run_path="$bin:$sysbin"
expect_rc 0 "missing tools"
expect_status "SUCCESS" "missing tools"
expect_out "WARNING: chezmoi not installed or not initialized" "missing tools"
expect_out "WARNING: mackup not installed" "missing tools"
expect_out "WARNING: mas not installed" "missing tools"
expect_out "WARNING: pipx not installed" "missing tools"
expect_call "brew upgrade --formula" "missing tools"

echo "==> Pushover credentials from the default env file reach curl on stdin only"
mkdir -p "$tmp/xdg/updateMac"
printf 'PUSHOVER_TOKEN=tok-SECRET\nPUSHOVER_USER=usr-SECRET\n' >"$tmp/xdg/updateMac/env"
run XDG_CONFIG_HOME="$tmp/xdg"
expect_rc 0 "pushover"
expect_call "curl -s -o /dev/null --max-time 15 --config - https://api.pushover.net/1/messages.json" "pushover"
grep -Fq "SECRET" "$calls" && fail "pushover: a credential was passed to curl as an argument"
refute_out "SECRET" "pushover"
for expected in \
    'form-string = "token=tok-SECRET"' \
    'form-string = "user=usr-SECRET"' \
    'form-string = "priority=0"' \
    'form-string = "priority=-2"'; do
    grep -Fxq -- "$expected" "$home/curl-stdin" ||
        fail "pushover: curl's stdin lacks the line '$expected'"
done
grep -Eq '^form-string = "message=Finished updateMac\.sh \[SUCCESS\]\. Time elapsed: [0-9]+ seconds\."$' "$home/curl-stdin" ||
    fail "pushover: no final SUCCESS message was sent"

echo "==> a failed run is pushed at high priority, and odd credential characters are escaped"
printf '%s\n' "PUSHOVER_TOKEN='a\"b\\c'" "PUSHOVER_USER=usr" >"$tmp/quoted.env"
run UPDATE_MAC_ENV="$tmp/quoted.env" FAIL_ON="brew update"
expect_rc 1 "pushover failure"
grep -Fxq -- 'form-string = "token=a\"b\\c"' "$home/curl-stdin" ||
    fail "pushover failure: the token was not escaped for curl's config syntax; stdin was:
$(cat "$home/curl-stdin")"
grep -Fxq -- 'form-string = "priority=1"' "$home/curl-stdin" ||
    fail "pushover failure: the failure was not sent at high priority"

echo "==> DEBUG tracing covers the run but never the credentials"
run XDG_CONFIG_HOME="$tmp/xdg" DEBUG=1
expect_rc 0 "debug trace"
grep -Eq '^\++ brew update$' <<<"$out" || fail "debug trace: DEBUG=1 did not trace the run's commands"
refute_out "SECRET" "debug trace"
grep -Fq "SECRET" "$home/.log/updateMac/latest.log" &&
    fail "debug trace: a credential was traced into the run log"
grep -Fxq -- 'form-string = "token=tok-SECRET"' "$home/curl-stdin" ||
    fail "debug trace: the credentials no longer reach curl"
# Tracing has to come back on after each credential step, not just the first.
grep -Eq '^\++ pipx upgrade-all$' <<<"$out" || fail "debug trace: tracing stayed off after a Pushover call"

echo "==> credentials set in the environment work without an env file"
run PUSHOVER_TOKEN=env-tok PUSHOVER_USER=env-usr
expect_rc 0 "pushover from environment"
grep -Fxq -- 'form-string = "token=env-tok"' "$home/curl-stdin" ||
    fail "pushover from environment: the token did not reach curl"

echo "==> only the 30 newest run logs are kept"
make_home
mkdir -p "$home/.log/updateMac"
for day in 01 02 03 04 05 06 07 08 09 10 11 12 13 14 15 16 17 18 19 20 \
    21 22 23 24 25 26 27 28 29 30 31; do
    : >"$home/.log/updateMac/2020-01-${day}T00-00-00.log"
done
for day in 01 02 03 04; do
    : >"$home/.log/updateMac/2020-02-${day}T00-00-00.log"
done
run_in_home
expect_rc 0 "log pruning"
kept="$(find "$home/.log/updateMac" -maxdepth 1 -type f -name '[0-9]*.log' | wc -l | tr -d ' ')"
[ "$kept" -eq 30 ] || fail "log pruning: $kept run logs kept, expected 30"
[ ! -e "$home/.log/updateMac/2020-01-06T00-00-00.log" ] ||
    fail "log pruning: an old log outside the newest 30 survived"
[ -e "$home/.log/updateMac/2020-01-07T00-00-00.log" ] ||
    fail "log pruning: a log inside the newest 30 was deleted"
[ -e "$(readlink "$home/.log/updateMac/latest.log")" ] ||
    fail "log pruning: this run's own log was pruned"

echo "==> a run survives chezmoi apply replacing the script itself"
mkdir -p "$tmp/self"
cp "$script" "$tmp/self/updateMac.sh"
script_under_test="$tmp/self/updateMac.sh"
run CZ_APPLY_CLOBBERS="$tmp/self/updateMac.sh"
script_under_test="$script"
grep -Fxq "echo CLOBBERED" "$tmp/self/updateMac.sh" ||
    fail "self-replacement: the fixture never overwrote the running script"
expect_rc 0 "self-replacement"
expect_status "SUCCESS" "self-replacement"
refute_out "CLOBBERED" "self-replacement"
expect_call "pipx upgrade-all" "self-replacement"

echo "==> the script depends on nothing outside this repository"
for stale in harmon-ops BrewfileSuperset 'machines/' contentImage; do
    ! grep -Fq -- "$stale" "$script" ||
        fail "the script still mentions '$stale', which only existed in harmon-ops"
done
awk 'NR <= 20 && $0 == "# @raycast.schemaVersion 1" { found = 1 } END { exit !found }' "$script" ||
    fail "the Raycast script-command header is missing from the top of the script"

echo "update-mac tests passed"
