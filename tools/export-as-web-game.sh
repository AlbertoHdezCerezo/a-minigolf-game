#!/usr/bin/env bash
# Exports the web build (the "Web" preset) and serves it, the same way locally and in CI.
#
#   tools/export-as-web-game.sh             export to build/web and serve on http://localhost:8060
#   tools/export-as-web-game.sh --no-serve  only export (CI)
#
# Godot comes from $GODOT_BIN, or `godot` on the PATH, with its web export templates installed
# (Editor > Manage Export Templates). $PORT changes the port.
set -euo pipefail

cd "$(dirname "$0")/.."

serve=true
case "${1:-}" in
	--no-serve) serve=false ;;
	"") ;;
	*)
		echo "Usage: $0 [--no-serve]" >&2
		exit 2
		;;
esac

godot="${GODOT_BIN:-$(command -v godot || true)}"
if [[ -z "$godot" ]]; then
	echo "Godot not found: put it on the PATH or set GODOT_BIN." >&2
	exit 127
fi

out_dir="build/web"
rm -rf "$out_dir"
mkdir -p "$out_dir"
# Keeps Godot from importing the exported files as project resources.
touch build/.gdignore

# A fresh checkout has no class cache yet: import first. Godot exits 0 even on script errors and
# can exit 0 after a failed export, so the output is checked as well as the exit status.
import_log="$("$godot" --headless --path . --import 2>&1 || true)"
if grep -E "ERROR|Parse Error" <<<"$import_log"; then
	echo "Import failed: see the errors above." >&2
	exit 1
fi

export_status=0
export_log="$("$godot" --headless --path . --export-release "Web" "$out_dir/index.html" 2>&1)" ||
	export_status=$?
if [[ $export_status -ne 0 ]] || grep -qE "ERROR|Parse Error" <<<"$export_log" ||
	[[ ! -f "$out_dir/index.pck" ]]; then
	echo "$export_log" >&2
	echo "Web export failed: see the output above." >&2
	exit 1
fi
echo "Exported the web build to $out_dir."

if $serve; then
	port="${PORT:-8060}"
	echo "Serving it on http://localhost:$port (Ctrl+C to stop)."
	python3 -m http.server "$port" --bind 127.0.0.1 --directory "$out_dir"
fi
