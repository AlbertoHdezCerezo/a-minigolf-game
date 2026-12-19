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
| Courier Prime, regular and bold (Latin subset) | `web/src/fonts/courier-prime-latin-*.woff2` | The Courier Prime Project Authors | SIL Open Font License 1.1, in [`web/src/fonts/courier-prime-OFL.txt`](web/src/fonts/courier-prime-OFL.txt) | [@fontsource/courier-prime 5.3.1](https://www.npmjs.com/package/@fontsource/courier-prime/v/5.3.1) |
| Archivo, regular, bold and extra bold (Latin subset) | `web/src/fonts/archivo-latin-*.woff2` | The Archivo Project Authors | SIL Open Font License 1.1, in [`web/src/fonts/archivo-OFL.txt`](web/src/fonts/archivo-OFL.txt) | [@fontsource/archivo 5.3.1](https://www.npmjs.com/package/@fontsource/archivo/v/5.3.1) |
| Caveat, bold (Latin subset) | `web/src/fonts/caveat-latin-700-normal.woff2` | The Caveat Project Authors | SIL Open Font License 1.1, in [`web/src/fonts/caveat-OFL.txt`](web/src/fonts/caveat-OFL.txt) | [@fontsource/caveat 5.3.1](https://www.npmjs.com/package/@fontsource/caveat/v/5.3.1) |
| three.js 0.170.0 (the parts the manual's notebook uses) | bundled into `web/shell.html` | Three.js Authors | MIT; the licence text is embedded with it | [three 0.170.0](https://www.npmjs.com/package/three/v/0.170.0) |

These are part of the web build's page (`web/shell.html`); [`web/README.md`](web/README.md) says how it is built.
