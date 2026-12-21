#!/usr/bin/env bash
# Install Ghostty's terminfo entries into ~/.terminfo in both directory layouts.
#
# Ghostty sets TERMINFO to the system database, which Debian/Ubuntu lay out by
# first letter (x/xterm-ghostty). conda-forge's ncurses -- used by anything
# installed with pixi, e.g. htop -- looks the entry up by hex code instead
# (78/xterm-ghostty) and ships no Ghostty entry of its own, so those programs
# die with "cannot initialize terminal type". ncurses always searches
# ~/.terminfo as well, and the compiled format is the same in both layouts, so
# putting a copy under each name fixes every build.
#
# Usage: ghostty-terminfo.sh [--check]
#   --check  exit 0 if the entries are already installed in both layouts
set -euo pipefail

DEST="${HOME}/.terminfo"
ENTRIES=(xterm-ghostty ghostty)

# Print the letter-named and hex-named directories for an entry name.
layout_dirs() {
	local first="${1:0:1}"
	printf '%s\n' "${DEST}/${first}" "${DEST}/$(printf '%02x' "'${first}")"
}

if [[ "${1:-}" == "--check" ]]; then
	for entry in "${ENTRIES[@]}"; do
		while read -r dir; do
			[[ -f "${dir}/${entry}" ]] || exit 1
		done < <(layout_dirs "${entry}")
	done
	exit 0
fi

for tool in infocmp tic; do
	command -v "${tool}" >/dev/null || {
		echo "${tool} not found (install ncurses-bin)" >&2
		exit 1
	}
done

if ! infocmp -x xterm-ghostty >/dev/null 2>&1; then
	echo "xterm-ghostty terminfo not found; run this from inside Ghostty" >&2
	exit 1
fi

tmp="$(mktemp -d)"
trap 'rm -rf "${tmp}"' EXIT

infocmp -x xterm-ghostty >"${tmp}/ghostty.ti"
tic -x -o "${tmp}/db" "${tmp}/ghostty.ti"

for entry in "${ENTRIES[@]}"; do
	compiled="$(find "${tmp}/db" \( -type f -o -type l \) -name "${entry}" -print -quit)"
	[[ -n "${compiled}" ]] || {
		echo "tic did not produce ${entry}" >&2
		exit 1
	}
	while read -r dir; do
		mkdir -p "${dir}"
		cp -L "${compiled}" "${dir}/${entry}"
	done < <(layout_dirs "${entry}")
done

echo "Installed ${ENTRIES[*]} into ${DEST}"
