#!/usr/bin/env bash
# Checks the formatting and lint of every GDScript file, the same way locally and in CI.
#
#   tools/lint.sh        check only: fails on a file gdformat would change or gdlint rejects
#   tools/lint.sh --fix  reformat the files with gdformat, then lint
#
# Needs only uv (https://docs.astral.sh/uv/): uvx runs gdtoolkit without installing it.
set -euo pipefail

# gdtoolkit's major version follows Godot's; bump the minor here when a new release is wanted.
GDTOOLKIT="gdtoolkit==4.8.*"

if ! command -v uvx >/dev/null 2>&1; then
	echo "uvx not found. Install uv first: brew install uv (or see https://docs.astral.sh/uv/)." >&2
	exit 127
fi

case "${1:-}" in
	"" | --fix) ;;
	*)
		echo "usage: tools/lint.sh [--fix]" >&2
		exit 2
		;;
esac

cd "$(dirname "$0")/.."

run() {
	uvx --quiet --from "$GDTOOLKIT" "$@"
}

# Run both tools even when the first fails, so one run reports every problem.
status=0
if [[ "${1:-}" == "--fix" ]]; then
	run gdformat . || status=1
else
	run gdformat --diff . || status=1
fi
run gdlint . || status=1
exit "$status"
