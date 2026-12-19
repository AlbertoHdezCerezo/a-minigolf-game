#!/usr/bin/env bash
# Runs every test in tests/ headless with gdUnit4, the same way locally and in CI.
#
#   tools/test.sh                    every test
#   tools/test.sh res://tests/utils  only the tests under a folder or in one file
#
# Godot comes from $GODOT_BIN, or `godot` on the PATH. Reports go to reports/ (ignored by git).
set -euo pipefail

cd "$(dirname "$0")/.."

godot="${GODOT_BIN:-$(command -v godot || true)}"
if [[ -z "$godot" ]]; then
	echo "Godot not found: put it on the PATH or set GODOT_BIN." >&2
	exit 127
fi

# A fresh checkout has no class cache yet: import first. Godot exits 0 even on script errors,
# so the output is checked instead.
import_log="$("$godot" --headless --path . --import 2>&1 || true)"
if grep -E "ERROR|Parse Error" <<<"$import_log"; then
	echo "Import failed: see the errors above." >&2
	exit 1
fi

# Keeps Godot from importing the reports as project resources, which would also put them in
# local exports.
mkdir -p reports
touch reports/.gdignore

# --remote-debug to port 0 keeps Godot out of its interactive debugger on a script error, as
# gdUnit4's own runtest.sh does. It prints two expected ERROR lines: an invalid remote port and
# "Unable to connect".
"$godot" --headless --path . -s -d --remote-debug tcp://127.0.0.1:0 \
	res://addons/gdUnit4/bin/GdUnitCmdTool.gd \
	--ignoreHeadlessMode -rd reports -a "${1:-res://tests}"
