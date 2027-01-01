#!/usr/bin/env bash
# move_line_to_bottom.sh — move one line of text from wherever it sits in a
# file to the end of that file. For shell startup lines that have to run last.
#
# Managed by chezmoi from harmon-dotfiles
# (dot_local/bin/executable_move_line_to_bottom.sh) and deployed to
# ~/.local/bin/move_line_to_bottom.sh on macOS only. It needs GNU sed as
# `gsed` (Homebrew's gnu-sed), which follows a symlinked file to its target.
#
# Usage: move_line_to_bottom.sh '<single-line string>' <path to file>
# Wrap the string in single quotes and give the file's full path, not ~/.
# The line is matched as a sed pattern, so regex characters in it are live.
# The file as it was is kept beside it as <file>.bak.
#
# Example (send a line to the end of .zshrc):
#   move_line_to_bottom.sh 'source "$HOME/.fig/shell/zshrc.post.zsh"' "$HOME/.zshrc"

usage() {
    echo "move_line_to_bottom.sh 'single-line string' 'path to file'"
}

move() {
    local line="$1" file_location="$2"
    # Checked first: sed -i can replace a read-only file, and the append after
    # it would then fail with the line already deleted.
    if [ ! -f "$file_location" ] || [ ! -w "$file_location" ]; then
        echo "move_line_to_bottom.sh: $file_location is not a writable file" >&2
        exit 1
    fi
    # `@` is the sed delimiter so slashes in the line need no escaping; the
    # leading backslash is what makes sed accept a custom delimiter.
    gsed -i'.bak' --follow-symlinks -e "\@$line@d" "$file_location" || exit 1
    # A last line with no newline would get the moved text glued onto it.
    if [ -s "$file_location" ] && [ -n "$(tail -c 1 "$file_location")" ]; then
        echo >>"$file_location"
    fi
    if ! echo "$line" >>"$file_location"; then
        echo "move_line_to_bottom.sh: could not append to $file_location; the file as it was is $file_location.bak" >&2
        exit 1
    fi
    echo "Moved '$line' to bottom of '$file_location'"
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

move "$1" "$2"
