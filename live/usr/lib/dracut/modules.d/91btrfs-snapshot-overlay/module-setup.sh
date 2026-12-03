#!/usr/bin/env bash

# btrfs-snapshot-overlay dracut module for Noctalia Void.
# Ported from limine-entry-tool (Zesko), GPL-3.0-or-later.
# https://gitlab.com/Zesko/limine-entry-tool

# called by dracut
check() {
	dracut_module_included btrfs || return 1
	return 0
}

# called by dracut
depends() {
	return 0
}

# called by dracut
install() {
	inst btrfs mount mkdir mktemp findmnt logger echo
	hostonly='' instmods overlay
	inst_hook pre-pivot 000 "$moddir/snapshot-overlay.sh"
}
