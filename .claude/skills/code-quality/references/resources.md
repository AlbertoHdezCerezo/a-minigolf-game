# Resources, data and saving

The reasoning and examples behind §6 and §13 of the checklist. Based on Godot's Best practices pages (data and logic preferences, Godot interfaces) and the resource-pattern and save-load guidance of the community skills.

## Data lives in Resources

A custom Resource is a typed data class you edit in the inspector and save as `.tres`. One script, many data files: every hole is a `HoleDef` file, not a script.

```gdscript
class_name HoleDef
extends Resource
## One hole: where it starts, its par, and the scene that builds it.

@export var title: String = ""
@export_range(1, 6) var par: int = 3

@export_group("Layout")
@export var scene: PackedScene
@export var tee_position: Vector3 = Vector3.ZERO
```

- `class_name` makes it appear in the "New Resource" dialog; `@icon` gives it an icon.
- Group exports with `@export_group` / `@export_subgroup` (`@export_group("")` ends a group); document each with `##`.
- Collections are typed: `@export var holes: Array[HoleDef] = []`.
- Use the specific export hints: `@export_range`, `@export_enum`, `@export_file("*.tscn")`, `@export_multiline`, `@export_flags`.
- Keep Resources to data and small pure helpers (`par_label()`). Behaviour that needs the tree belongs in a node.
- Split by concern: a `BallTuning`, a `CameraTuning`, a `SurfaceDef` rather than one `GameConfig` with everything.

Prefer a Resource to a `Dictionary` (no types, no editor), to exported values scattered over scenes (not reusable), and to an autoload (hard to test).

## Shared by default

`load()` and `preload()` return the cached Resource: every user of `res://ball/ball_default.tres` gets the same object. Changing one changes it for all, and in the editor it can even end up saved.

- Read-only use: share freely.
- Runtime changes: `var tuning := base_tuning.duplicate()` (`duplicate(true)` copies nested Resources too), or tick `resource_local_to_scene` so each scene instance gets its own copy.
- Keep runtime state (current strokes) out of definition Resources; it goes in a node or a separate runtime object.

## Loading

| | When it loads | Use for |
|---|---|---|
| `const X = preload("res://…")` | when the script loads | what the script always needs; gives autocompletion |
| `load("res://…")` | when the line runs | what is chosen at runtime, never per frame |
| `ResourceLoader.load_threaded_request()` + `load_threaded_get_status()` + `load_threaded_get()` | in the background | a course or biome, during a transition |

An exported variable's default should be `null` or empty: an inspector value overwrites it anyway, and a preloaded default loads for nothing. A preloaded constant lives as long as the script; for something heavy you'll release, hold it in a variable and set it to `null`.

Set a node's properties before `add_child()` when you can: some setters do expensive work once the node is in the tree.

## Materials and shaders

- Materials, meshes and shaders are resources, not built in code.
- One material per look, shared. Per-object differences go through instance uniforms (`instance uniform vec4 tint;` set with `set_instance_shader_parameter()`), so objects still share one material and batch together.
- `StandardMaterial3D`s with the same features share a shader, whatever their values.

## Data structures

- `Array`: fast to iterate, index, and add or remove at the end; slow to insert or remove at the front or middle, and to search by value.
- `Dictionary`: fast lookup, insertion and removal by key; iterates in insertion order.
- `PackedVector3Array`, `PackedInt32Array` and friends for large numeric data.
- Enums compare as integers; strings only when shown or saved.

## Saving

```gdscript
const SAVE_PATH: String = "user://progress.json"
const SAVE_VERSION: int = 1
```

- Save to `user://`, never `res://` (read-only in exports).
- Version the format from the first save, and migrate older versions step by step on load.
- Read with defaults for every missing field, so an old or damaged save still loads.
- Write to a temporary file, then rename it over the old one, so a crash mid-write leaves the last good save.
- Keep settings (sound, haptics) apart from progress (unlocked holes).
- Save at safe points and when the app is paused (see the input and mobile reference).
- Store ids and resource paths, never node paths or object references.

## Untrusted content

Anything that came from outside the build is untrusted: shared levels (planned), downloads, and even the game's own save files, which a player can edit.

- **Never load it as `.tres`, `.tscn` or `.res`.** Godot resources can embed scripts that run when loaded.
- Use plain data: JSON (`JSON.parse_string()`) or `ConfigFile`, then validate every field (type, range, length) and cap sizes and counts before using it.
- No `str_to_var()` / `bytes_to_var()` with objects allowed on such data (`bytes_to_var` without objects is fine).
- No `call()`, `set()` or `get()` with a name read from such data unless it's checked against a `const` allowlist.
- No keys, keystores, signing passwords or tokens in the repo or in `export_presets.cfg`; CI reads them from secrets.
