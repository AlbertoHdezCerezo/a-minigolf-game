#!/usr/bin/env python3
"""Puts the web shell together as one self-contained file.

    python3 tools/web_shell_assemble.py <src dir> <built dir> <out file>

Takes <src dir>/shell.html and inlines what it points at, so the Godot export needs a single
file: the compiled styles, the blueprints and the bundled notebook (from <built dir>), the
script, and the fonts and pictures as data URIs. tools/build-web-shell.sh runs it.
"""

import base64
import re
import sys
from pathlib import Path

MIME = {".woff2": "font/woff2", ".jpg": "image/jpeg", ".png": "image/png"}


def data_uri(path):
    encoded = base64.b64encode(path.read_bytes()).decode("ascii")
    return f"data:{MIME[path.suffix]};base64,{encoded}"


def inline_files(text, pattern, src):
    """Replaces each local file the pattern finds (its first group) with a data URI."""

    def replace(match):
        return match.group(0).replace(match.group(1), data_uri(src / match.group(1)))

    return re.sub(pattern, replace, text)


def replace_once(text, marker, content):
    if text.count(marker) != 1:
        raise SystemExit(f"shell.html must contain {marker!r} exactly once")
    return text.replace(marker, content.strip())


def assemble(src, built):
    html = (src / "shell.html").read_text(encoding="utf-8")
    css = (built / "shell.css").read_text(encoding="utf-8")
    css += (built / "blueprints.css").read_text(encoding="utf-8")
    css = inline_files(css, r'url\("?((?:fonts/)?[\w.-]+\.(?:woff2|jpg|png))"?\)', src)
    html = replace_once(html, "/* inline:shell.css */", css)
    html = replace_once(html, "/* inline:shell.js */", (src / "shell.js").read_text(encoding="utf-8"))
    for name in ("aim", "power", "cancel", "rotate"):
        drawing = (built / f"{name}.svg").read_text(encoding="utf-8")
        html = replace_once(html, f"<!-- blueprint:{name} -->", drawing)
    html = inline_files(html, r'<img src="([\w.-]+\.(?:jpg|png))"', src)
    # The export is this one file: a link to anything beside it would lead nowhere.
    loose = re.findall(r'url\((?!["\']?(?:data:|#|%23))[^)]*\)|\bsrc="(?!data:|\$GODOT_URL")[^"]*"', html)
    if loose:
        raise SystemExit(f"not inlined: {sorted(set(loose))[:5]}")
    # The notebook goes in after that check: it is code (three.js included), not markup. Inside a
    # <script> the tag's own end must not appear, nor an HTML comment's start, which changes how
    # the browser reads the rest. three.js's licence (MIT) asks to travel with every copy, so it
    # leads the script as a comment.
    licence = (built / "three-LICENSE.txt").read_text(encoding="utf-8").strip()
    notebook = (built / "notebook.js").read_text(encoding="utf-8").replace("</script", "<\\/script")
    if "<!--" in notebook:
        raise SystemExit("notebook.js contains '<!--', which an inline script cannot hold")
    html = replace_once(html, "/* inline:notebook.js */", f"/*\nthree.js\n\n{licence}\n*/\n{notebook}")
    # Godot fills in every $GODOT_ name it knows; anything else with that prefix is a mistake.
    known = {"PROJECT_NAME", "HEAD_INCLUDE", "URL", "CONFIG", "THREADS_ENABLED"}
    unknown = set(re.findall(r"\$GODOT_([A-Z_]+)", html)) - known
    if unknown:
        raise SystemExit(f"unknown Godot placeholders: {sorted(unknown)}")
    return html


def main():
    if len(sys.argv) != 4:
        print("usage: tools/web_shell_assemble.py <src dir> <built dir> <out file>", file=sys.stderr)
        return 2
    src, built, out = (Path(argument) for argument in sys.argv[1:])
    out.write_text(assemble(src, built), encoding="utf-8")
    return 0


if __name__ == "__main__":
    sys.exit(main())
