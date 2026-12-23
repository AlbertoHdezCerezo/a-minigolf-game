#!/usr/bin/env bash
# Builds, changes and checks levels in words, without a window: one command a line, the
# same commands as the level editor's console. `help` lists them.
#
#   tools/level.sh commands.txt         run the commands in a file
#   printf 'load First tiles\ncheck\n' | tools/level.sh    run the commands on stdin
#
# Each command is printed with its reply. It ends with 1 when a command failed.
# Godot comes from $GODOT_BIN, or `godot` on the PATH.
set -euo pipefail

godot="${GODOT_BIN:-$(command -v godot || true)}"
if [[ -z "$godot" ]]; then
	echo "Godot not found: put it on the PATH or set GODOT_BIN." >&2
	exit 127
fi

if [[ $# -gt 1 ]]; then
	echo "Give one file of commands, or none to read them from stdin." >&2
	exit 2
fi

commands="$(mktemp)"
trap 'rm -f "$commands"' EXIT
if [[ $# -eq 1 ]]; then
	cat "$1" >"$commands"
else
	cat >"$commands"
fi

cd "$(dirname "$0")/.."
set +e
output="$("$godot" --headless --path . -s res://tools/level_commands.gd -- "$commands" 2>&1)"
status=$?
set -e
grep -v -e '^Godot Engine' -e '^$' <<<"$output" || true
exit "$status"
