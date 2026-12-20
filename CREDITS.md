# Credits

A Minigolf Game is made by Alberto Hernandez Cerezo. Its own licence is in [`LICENSE`](LICENSE).

## Godot Engine

This game uses Godot Engine, available under the following license:

> Copyright (c) 2014-present Godot Engine contributors.
> Copyright (c) 2007-2014 Juan Linietsky, Ariel Manzur.
>
> Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:
>
> The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.
>
> THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.

## Godot's third-party components

Godot Engine includes third-party components, which every exported build of this game contains. Their copyright lines and licence texts are in [`docs/third-party-licenses.md`](docs/third-party-licenses.md), generated from the engine by `tools/godot_notices.gd`.

Portions of this software are copyright © 1996-2026 The FreeType Project (www.freetype.org). All rights reserved.

## Add-ons

Development tools in `addons/`, used to build and test the game, not to play it. Release exports leave them out (set in the export presets).

| Add-on | Version | Author | Licence | Source |
|---|---|---|---|---|
| gdUnit4 | 6.2.3 | Mike Schulze and contributors | MIT, in [`addons/gdUnit4/LICENSE`](addons/gdUnit4/LICENSE) | [godot-gdunit-labs/gdUnit4](https://github.com/godot-gdunit-labs/gdUnit4/releases/tag/v6.2.3) |

## Third-party assets

Every font, sound, texture and model that was not made for this game is listed here with its licence, which must allow commercial use without royalties (GDD PLAT-09).

| Asset | Files | Author | Licence | Source |
|---|---|---|---|---|
| Josefin Sans, light and regular (Latin subset) | `web/src/fonts/josefin-sans-latin-*.woff2` | The Josefin Sans Project Authors | SIL Open Font License 1.1, in [`web/src/fonts/josefin-sans-OFL.txt`](web/src/fonts/josefin-sans-OFL.txt) | [@fontsource/josefin-sans 5.3.1](https://www.npmjs.com/package/@fontsource/josefin-sans/v/5.3.1) |
| IBM Plex Mono, regular and bold (Latin subset) | `web/src/fonts/ibm-plex-mono-latin-*.woff2` | IBM Corp. | SIL Open Font License 1.1, in [`web/src/fonts/ibm-plex-mono-OFL.txt`](web/src/fonts/ibm-plex-mono-OFL.txt) | [@fontsource/ibm-plex-mono 5.3.2](https://www.npmjs.com/package/@fontsource/ibm-plex-mono/v/5.3.2) |
| Gochi Hand (Latin subset) | `web/src/fonts/gochi-hand-latin-400-normal.woff2` | HT Fonts | SIL Open Font License 1.1, in [`web/src/fonts/gochi-hand-OFL.txt`](web/src/fonts/gochi-hand-OFL.txt) | [@fontsource/gochi-hand 5.3.1](https://www.npmjs.com/package/@fontsource/gochi-hand/v/5.3.1) |
| three.js 0.170.0 (the parts the notebook uses) | bundled into `web/shell.html` | Three.js Authors | MIT; the licence text is embedded with it | [three 0.170.0](https://www.npmjs.com/package/three/v/0.170.0) |

These are part of the web build's page (`web/shell.html`); [`web/README.md`](web/README.md) says how it is built.
