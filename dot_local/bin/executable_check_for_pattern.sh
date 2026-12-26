#!/usr/bin/env bash
# check_for_pattern.sh — search a directory tree for file names matching a
# pattern, case-insensitively. Exits 1 if anything matched and 0 if nothing
# did, so it can guard a step that must not run when a file is present.
#
# Managed by chezmoi from harmon-dotfiles
# (dot_local/bin/executable_check_for_pattern.sh) and deployed to
# ~/.local/bin/check_for_pattern.sh.
#
# Usage: check_for_pattern.sh <directory> <pattern>
# Quote the pattern so the shell passes it to find unexpanded: '*pattern*'.

usage() {
    echo "usage: check_for_pattern.sh <directory> <pattern>"
}

check() {
    echo "Searching in: $1"
    if [[ -n $(find "$1" -iname "$2") ]]; then
        echo -e "\033[0;31m  $2 found!  \033[0m"
        exit 1
    else
        echo -e "\033[1;32m  $2 was not found.  \033[0m"
        exit 0
    fi
}

if [ $# -eq 0 ]; then
    usage
    exit 0
fi

case "${2:-}" in
help | --help | -h)
    usage
    exit 0
    ;;
"")
    usage >&2
    exit 2
    ;;
esac

check "$1" "$2"
