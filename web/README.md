# Web shell

The page the web build opens on (ticket #52): a landing screen with the game's manual, and the frame the game runs in. On a wide screen the manual is drawn as a 3D notebook, one page per section; on a phone, or where WebGL is missing, it is the text itself. Godot uses [`shell.html`](shell.html) as the Web preset's custom HTML shell and fills in its `$GODOT_` placeholders at export.

`shell.html` is built and committed. Edit the sources, then rebuild:

```bash
tools/build-web-shell.sh          # rebuild web/shell.html
tools/build-web-shell.sh --check  # fail if it is out of date
```

| Source | What it is |
|---|---|
| `src/shell.html` | The markup, styled with Tailwind classes |
| `src/shell.css` | Tailwind input: theme colours, fonts, the paper grain and worn ink |
| `src/shell.js` | Loads the game, starts it on Play, sizes the canvas, runs the manual |
| `src/notebook.js` | Draws the manual as a notebook with three.js, reading its text and blueprints from the page |
| `src/cover.jpg` | The hole in the dusk palette, rendered from the game |
| `src/fonts/` | The page's fonts and their licences |
| `tools/web_blueprints.py` | Draws the manual's four animated blueprints |
| `tools/web_shell_assemble.py` | Inlines everything into the one file |

The build needs Node (Tailwind, esbuild and three.js, pinned in `package-lock.json`) and Python 3. Exporting the game needs neither.

The manual's text lives in `src/shell.html` only: the notebook reads each `<section>` as a page (its `data-note` is the sticky note's label) and shrinks the text until the section fits.

## Third-party files

Everything here allows commercial use without royalties (GDD PLAT-09).

| Asset | Files | Author | Licence | Source |
|---|---|---|---|---|
| Courier Prime, regular and bold (Latin subset) | `src/fonts/courier-prime-latin-*.woff2` | The Courier Prime Project Authors | SIL Open Font License 1.1, in [`src/fonts/courier-prime-OFL.txt`](src/fonts/courier-prime-OFL.txt) | [@fontsource/courier-prime 5.3.1](https://www.npmjs.com/package/@fontsource/courier-prime/v/5.3.1) |
| Archivo, regular, bold and extra bold (Latin subset) | `src/fonts/archivo-latin-*.woff2` | The Archivo Project Authors | SIL Open Font License 1.1, in [`src/fonts/archivo-OFL.txt`](src/fonts/archivo-OFL.txt) | [@fontsource/archivo 5.3.1](https://www.npmjs.com/package/@fontsource/archivo/v/5.3.1) |
| Caveat, bold (Latin subset) | `src/fonts/caveat-latin-700-normal.woff2` | The Caveat Project Authors | SIL Open Font License 1.1, in [`src/fonts/caveat-OFL.txt`](src/fonts/caveat-OFL.txt) | [@fontsource/caveat 5.3.1](https://www.npmjs.com/package/@fontsource/caveat/v/5.3.1) |
| three.js 0.170.0 (the parts the notebook uses) | bundled into `shell.html` from `node_modules` | Three.js Authors | MIT; the licence text is embedded with it | [three 0.170.0](https://www.npmjs.com/package/three/v/0.170.0) |

No font declares a Reserved Font Name. All are embedded in `shell.html`, which the licence allows. The cover picture, the blueprints, the notebook and the paper textures are made for this game. Tailwind CSS and esbuild (both MIT) are build tools: none of their code ships beyond the generated styles and the bundled script.
