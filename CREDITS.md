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
| Impact Sounds: one soft, heavy impact | `assets/audio/ball/knock_default.ogg` | Kenney | CC0 1.0 | [kenney.nl/assets/impact-sounds](https://kenney.nl/assets/impact-sounds) |
| golf ball hits: two hits, cut out, filtered and levelled | `assets/audio/ball/swing_soft.wav`, `assets/audio/ball/swing_hard.wav` | fluctuating_frequency | CC0 1.0 | [freesound.org/s/622414](https://freesound.org/s/622414/) |
| Slow Single Water Drop Splash: the site's preview, made mono | `assets/audio/water/drop.wav` | qubodup | CC0 1.0 | [freesound.org/s/792932](https://freesound.org/s/792932/) |
| Interface Sounds: three sounds | `assets/audio/shot_hud/show.ogg` (drop_002), `arm.ogg` (maximize_008), `disarm.ogg` (minimize_008) | Kenney | CC0 1.0 | [kenney.nl/assets/interface-sounds](https://kenney.nl/assets/interface-sounds) |
| paper slide: the site's preview, cut out, filtered and faded | `assets/audio/menu/notebook_slide.wav` | semccab | CC0 1.0 | [freesound.org/s/154403](https://freesound.org/s/154403/) |
| document folder open-close #2: the site's preview, cut out, filtered and faded | `assets/audio/menu/cover_open.wav`, `assets/audio/menu/cover_close.wav` | Timbre | CC0 1.0 | [freesound.org/s/511699](https://freesound.org/s/511699/) |
| Paper Rustle: the site's preview, cut out, filtered and faded | `assets/audio/menu/photo_rustle.wav` | sokworks | CC0 1.0 | [freesound.org/s/860359](https://freesound.org/s/860359/) |
| finger tapping on desk: the site's preview, cut out, filtered and faded | `assets/audio/menu/sticker_press.wav` | trevornau22fv | CC0 1.0 | [freesound.org/s/94644](https://freesound.org/s/94644/) |
| tape3: the site's preview, cut out, filtered and faded | `assets/audio/menu/sticker_peel.wav` | Reitanna | CC0 1.0 | [freesound.org/s/252258](https://freesound.org/s/252258/) |
| Cursor Pack: the outline of the pointing hand, redrawn as points with fingers of our own | in `scenes/core/play/level_game_hud/gesture_guide/gesture_icon.gdshaderinc` | Kenney | CC0 1.0 | [kenney.nl/assets/cursor-pack](https://kenney.nl/assets/cursor-pack) |
| Cursor Pack 1.1: one outlined pointer, 32 px | `assets/cursors/pointer.png` (pointer_c) | Kenney | CC0 1.0, in [`assets/cursors/LICENSE.txt`](assets/cursors/LICENSE.txt) | [kenney.nl/assets/cursor-pack](https://kenney.nl/assets/cursor-pack) |
| Inter 4.1, the variable font, used by the dense UI theme | `assets/fonts/inter/InterVariable.ttf` | The Inter Project Authors | SIL Open Font License 1.1, in [`assets/fonts/inter/LICENSE.txt`](assets/fonts/inter/LICENSE.txt) | [github.com/rsms/inter](https://github.com/rsms/inter/releases/tag/v4.1) |
| Josefin Sans: the variable font, used on everything made of paper | `assets/fonts/josefin_sans/josefin_sans.ttf` | The Josefin Sans Project Authors | SIL Open Font License 1.1, in [`assets/fonts/josefin_sans/OFL.txt`](assets/fonts/josefin_sans/OFL.txt) | [github.com/google/fonts/tree/main/ofl/josefinsans](https://github.com/google/fonts/tree/main/ofl/josefinsans) |
| Gochi Hand, used for what is written by hand on paper | `assets/fonts/gochi_hand/gochi_hand.ttf` | Juan Pablo del Peral, Huerta Tipográfica | SIL Open Font License 1.1, in [`assets/fonts/gochi_hand/OFL.txt`](assets/fonts/gochi_hand/OFL.txt) | [github.com/google/fonts/tree/main/ofl/gochihand](https://github.com/google/fonts/tree/main/ofl/gochihand) |
| Jost: the variable font, used at its Light weight | `assets/fonts/jost/jost.ttf` | The Jost Project Authors (indestructible type*) | SIL Open Font License 1.1, in [`assets/fonts/jost/OFL.txt`](assets/fonts/jost/OFL.txt) | [github.com/google/fonts/tree/main/ofl/jost](https://github.com/google/fonts/tree/main/ofl/jost) |
| Josefin Sans, light and regular (Latin subset) | `web/src/fonts/josefin-sans-latin-*.woff2` | The Josefin Sans Project Authors | SIL Open Font License 1.1, in [`web/src/fonts/josefin-sans-OFL.txt`](web/src/fonts/josefin-sans-OFL.txt) | [@fontsource/josefin-sans 5.3.1](https://www.npmjs.com/package/@fontsource/josefin-sans/v/5.3.1) |
| IBM Plex Mono, regular and bold (Latin subset) | `web/src/fonts/ibm-plex-mono-latin-*.woff2` | IBM Corp. | SIL Open Font License 1.1, in [`web/src/fonts/ibm-plex-mono-OFL.txt`](web/src/fonts/ibm-plex-mono-OFL.txt) | [@fontsource/ibm-plex-mono 5.3.2](https://www.npmjs.com/package/@fontsource/ibm-plex-mono/v/5.3.2) |
| Gochi Hand (Latin subset) | `web/src/fonts/gochi-hand-latin-400-normal.woff2` | HT Fonts | SIL Open Font License 1.1, in [`web/src/fonts/gochi-hand-OFL.txt`](web/src/fonts/gochi-hand-OFL.txt) | [@fontsource/gochi-hand 5.3.1](https://www.npmjs.com/package/@fontsource/gochi-hand/v/5.3.1) |
| three.js 0.170.0 (the parts the notebook uses) | bundled into `web/shell.html` | Three.js Authors | MIT; the licence text is embedded with it | [three 0.170.0](https://www.npmjs.com/package/three/v/0.170.0) |

The ball's rolling loop, `assets/audio/ball/roll_default.wav`, and its sounds in the cup, `assets/audio/cup/thud.wav`, `knock.wav` and `roll.wav`, were made for this game: they are generated by scripts, from no recording. So are the sounds of the soundscapes, the harp in `assets/audio/instruments/harp/` and the wind `assets/audio/recordings/garden_wind.wav`, by `tools/soundscape_sounds.py`.

The title of the landing page, `scenes/core/menu/menu_loop/landing_title/letters.svg` and `marks.svg`, the cross of its notebooks, `scenes/core/menu/notebook_page/cross.svg`, and the note, the underline, the flags and the hand of the Single Hole page, every picture in `scenes/core/menu/single_hole_page/` and `assets/images/swipe_hand.svg`, the stickers of how hard a level is, `assets/images/difficulty_stickers/`, and the torn page of a pause and the icons of its stickers, `scenes/core/play/pause_loop/torn_page.svg`, `start_again.svg` and `leave.svg`, were made for this game: the letters are outlines of Josefin Sans, listed above, and the ball, the pennant, the cross and the rest were drawn for it.

The grain of the paper, `assets/images/paper_grain.png`, was made for this game: it is noise drawn by a script, from no picture.

The icons of the level game HUD, `scenes/core/play/level_game_hud/icons/shot.svg`, `clock.svg`, `holed.svg`, `pause.svg` and `zoom.svg`, and of its gesture guide, `gesture_guide/help.svg` and `close.svg`, and of the level editor's HUD, every icon in `scenes/core/editor/level_editor_hud/icons/`, and the picture of its card for a new level, `scenes/core/editor/level_editor_levels_window/new_level.svg`, were drawn for this game, and so were the icons of the UI library in `lib/ui/components/icons/`, the icons the UI library and the HUDs share in `assets/icons/ui/`, and the guide's pictures, but for the hand's outline above.

The fonts in `web/src/fonts/` and three.js are part of the web build's page (`web/shell.html`); [`web/README.md`](web/README.md) says how it is built.
