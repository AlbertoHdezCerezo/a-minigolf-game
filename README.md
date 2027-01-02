# A Minigolf Game

A calm, one-finger minigolf game for phones, built in Godot.

Work in progress: the design document and the project setup are being written.

## The two apps

This one project makes two apps: the game, and the level editor its levels are made with.

| | The game | The level editor |
|---|---|---|
| Code | `scenes/core/game/`, `menu/` and `play/` | `scenes/core/editor/` |
| Run it from the project | `godot --path .` | `godot --path . res://scenes/core/editor/level_editor/level_editor_loop.tscn` |
| Export preset | `Game` | `Level editor` |

Both use `scenes/core/world/`, `scenes/core/data/`, `lib/` and `utils/`, and neither uses the code of the other. Both save in the same folder of the player. How they are kept apart is in the design document, under [ARC-02 and PLAT-04](docs/gdd/gdd-1-core-mechanic.md).

### Exporting

With Godot's export templates installed:

```bash
mkdir -p build/macos
godot --headless --path . --import
godot --headless --path . --export-release "Game"
godot --headless --path . --export-release "Level editor"
```

Run them one after the other: two exports at once get in each other's way. The apps go to `build/macos/`.

## Licence

The code is under the PolyForm Noncommercial License 1.0.0, and the art, audio and documents under CC BY-NC-ND 4.0: see [`LICENSE`](LICENSE). Third-party work is listed in [`CREDITS.md`](CREDITS.md).
