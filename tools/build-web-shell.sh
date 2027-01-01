#!/usr/bin/env bash
# Builds web/shell.html, the page the Web export uses (its custom HTML shell), from web/src.
#
#   tools/build-web-shell.sh          rebuild web/shell.html
#   tools/build-web-shell.sh --check  fail if web/shell.html is not what the sources build
#
# The built file is committed, so exporting the game needs none of this. Run it after changing
# anything in web/src or tools/web_blueprints.py. Needs Node (Tailwind, esbuild and three.js,
# pinned in web/package-lock.json) and Python 3.
set -euo pipefail

cd "$(dirname "$0")/.."

check=false
case "${1:-}" in
	--check) check=true ;;
	"") ;;
	*)
		echo "Usage: $0 [--check]" >&2
		exit 2
		;;
esac

for tool in node npm python3; do
	if ! command -v "$tool" >/dev/null 2>&1; then
		echo "$tool not found: the web shell needs Node and Python 3 to build." >&2
		exit 127
	fi
done

# The packages must be the versions the lock file pins, or the same sources build another file.
version_of() {
	node -p "try { require('./web/$1').$2.version } catch (error) { '' }"
}
for package in tailwindcss esbuild three; do
	wanted="$(version_of package-lock.json "packages['node_modules/$package']")"
	installed="$(version_of "node_modules/$package/package.json" "valueOf()")"
	if [[ -z "$installed" || "$installed" != "$wanted" ]]; then
		npm ci --prefix web --no-audit --no-fund >/dev/null
		break
	fi
done

built="$(mktemp -d)"
trap 'rm -rf "$built"' EXIT

python3 tools/web_blueprints.py "$built"
if ! (cd web && node_modules/.bin/tailwindcss --input src/styles/shell.css --output "$built/shell.css" --minify) 2>"$built/tailwind.log"; then
	cat "$built/tailwind.log" >&2
	exit 1
fi
# The page's scripts, its locales and the parts of three.js the notebook uses, as one script.
# three.js's licence goes with it.
cp web/node_modules/three/LICENSE "$built/three-LICENSE.txt"
if ! (cd web && node_modules/.bin/esbuild src/scripts/shell.js --bundle --minify --format=iife \
	--target=es2020 --legal-comments=inline --log-level=warning --outfile="$built/shell.js") 2>"$built/esbuild.log"; then
	cat "$built/esbuild.log" >&2
	exit 1
fi
python3 tools/web_shell_assemble.py web/src "$built" "$built/shell.html"

if $check; then
	if ! cmp -s "$built/shell.html" web/shell.html; then
		echo "web/shell.html is out of date: run tools/build-web-shell.sh and commit it." >&2
		exit 1
	fi
	echo "web/shell.html is up to date."
else
	cp "$built/shell.html" web/shell.html
	echo "Built web/shell.html ($(wc -c <web/shell.html | tr -d ' ') bytes)."
fi
