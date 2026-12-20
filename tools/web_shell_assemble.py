#!/usr/bin/env python3
"""Puts the web shell together as one self-contained file.

    python3 tools/web_shell_assemble.py <src dir> <built dir> <out file>

Takes <src dir>/shell.html and inlines what it points at, so the Godot export needs a single
file: the compiled styles, the blueprints and the bundled script (from <built dir>), and the
fonts and pictures as data URIs. It also checks the locales against the page.
tools/build-web-shell.sh runs it.
"""

import base64
import html as entities
import json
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


def check_locales(src, html):
    """Every text key the page uses is in every locale, and the page's own text is the English one."""
    locales = {path.stem: json.loads(path.read_text(encoding="utf-8")) for path in sorted((src / "locales").glob("*.json"))}
    english = locales["en"]
    for code, texts in locales.items():
        if texts.keys() != english.keys():
            raise SystemExit(f"locales/{code}.json: keys differ from en.json: {sorted(texts.keys() ^ english.keys())}")
    used = set(re.findall(r'data-i18n="([\w.-]+)"', html))
    for pairs in re.findall(r'data-i18n-attr="([^"]+)"', html):
        used |= {pair.split(":")[1].strip() for pair in pairs.split(";")}
    missing = used - english.keys()
    if missing:
        raise SystemExit(f"locales/en.json lacks keys the page uses: {sorted(missing)}")
    # An element with a key holds only text, so its text runs up to the next tag.
    for key, text in re.findall(r'data-i18n="([\w.-]+)"[^>]*>([^<]*)<', html):
        if entities.unescape(text).strip() != english[key]:
            raise SystemExit(f"shell.html: the text of {key!r} is not the one in locales/en.json")


def trim_zeros(css):
    """`css` with the zeros no number needs: 20.00% is 20%, 89.80deg is 89.8deg."""
    return re.sub(r"(?<=\d)\.(\d*?)0+(?!\d)", lambda found: f".{found[1]}" if found[1] else "", css)


def assemble(src, built):
    html = (src / "shell.html").read_text(encoding="utf-8")
    css = (built / "shell.css").read_text(encoding="utf-8")
    css += trim_zeros((built / "blueprints.css").read_text(encoding="utf-8"))
    # The styles name the fonts from web/src/styles: the fonts are one folder up.
    css = inline_files(css, r'url\("?((?:\.\./)?(?:fonts/)?[\w.-]+\.(?:woff2|jpg|png))"?\)', src / "styles")
    html = replace_once(html, "/* inline:shell.css */", css)
    for name in ("aim", "power", "cancel", "rotate"):
        drawing = (built / f"{name}.svg").read_text(encoding="utf-8")
        html = replace_once(html, f"<!-- blueprint:{name} -->", drawing)
    html = inline_files(html, r'<img src="([\w.-]+\.(?:jpg|png))"', src)
    check_locales(src, html)
    # The export is this one file: a link to anything beside it would lead nowhere.
    loose = re.findall(r'url\((?!["\']?(?:data:|#|%23))[^)]*\)|\bsrc="(?!data:|\$GODOT_URL")[^"]*"', html)
    if loose:
        raise SystemExit(f"not inlined: {sorted(set(loose))[:5]}")
    # The script goes in after that check: it is code, not markup. Inside a <script> the tag's own
    # end must not appear, nor an HTML comment's start, which changes how the browser reads the rest.
    script = (built / "shell.js").read_text(encoding="utf-8").replace("</script", "<\\/script")
    if "<!--" in script:
        raise SystemExit("shell.js contains '<!--', which an inline script cannot hold")
    # three.js's licence (MIT) asks to travel with every copy: it goes in above the script.
    licence = (built / "three-LICENSE.txt").read_text(encoding="utf-8").strip()
    html = replace_once(html, "/* inline:shell.js */", f"/*\nthree.js\n\n{licence}\n*/\n{script}")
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
