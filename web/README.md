# Web shell

The page the web build opens on (tickets #52, #62 and #65): a landing screen under a night sky, the game's manual, and the frame the game runs in. On a wide screen the manual is a notebook whose pages turn; on a phone the same notebook, scaled down to fit, comes up over the page when "?" is pressed. Godot uses [`shell.html`](shell.html) as the Web preset's custom HTML shell and fills in its `$GODOT_` placeholders at export.

`shell.html` is built and committed. Edit the sources, then rebuild:

```bash
tools/build-web-shell.sh          # rebuild web/shell.html
tools/build-web-shell.sh --check  # fail if it is out of date
```

| Source | What it is |
|---|---|
| `src/shell.html` | The markup, styled with Tailwind classes |
| `src/styles/theme.css` | The design tokens: palette, colours by role, type scale, radii, shadows, motion |
| `src/styles/shell.css` | Tailwind's entry: the fonts, the page's states and the few utilities Tailwind lacks |
| `src/styles/sky.css` | The stars |
| `src/scripts/shell.js` | The entry script: loads the game, starts it on Play, sizes the canvas |
| `src/scripts/manual.js` | The manual: bringing it up and putting it away on a phone, the notebook's page turns |
| `src/scripts/notebook.js` | Draws the notebook and the card in 3D (three.js) |
| `src/scripts/language.js` | Fills the page's text from a locale and runs the language flags |
| `src/scripts/card.js` | The author's card |
| `src/locales/*.json` | The page's text, one file per language |
| `src/cover.jpg` | The hole in the dusk palette, rendered from the game |
| `src/fonts/` | The page's fonts and their licences |
| `tools/web_blueprints.py` | Draws the manual's four animated blueprints |
| `tools/web_shell_assemble.py` | Inlines everything into the one file and checks the locales |

The build needs Node (Tailwind, esbuild and three.js, pinned in `package-lock.json`) and Python 3. Exporting the game needs neither.

**Notebook.** The notebook and the card are plain HTML and CSS: that is what a browser without WebGL shows. `notebook.js` draws the same two in 3D with three.js on a canvas over them, and the HTML ones turn invisible but keep taking the clicks, swipes and keys. A phone gets the same notebook with a smaller design pixel (`manual-unit` in `shell.css`), and a sticker in its corner that puts it away; the notebook and the card are away until "?" brings them up. The tabs and the round stickers have a free corner that peels as the game's stickers do: it goes down a little under the mouse and lies flat while pressed, and the open page's tab and the language in use always lie flat. The page's own notebook, without WebGL, shows them flat. The blueprints' labels are part of the drawings and stay in English.

**Styles.** Sizes are in design pixels (`--u`): on a wide screen the page is one 1280 × 800 composition that scales with the window, and one step of Tailwind's spacing scale is four of them. Markup uses the tokens named by role (`bg-paper`, `text-heading`), never a raw colour or size; a new value goes into `theme.css` first.

**Text.** Every text carries a key (`data-i18n="about.title"`, or `data-i18n-attr="alt:game.picture"` for an attribute) found in each `src/locales/*.json`. The English also stays in the markup, so the page reads without scripts; the build fails if the two differ or a locale lacks a key. To add a language: add its file, import it in `language.js` and add its note to `shell.html`.

## Third-party files

Everything here allows commercial use without royalties (GDD PLAT-09).

| Asset | Files | Author | Licence | Source |
|---|---|---|---|---|
| Josefin Sans, light and regular (Latin subset) | `src/fonts/josefin-sans-latin-*.woff2` | The Josefin Sans Project Authors | SIL Open Font License 1.1, in [`src/fonts/josefin-sans-OFL.txt`](src/fonts/josefin-sans-OFL.txt) | [@fontsource/josefin-sans 5.3.1](https://www.npmjs.com/package/@fontsource/josefin-sans/v/5.3.1) |
| IBM Plex Mono, regular and bold (Latin subset) | `src/fonts/ibm-plex-mono-latin-*.woff2` | IBM Corp. | SIL Open Font License 1.1, in [`src/fonts/ibm-plex-mono-OFL.txt`](src/fonts/ibm-plex-mono-OFL.txt) | [@fontsource/ibm-plex-mono 5.3.2](https://www.npmjs.com/package/@fontsource/ibm-plex-mono/v/5.3.2) |
| Gochi Hand (Latin subset) | `src/fonts/gochi-hand-latin-400-normal.woff2` | HT Fonts | SIL Open Font License 1.1, in [`src/fonts/gochi-hand-OFL.txt`](src/fonts/gochi-hand-OFL.txt) | [@fontsource/gochi-hand 5.3.1](https://www.npmjs.com/package/@fontsource/gochi-hand/v/5.3.1) |
| three.js 0.170.0 (the parts the notebook uses) | bundled into `shell.html` | Three.js Authors | MIT; the licence text is embedded with it | [three 0.170.0](https://www.npmjs.com/package/three/v/0.170.0) |

All are embedded in `shell.html`, which the licence allows. Josefin Sans declares a Reserved Font Name; the files here are Fontsource's Latin subsets, unchanged. The cover picture, the blueprints, the notebook, the card and the paper textures are made for this game. three.js is bundled into the script with its licence text. Tailwind CSS and esbuild (both MIT) are build tools: none of their code ships beyond the generated styles and the bundled script.
