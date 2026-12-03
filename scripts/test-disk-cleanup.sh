#!/usr/bin/env bash
# test-disk-cleanup.sh — behavioral test for the chezmoi-managed disk cleanup
# script (dot_local/bin/executable_disk-cleanup.sh). Run via
# `task test:disk-cleanup`.
#
# The script under test deletes caches, so it never sees the real $HOME or a
# real tool: HOME is a throwaway fixture, PATH is the stub directory plus the
# system directories (stubs shadow anything there, e.g. macOS's own xcrun,
# qlmanage, tmutil and pgrep), and every external tool the script drives is a
# stub that only logs its arguments. `uname` and `id` are stubbed too, so the
# macOS-only, non-root script runs on a Linux CI runner and as root in a
# container. Every run is self-contained under per-run mktemp paths.
set -euo pipefail

exec </dev/null

repo="$(git rev-parse --show-toplevel)"
script="$repo/dot_local/bin/executable_disk-cleanup.sh"
python="$(command -v python3 || true)"

fail() {
    echo "TEST FAIL: $*" >&2
    exit 1
}

tmp="$(mktemp -d "${TMPDIR:-/tmp}/disk-cleanup-test.XXXXXX")"
trap 'chmod -R u+w "$tmp" 2>/dev/null || true; rm -rf "$tmp"' EXIT
bin="$tmp/bin"
mkdir -p "$bin"

# ── stubs ───────────────────────────────────────────────────────────

# Every tool the script runs logs "<tool> <args> [NO_AUTOREMOVE=<value>]" to
# $CALLS. FAIL_TOOL=<name> makes that tool exit 1.
for tool in brew uv pnpm npm mise conda go qlmanage; do
    cat >"$bin/$tool" <<'EOF'
#!/usr/bin/env bash
name="${0##*/}"
extra=""
[ "$name" = brew ] && extra=" NO_AUTOREMOVE=${HOMEBREW_NO_AUTOREMOVE:-unset}"
printf '%s %s%s\n' "$name" "$*" "$extra" >>"$CALLS"
[ "${FAIL_TOOL:-}" = "$name" ] && exit 1
exit 0
EOF
done

# The context is "fake"; mutations are logged with their full arguments so the
# tests can require every one to name it.
cat >"$bin/docker" <<'EOF'
#!/usr/bin/env bash
all="$*"
[ "${1:-}" = --context ] && shift 2
case "$1 ${2:-}" in
"context inspect") printf 'unix://%s\n' "$DOCKER_SOCK"; exit 0 ;;
"context show") echo fake; exit 0 ;;
"info "*) exit 0 ;;
"buildx version") exit 0 ;;
"ps --all")
    # Stopped containers (a read, so not logged); a non-ID line is ignored.
    printf 'c0ffee01\told-devcontainer\tmcr/devcontainers/base\tExited (0) 3 weeks ago\n'
    printf 'WARNING: not a container line\n'
    exit 0
    ;;
esac
printf 'docker %s\n' "$all" >>"$CALLS"
exit 0
EOF

# `simctl runtime delete ... --dry-run` is a read: it prints a candidate and
# is not logged.
cat >"$bin/xcrun" <<'EOF'
#!/usr/bin/env bash
[ "$1" = --find ] && exit 0
case " $* " in
*" runtime delete "*" --dry-run "*)
    # Real simctl exits 2 with this text when nothing matches.
    if [ "${SIM_RUNTIMES:-old}" = none ]; then
        echo "No matching images found to delete" >&2
        exit 2
    fi
    echo "Would delete: iOS 17.0 (21A328) - 4F1A0D3E-0000-0000-0000-000000000000"
    exit 0
    ;;
esac
printf 'xcrun %s\n' "$*" >>"$CALLS"
exit 0
EOF

# Mirrors macOS pgrep: without -a it excludes its own ancestors, so launchd
# (everyone's ancestor) is found only with -a, and never when PGREP_HIDDEN=1.
# -x <name> matches names in PGREP_RUNNING (comma-separated); -f <pattern>
# matches substrings of the command lines in PGREP_CMDLINES (comma-separated),
# and of PGREP_ANCESTOR_CMDLINES (our ancestors) only with -a.
cat >"$bin/pgrep" <<'EOF'
#!/usr/bin/env bash
ancestors=0 full=0
while [ "$#" -gt 1 ]; do
    case "$1" in
    -a) ancestors=1 ;;
    -f) full=1 ;;
    esac
    shift
done
target="${1:-}"
# PGREP_LATE=<name>:<n> — <name> starts running after its first <n> lookups
# (e.g. an app launched while the script waits at a prompt).
if [ -n "${PGREP_LATE:-}" ] && [ "$target" = "${PGREP_LATE%%:*}" ]; then
    counter="$CALLS.pgrep-late"
    seen="$(cat "$counter" 2>/dev/null || echo 0)"
    echo "$((seen + 1))" >"$counter"
    [ "$seen" -ge "${PGREP_LATE##*:}" ] && exit 0
    exit 1
fi
if [ "$full" = 1 ]; then
    case ",${PGREP_CMDLINES:-}," in *"$target"*) exit 0 ;; esac
    if [ "$ancestors" = 1 ]; then
        case ",${PGREP_ANCESTOR_CMDLINES:-}," in *"$target"*) exit 0 ;; esac
    fi
    exit 1
fi
if [ "$target" = launchd ]; then
    [ "${PGREP_HIDDEN:-0}" = 1 ] && exit 1
    [ "$ancestors" = 1 ] && exit 0
    exit 1
fi
case ",${PGREP_RUNNING:-}," in *",$target,"*) exit 0 ;; esac
exit 1
EOF

# Lists two Time Machine snapshots and a macOS update snapshot (reads are not
# logged); every other subcommand is logged.
cat >"$bin/tmutil" <<'EOF'
#!/usr/bin/env bash
if [ "${1:-}" = listlocalsnapshots ]; then
    if [ "${TMUTIL_FAIL:-0}" = 1 ]; then
        echo "Failed to list snapshots: Operation not permitted" >&2
        exit 1
    fi
    printf 'Snapshots for disk /:\n'
    printf 'com.apple.TimeMachine.2026-11-30-120000.local\n'
    printf 'com.apple.os.update-0A1B2C3D4E5F\n'
    printf 'com.apple.TimeMachine.2026-12-01-000000.local\n'
    exit 0
fi
printf 'tmutil %s\n' "$*" >>"$CALLS"
exit 0
EOF

# A container's metadata plist holds its bundle identifier as plain text in
# the fixture; this stands in for `plutil -extract MCMMetadataIdentifier raw`.
cat >"$bin/plutil" <<'EOF'
#!/usr/bin/env bash
[ "${1:-}" = -extract ] && [ "${2:-}" = MCMMetadataIdentifier ] || exit 1
eval "file=\${$#}"
cat -- "$file"
EOF

cat >"$bin/uname" <<'EOF'
#!/usr/bin/env bash
echo "${FAKE_OS:-Darwin}"
EOF

cat >"$bin/id" <<'EOF'
#!/usr/bin/env bash
echo "${FAKE_UID:-501}"
EOF

chmod +x "$bin"/*

# ── fixture ─────────────────────────────────────────────────────────

old() { touch -t 202001010000 "$@"; }

# Fresh fixture home for each case.
make_home() {
    home="$tmp/home.$1"
    calls="$tmp/calls.$1"
    : >"$calls"
    local c="$home/Library/Caches"
    mkdir -p \
        "$c/pip" "$c/pnpm" "$c/node-gyp" "$c/typescript" "$c/virtualenv" "$c/puccinialin" \
        "$c/com.microsoft.VSCode.ShipIt" "$c/notion-updater" "$c/com.apple.dt.Xcode" \
        "$c/Google/Chrome" "$c/Firefox" "$c/Mozilla" "$c/Arc" "$c/company.thebrowser.Browser" \
        "$c/Dia" "$c/Steam" "$c/CloudKit" \
        "$home/.npm/_npx/oldidle" "$home/.npm/_npx/inuse" "$home/.npm/_npx/fresh" \
        "$home/.cargo/registry/cache" "$home/.cargo/registry/src" \
        "$home/.cargo/registry/index" "$home/.cargo/git/checkouts" "$home/.cargo/bin" \
        "$home/Library/Developer/Xcode/DerivedData/App" \
        "$home/Library/Developer/Xcode/iOS DeviceSupport/18.0" \
        "$home/Library/Developer/Xcode/Archives/App" \
        "$home/Library/Developer/CoreSimulator/Caches" \
        "$home/Library/iTunes/iPhone Software Updates" \
        "$home/Library/Application Support/Steam/steamapps/common/Game" \
        "$home/Library/Application Support/Steam/depotcache" \
        "$home/Library/Application Support/MobileSync/Backup/device" \
        "$home/Library/Logs/DiagnosticReports" \
        "$home/.codex/sessions" "$home/.claude/projects" "$home/.ollama/models" \
        "$home/.cache/uv" "$home/.cache/huggingface" "$home/.Trash" "$home/Downloads" \
        "$home/git/project/node_modules" \
        "$home/.gradle/caches/modules-2" "$home/.gradle/wrapper/dists"
    local d
    for d in "$c"/* "$c/Google/Chrome" "$home/.codex/sessions" "$home/.ollama/models" \
        "$home/Library/Application Support/Steam/steamapps/common/Game" \
        "$home/Library/Developer/Xcode/Archives/App" \
        "$home/Library/Application Support/MobileSync/Backup/device" \
        "$home/.cargo/bin" "$home/git/project/node_modules" "$home/Downloads" "$home/.Trash" \
        "$home/.gradle/caches/modules-2" "$home/.gradle/wrapper/dists"; do
        echo data >"$d/file"
    done
    # Overcast's Mac app container (found by bundle ID) and one of its
    # extensions' containers, which shares the partial-download layout.
    local oc="$home/Library/Containers/OC-APP/Data" ext="$home/Library/Containers/OC-WIDGET/Data"
    local sess="Library/Caches/com.apple.nsurlsessiond/Downloads/fm.overcast.overcast"
    mkdir -p "$oc/Documents" "$oc/tmp/Stratotanker.OCDownloader" "$oc/$sess" "$ext/$sess"
    echo fm.overcast.overcast >"$home/Library/Containers/OC-APP/.com.apple.containermanagerd.metadata.plist"
    echo fm.overcast.overcast.widget >"$home/Library/Containers/OC-WIDGET/.com.apple.containermanagerd.metadata.plist"
    echo episode >"$oc/Documents/1039560538534212.mp3"
    echo db >"$oc/Documents/db.sqlite"
    echo part >"$oc/tmp/Stratotanker.OCDownloader/old.part"
    echo part >"$oc/$sess/CFNetworkDownload_old.tmp"
    echo part >"$oc/$sess/CFNetworkDownload_new.tmp"
    echo part >"$ext/$sess/CFNetworkDownload_old.tmp"
    old "$oc/Documents/1039560538534212.mp3" "$oc/tmp/Stratotanker.OCDownloader/old.part" \
        "$oc/$sess/CFNetworkDownload_old.tmp" "$ext/$sess/CFNetworkDownload_old.tmp"
    old "$home/.npm/_npx/oldidle" "$home/.npm/_npx/inuse"
    echo old >"$home/Library/Logs/DiagnosticReports/old.crash"
    old "$home/Library/Logs/DiagnosticReports/old.crash"
    echo new >"$home/Library/Logs/DiagnosticReports/new.crash"
    mkdir -p "$home/.cache/devkit-verify-tmp-l1" "$home/.cache/harmon-init-verify-tmp-2"
    echo x >"$home/.cache/devkit-verify-tmp-l1/f"
    old "$home/.cache/devkit-verify-tmp-l1/f" "$home/.cache/devkit-verify-tmp-l1"
    echo x >"$home/.cache/harmon-init-verify-tmp-2/f" # fresh: must survive
    # A cache path that is a symlink must never be followed or removed.
    mkdir -p "$tmp/outside.$1"
    echo precious >"$tmp/outside.$1/keep"
    ln -s "$tmp/outside.$1" "$c/typescript.link"
    rm -rf "$c/virtualenv"
    ln -s "$tmp/outside.$1" "$c/virtualenv"
}

# run_cleanup <case> [args...] — sets $out and $rc.
run_cleanup() {
    local name="$1"
    shift
    make_home "$name"
    "${SETUP:-true}"
    rc=0
    out="$(env -i HOME="$home" PATH="$bin:/usr/bin:/bin:/usr/sbin:/sbin" CALLS="$calls" \
        DOCKER_SOCK="${DOCKER_SOCK:-$tmp/no.sock}" PGREP_RUNNING="${PGREP_RUNNING:-}" \
        PGREP_HIDDEN="${PGREP_HIDDEN:-0}" PGREP_CMDLINES="${PGREP_CMDLINES:-}" \
        PGREP_LATE="${PGREP_LATE:-}" TMUTIL_FAIL="${TMUTIL_FAIL:-0}" \
        PGREP_ANCESTOR_CMDLINES="${PGREP_ANCESTOR_CMDLINES:-}" FAIL_TOOL="${FAIL_TOOL:-}" \
        SIM_RUNTIMES="${SIM_RUNTIMES:-old}" \
        FAKE_OS="${FAKE_OS:-Darwin}" FAKE_UID="${FAKE_UID:-501}" \
        bash "$script" "$@" 2>&1)" || rc=$?
}

called() { grep -qxF -- "$1" "$calls" || fail "[$case] expected call: $1"$'\n'"$(cat "$calls")"; }
not_called() {
    if grep -qE -- "$1" "$calls"; then
        fail "[$case] unexpected call matching /$1/:"$'\n'"$(cat "$calls")"
    fi
}
gone() { [ ! -e "$home/$1" ] || fail "[$case] expected removed: ~/$1"; }
kept() { [ -e "$home/$1" ] || fail "[$case] expected kept: ~/$1"; }

# Paths no level may ever touch.
assert_protected() {
    local p
    for p in .codex/sessions/file .claude/projects .ollama/models/file .cache/huggingface \
        "Library/Application Support/Steam/steamapps/common/Game/file" \
        "Library/Developer/Xcode/Archives/App/file" \
        "Library/Application Support/MobileSync/Backup/device/file" \
        Library/Caches/CloudKit/file .cargo/registry/index .cargo/bin/file \
        git/project/node_modules/file Downloads/file .Trash/file \
        Library/Logs/DiagnosticReports/new.crash .cache/harmon-init-verify-tmp-2/f \
        .gradle/wrapper/dists/file Library/Containers/OC-APP/Data/Documents/1039560538534212.mp3 \
        Library/Containers/OC-APP/Data/Documents/db.sqlite "$OC_SESSION/CFNetworkDownload_new.tmp" \
        "Library/Containers/OC-WIDGET/Data/${OC_SESSION#*/Data/}/CFNetworkDownload_old.tmp"; do
        kept "$p"
    done
    [ -f "$tmp/outside.$case/keep" ] || fail "[$case] followed a symlink out of the cache dir"
    [ -L "$home/Library/Caches/virtualenv" ] || fail "[$case] removed a symlinked cache path"
}

OC_SESSION="Library/Containers/OC-APP/Data/Library/Caches/com.apple.nsurlsessiond/Downloads/fm.overcast.overcast"
OC_DOWNLOADER="Library/Containers/OC-APP/Data/tmp/Stratotanker.OCDownloader"

# run_tty <case> <answers> [args...] — like run_cleanup, but on a pseudo-
# terminal that answers each level-4 prompt: <answers> is "<title word>=<y|n>,..."
# matched against the step's "==> [L4] <title>" header; unmatched prompts get n.
cat >"$tmp/pty-run.py" <<'PYEOF'
import os, pty, re, select, sys, time
answers = [kv.split("=", 1) for kv in os.environ.pop("ANSWERS", "").split(",") if "=" in kv]
pid, fd = pty.fork()
if pid == 0:
    os.execvp(sys.argv[1], sys.argv[1:])
buf, done, deadline = "", 0, time.time() + 120
while True:
    if time.time() > deadline:
        os.kill(pid, 9)
        sys.stdout.write("\npty-run: timed out waiting for the script\n")
        sys.exit(124)
    ready, _, _ = select.select([fd], [], [], 1)
    if not ready:
        continue
    try:
        data = os.read(fd, 4096)
    except OSError:
        break
    if not data:
        break
    text = data.decode(errors="replace")
    sys.stdout.write(text)
    buf += text
    while True:
        at = buf.find("[y/N] ", done)
        if at < 0:
            break
        titles = re.findall(r"==> \[L4\] ([^\r\n]*)", buf[:at])
        title = titles[-1] if titles else ""
        reply = next((a for k, a in answers if k in title), "n")
        os.write(fd, (reply + "\n").encode())
        done = at + 6
_, status = os.waitpid(pid, 0)
sys.exit(os.waitstatus_to_exitcode(status))
PYEOF

run_tty() {
    local name="$1" answers="$2"
    shift 2
    make_home "$name"
    "${SETUP:-true}"
    rc=0
    out="$(env -i HOME="$home" PATH="$bin:/usr/bin:/bin:/usr/sbin:/sbin" CALLS="$calls" \
        DOCKER_SOCK="${DOCKER_SOCK:-$tmp/no.sock}" PGREP_RUNNING="${PGREP_RUNNING:-}" \
        PGREP_HIDDEN=0 ANSWERS="$answers" FAKE_OS=Darwin FAKE_UID=501 \
        "$python" -I "$tmp/pty-run.py" bash "$script" "$@" 2>&1)" || rc=$?
}

# A real unix socket stands in for a running Docker daemon.
# Bound relative to its directory: AF_UNIX caps the path string at ~104 bytes.
live_sock="$tmp/d.sock"
docker_live=0
if [ -n "$python" ] && "$python" -c 'import os, socket, sys
os.chdir(sys.argv[1])
socket.socket(socket.AF_UNIX).bind("d.sock")' "$tmp" 2>/dev/null; then
    docker_live=1
fi

# ── cases ───────────────────────────────────────────────────────────

echo "==> level 1 (default): tool GC commands and stale scratch only"
case=level1
DOCKER_SOCK="$live_sock" run_cleanup "$case"
[ "$rc" -eq 0 ] || fail "[$case] exit $rc"$'\n'"$out"
called "brew cleanup NO_AUTOREMOVE=1"
called "uv cache prune"
called "pnpm store prune"
called "npm cache verify"
called "mise cache prune"
called "conda clean --tarballs --logfiles --yes"
called "xcrun simctl delete unavailable"
if [ "$docker_live" -eq 1 ]; then
    called "docker --context fake image prune --force"
    called "docker --context fake buildx prune --builder fake --force --filter until=720h"
fi
not_called '--all|--prune=all|uv cache clean|clean --force|autoremove|modcache|qlmanage|go clean'
gone .cache/devkit-verify-tmp-l1
for p in Library/Caches/pip Library/Caches/pnpm .npm/_npx/oldidle Library/Developer/Xcode/DerivedData \
    "Library/Developer/Xcode/iOS DeviceSupport" Library/Caches/Google/Chrome Library/Caches/Steam \
    Library/Logs/DiagnosticReports/old.crash Library/Caches/com.microsoft.VSCode.ShipIt; do
    kept "$p"
done
assert_protected

echo "==> level 2: rebuildable caches go, level-3 targets stay"
case=level2
DOCKER_SOCK="$live_sock" PGREP_ANCESTOR_CMDLINES="node $tmp/home.level2/.npm/_npx/inuse/node_modules/.bin/agent" \
    run_cleanup "$case" --level 2
[ "$rc" -eq 0 ] || fail "[$case] exit $rc"$'\n'"$out"
called "brew cleanup --prune=all NO_AUTOREMOVE=1"
called "uv cache clean"
called "npm cache clean --force"
called "conda clean --index-cache --tarballs --tempfiles --logfiles --yes"
called "go clean -cache"
called "qlmanage -r cache"
[ "$docker_live" -eq 0 ] || called "docker --context fake buildx prune --builder fake --force --all"
not_called 'image prune --all|autoremove|modcache|mise prune|conda clean --all|--packages'
for p in Library/Caches/pip Library/Caches/pnpm Library/Caches/node-gyp Library/Caches/puccinialin \
    .npm/_npx/oldidle .cargo/registry/cache .cargo/registry/src .cargo/git/checkouts \
    Library/Developer/Xcode/DerivedData Library/Caches/com.apple.dt.Xcode \
    Library/Developer/CoreSimulator/Caches "Library/iTunes/iPhone Software Updates" \
    Library/Caches/com.microsoft.VSCode.ShipIt Library/Caches/notion-updater \
    Library/Logs/DiagnosticReports/old.crash .gradle/caches; do
    gone "$p"
done
for p in "Library/Developer/Xcode/iOS DeviceSupport" Library/Caches/Google/Chrome Library/Caches/Steam \
    .npm/_npx/inuse .npm/_npx/fresh "$OC_DOWNLOADER/old.part" "$OC_SESSION/CFNetworkDownload_old.tmp"; do
    kept "$p"
done
assert_protected

echo "==> level 3: running apps keep their caches; brew autoremove may run"
case=level3
DOCKER_SOCK="$live_sock" PGREP_RUNNING="Arc,steam_osx" run_cleanup "$case" -3
[ "$rc" -eq 0 ] || fail "[$case] exit $rc"$'\n'"$out"
called "go clean -modcache"
called "brew autoremove NO_AUTOREMOVE=unset"
called "mise prune --tools --yes"
[ "$docker_live" -eq 0 ] || called "docker --context fake image prune --all --force"
not_called '^docker (image|buildx|builder)|builder prune' # pinned context, buildx only
not_called 'volume|container|system prune'
not_called 'tmutil|simctl runtime' # level-4 steps never run below level 4
kept "$OC_SESSION/CFNetworkDownload_old.tmp"
gone "Library/Developer/Xcode/iOS DeviceSupport"
gone Library/Caches/Google/Chrome
gone Library/Caches/Firefox
gone Library/Caches/Dia
kept Library/Caches/Arc/file
kept Library/Caches/company.thebrowser.Browser/file
kept Library/Caches/Steam/file
assert_protected

echo "==> dry run at level 3 changes nothing and runs no cleanup command"
case=dryrun
DOCKER_SOCK="$live_sock" run_cleanup "$case" --level=3 --dry-run
[ "$rc" -eq 0 ] || fail "[$case] exit $rc"$'\n'"$out"
[ ! -s "$calls" ] || fail "[$case] dry run invoked tools:"$'\n'"$(cat "$calls")"
kept .cache/devkit-verify-tmp-l1
kept Library/Caches/pip
kept "Library/Developer/Xcode/iOS DeviceSupport"
grep -q 'would run: uv cache clean' <<<"$out" || fail "[$case] dry run did not describe uv cache clean"
grep -q 'would remove ~/Library/Caches/pip' <<<"$out" || fail "[$case] dry run did not describe a removal"
assert_protected

echo "==> hidden process list: every app-guarded cache is kept"
case=hidden
PGREP_HIDDEN=1 run_cleanup "$case" --level 3
[ "$rc" -eq 0 ] || fail "[$case] exit $rc"$'\n'"$out"
for p in Library/Developer/Xcode/DerivedData "Library/Developer/Xcode/iOS DeviceSupport" \
    Library/Caches/Google/Chrome Library/Caches/Firefox Library/Caches/Steam \
    Library/Caches/com.microsoft.VSCode.ShipIt .cargo/registry/cache .npm/_npx/oldidle \
    .gradle/caches/modules-2/file; do
    kept "$p"
done
gone Library/Caches/pip
assert_protected

echo "==> a running xcodebuild protects DerivedData like the Xcode app does"
case=xcodebuild
PGREP_RUNNING="xcodebuild" run_cleanup "$case" --level 3
[ "$rc" -eq 0 ] || fail "[$case] exit $rc"$'\n'"$out"
kept Library/Developer/Xcode/DerivedData/App
kept "Library/Developer/Xcode/iOS DeviceSupport/18.0"
gone Library/Caches/pip

echo "==> a symlinked parent never carries a removal outside \$HOME"
case=symparent
link_cargo_outside() {
    mkdir -p "$tmp/external-cargo/registry/src" "$tmp/external-cargo/git/checkouts"
    echo precious >"$tmp/external-cargo/registry/src/keep"
    rm -rf "$home/.cargo"
    ln -s "$tmp/external-cargo" "$home/.cargo"
}
SETUP=link_cargo_outside run_cleanup "$case" --level 2
[ "$rc" -eq 0 ] || fail "[$case] exit $rc"$'\n'"$out"
[ -f "$tmp/external-cargo/registry/src/keep" ] || fail "[$case] deleted through a symlinked ~/.cargo"
grep -q 'resolves outside' <<<"$out" || fail "[$case] did not report the refusal"
gone Library/Caches/pip

case=symlogs
link_logs_outside() {
    mkdir -p "$tmp/external-logs"
    echo precious >"$tmp/external-logs/old.log"
    old "$tmp/external-logs/old.log"
    rm -rf "$home/Library/Logs"
    ln -s "$tmp/external-logs" "$home/Library/Logs"
}
SETUP=link_logs_outside run_cleanup "$case" --level 2
[ "$rc" -eq 0 ] || fail "[$case] exit $rc"$'\n'"$out"
[ -f "$tmp/external-logs/old.log" ] || fail "[$case] swept logs through a symlinked ~/Library/Logs"

echo "==> an old log that cannot be deleted fails the step"
case=stucklog
lock_logs() {
    mkdir -p "$home/Library/Logs/locked"
    echo old >"$home/Library/Logs/locked/old.log"
    old "$home/Library/Logs/locked/old.log"
    chmod a-w "$home/Library/Logs/locked"
}
if [ "$(id -u)" -eq 0 ]; then
    echo "    (running as root: permissions cannot block deletion; case skipped)"
else
    SETUP=lock_logs run_cleanup "$case" --level 2
    chmod u+w "$home/Library/Logs/locked"
    [ "$rc" -eq 1 ] || fail "[$case] expected exit 1, got $rc"$'\n'"$out"
    grep -q 'could not be deleted' <<<"$out" || fail "[$case] stuck log not reported"
    grep -q -- '- Log files older than' <<<"$out" || fail "[$case] log step missing from failure summary"
    gone Library/Logs/DiagnosticReports/old.crash
fi

echo "==> no running Docker daemon: no docker command, never started"
case=nodocker
run_cleanup "$case" --level 3
[ "$rc" -eq 0 ] || fail "[$case] exit $rc"$'\n'"$out"
not_called '^docker'
grep -q 'skipped: no running local Docker daemon' <<<"$out" || fail "[$case] did not report the skip"

echo "==> a failing step is reported, later steps still run, exit is 1"
case=failing
FAIL_TOOL=brew run_cleanup "$case"
[ "$rc" -eq 1 ] || fail "[$case] expected exit 1, got $rc"$'\n'"$out"
called "xcrun simctl delete unavailable"
grep -q 'step(s) reported problems' <<<"$out" || fail "[$case] failure not summarized"

echo "==> --report sizes locations and changes nothing"
case=report
run_cleanup "$case" --report
[ "$rc" -eq 0 ] || fail "[$case] exit $rc"$'\n'"$out"
[ ! -s "$calls" ] || fail "[$case] report invoked tools:"$'\n'"$(cat "$calls")"
for label in "uv cache" "Xcode device support" "Codex sessions" "Time Machine local snapshots" \
    "Gradle caches" "Overcast partial downloads" "Overcast downloaded episodes" \
    "Largest in ~/Library/Caches"; do
    grep -qF "$label" <<<"$out" || fail "[$case] report is missing '$label'"
done
kept Library/Caches/pip
assert_protected

echo "==> a running Gradle daemon, in-process build or wrapper keeps the Gradle cache"
for cmdline in "java -cp gradle-daemon-main.jar org.gradle.launcher.daemon.bootstrap.GradleDaemon 8.10" \
    "java -cp gradle-launcher.jar org.gradle.launcher.GradleMain --no-daemon build" \
    "java -cp gradle-wrapper.jar org.gradle.wrapper.GradleWrapperMain build"; do
    case="gradle-${cmdline##*.}"
    case="${case%% *}"
    PGREP_CMDLINES="$cmdline" run_cleanup "$case" --level 2
    [ "$rc" -eq 0 ] || fail "[$case] exit $rc"$'\n'"$out"
    kept .gradle/caches/modules-2/file
    gone Library/Caches/pip
done

echo "==> level 4 without a terminal refuses before cleaning anything"
case=l4notty
DOCKER_SOCK="$live_sock" run_cleanup "$case" --level 4
[ "$rc" -eq 2 ] || fail "[$case] expected exit 2, got $rc"$'\n'"$out"
grep -q 'stdin is not a terminal' <<<"$out" || fail "[$case] refusal not explained"
[ ! -s "$calls" ] || fail "[$case] ran tools before refusing:"$'\n'"$(cat "$calls")"
kept Library/Caches/pip
kept "$OC_SESSION/CFNetworkDownload_old.tmp"

echo "==> level 4 --yes: every listed item goes, the never-list stays"
case=l4yes
DOCKER_SOCK="$live_sock" run_cleanup "$case" --level 4 --yes
[ "$rc" -eq 0 ] || fail "[$case] exit $rc"$'\n'"$out"
called "tmutil deletelocalsnapshots 2026-11-30-120000"
called "tmutil deletelocalsnapshots 2026-12-01-000000"
called "xcrun simctl runtime delete --notUsedSinceDays 90"
if [ "$docker_live" -eq 1 ]; then
    called "docker --context fake container rm c0ffee01"
    # The images those containers alone used are pruned after they go.
    [ "$(grep -n -- 'image prune --all --force' "$calls" | tail -n 1 | cut -d: -f1)" -gt \
        "$(grep -n -- 'container rm c0ffee01' "$calls" | cut -d: -f1)" ] ||
        fail "[$case] no image prune after the container removal"$'\n'"$(cat "$calls")"
fi
not_called 'os\.update|deletelocalsnapshots /|thinlocalsnapshots|sudo'
not_called 'volume|system prune|container prune|rm (-f|-v|--force|--volumes)|WARNING'
gone "$OC_DOWNLOADER/old.part"
gone "$OC_SESSION/CFNetworkDownload_old.tmp"
grep -q -- '--yes: proceeding' <<<"$out" || fail "[$case] --yes not reported"
grep -q 'caveat: ' <<<"$out" || fail "[$case] no caveat printed"
grep -q 'simulators that use them.*become unavailable' <<<"$out" ||
    fail "[$case] runtime caveat does not disclose the simulator data it orphans"
assert_protected

echo "==> level 4 dry run needs no terminal, lists candidates and changes nothing"
case=l4dry
DOCKER_SOCK="$live_sock" run_cleanup "$case" --level 4 --dry-run
[ "$rc" -eq 0 ] || fail "[$case] exit $rc"$'\n'"$out"
[ ! -s "$calls" ] || fail "[$case] dry run invoked tools:"$'\n'"$(cat "$calls")"
for text in 'would run: tmutil deletelocalsnapshots 2026-12-01-000000' \
    'Would delete: iOS 17.0' 'would delete 1 file(s) older than 7 days' 'dry run: would ask'; do
    grep -qF "$text" <<<"$out" || fail "[$case] dry run did not show: $text"$'\n'"$out"
done
[ "$docker_live" -eq 0 ] || grep -qF 'old-devcontainer' <<<"$out" ||
    fail "[$case] stopped containers not listed"
kept "$OC_SESSION/CFNetworkDownload_old.tmp"
assert_protected

echo "==> level 4 --yes keeps Overcast's partials while Overcast runs"
case=l4overcast
PGREP_RUNNING=Overcast run_cleanup "$case" --level 4 --yes
[ "$rc" -eq 0 ] || fail "[$case] exit $rc"$'\n'"$out"
kept "$OC_SESSION/CFNetworkDownload_old.tmp"
kept "$OC_DOWNLOADER/old.part"

echo "==> level 4 re-checks Overcast after the prompt, right before deleting"
case=l4overcastlate
PGREP_LATE="Overcast:1" run_cleanup "$case" --level 4 --yes
[ "$rc" -eq 0 ] || fail "[$case] exit $rc"$'\n'"$out"
kept "$OC_SESSION/CFNetworkDownload_old.tmp"
kept "$OC_DOWNLOADER/old.part"
grep -q 'skipped: Overcast is running' <<<"$out" || fail "[$case] late start not reported"

echo "==> level 4: an unreadable snapshot list fails the step, never reads as none"
case=l4tmfail
TMUTIL_FAIL=1 run_cleanup "$case" --level 4 --yes
[ "$rc" -eq 1 ] || fail "[$case] expected exit 1, got $rc"$'\n'"$out"
grep -q 'could not list Time Machine local snapshots' <<<"$out" || fail "[$case] failure not reported"
not_called 'tmutil'
grep -q -- '- Time Machine' <<<"$out" || fail "[$case] step missing from failure summary"

echo "==> level 4: no unused simulator runtime is nothing to do, not a failure"
case=l4noruntime
SIM_RUNTIMES=none run_cleanup "$case" --level 4 --yes
[ "$rc" -eq 0 ] || fail "[$case] exit $rc"$'\n'"$out"
not_called 'simctl runtime delete'
grep -q 'no simulator runtime unused for 90 days' <<<"$out" || fail "[$case] empty preview not reported"

if [ -n "$python" ] && "$python" -c 'import os, pty
os.waitstatus_to_exitcode
for f in pty.openpty(): os.close(f)' 2>/dev/null; then
    echo "==> level 4 on a terminal: each step acts only on its own yes"
    case=l4tty
    DOCKER_SOCK="$live_sock" run_tty "$case" "Time Machine=y,Overcast=y,Docker=n,simulator=n" --level 4
    [ "$rc" -eq 0 ] || fail "[$case] exit $rc"$'\n'"$out"
    called "tmutil deletelocalsnapshots 2026-12-01-000000"
    not_called 'simctl runtime delete|container rm'
    [ "$docker_live" -eq 0 ] || [ "$(grep -c -- 'image prune --all' "$calls")" -eq 1 ] ||
        fail "[$case] answering no to containers still re-pruned images"
    gone "$OC_SESSION/CFNetworkDownload_old.tmp"
    grep -q 'skipped (answered no)' <<<"$out" || fail "[$case] a no was not honoured visibly"
    [ "$(grep -c 'Proceed? \[y/N\]' <<<"$out")" -ge 3 ] || fail "[$case] expected a prompt per step"$'\n'"$out"
    gone Library/Caches/pip # levels 1-3 still ran, without asking
    assert_protected
else
    echo "    (no usable pseudo-terminal, e.g. inside a sandbox: terminal prompt case skipped)"
fi

echo "==> refusals: bad level, non-macOS, root"
case=badlevel
run_cleanup "$case" --level 5
[ "$rc" -eq 2 ] || fail "[$case] expected exit 2, got $rc"
case=linux
FAKE_OS=Linux run_cleanup "$case" --level 3
[ "$rc" -eq 2 ] || fail "[$case] expected exit 2, got $rc"
[ ! -s "$calls" ] || fail "[$case] ran tools on a non-macOS host"
case=root
FAKE_UID=0 run_cleanup "$case" --level 3
[ "$rc" -eq 2 ] || fail "[$case] expected exit 2, got $rc"
kept Library/Caches/pip

[ "$docker_live" -eq 1 ] || echo "    (no unix socket available: Docker-running assertions skipped)"
echo "disk-cleanup tests passed"
