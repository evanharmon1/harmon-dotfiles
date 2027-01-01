#!/bin/sh
# getSystemInfo.sh — print this Mac's network, kernel, hardware and OS details.
#
# Managed by chezmoi from harmon-dotfiles (dot_local/bin/executable_getSystemInfo.sh)
# and deployed to ~/.local/bin/getSystemInfo.sh on macOS only.
ifconfig -a
sysctl kern.version
sysctl kern.ostype
sysctl kern.osrelease
sysctl kern.osrevision
uname -a
hostname -f
system_profiler SPSoftwareDataType SPHardwareDataType
sw_vers
if command -v neofetch >/dev/null 2>&1; then
    neofetch
fi
