# Resources, data and saving

The reasoning and examples behind §6 and §13 of the checklist. Based on Godot's Best practices pages (data and logic preferences, Godot interfaces) and the resource-pattern and save-load guidance of the community skills.

## Data lives in Resources

A custom Resource is a typed data class you edit in the inspector and save as `.tres`. One script, many data files: every biome is a `BiomeConfig` file, not a script. No design value is written in code (CODE-04).

GDD 1's type names say what a class holds (ARC-02):

- **`*Config`**: values tuned by playing. It extends `EditableConfig`, a Resource the config panel can edit live (ARC-03, DBG-01).
- **`*Data`**: data that is authored or passed around. Authored data is a Resource (`CourseTile`, `CourseGridData`); data that is only passed around (`AimData`, `BallImpactData`, `DragData`) can be a plain `RefCounted`.

```gdscript
class_name BallConfig
extends EditableConfig
## The ball's tunable values. BALL-01 to BALL-05, BALL-10.

## In metres: world units are real metres.
@export_range(0.01, 0.05, 0.001) var radius: float = 0.021

@export_group("Rest")
## On the ground and slower than this, the ball starts counting towards rest.
@export_range(0.0, 0.5, 0.01) var rest_speed: float = 0.05
## How long it must stay that slow to count as stopped.
@export_range(0.0, 2.0, 0.05) var rest_time: float = 0.3
```

The script of a config goes with the scene it configures (`ball/ball_config.gd`); the `.tres` files go in `resources/core/`.

- `class_name` makes it appear in the "New Resource" dialog; `@icon` gives it an icon.
- Group exports with `@export_group` / `@export_subgroup` (`@export_group("")` ends a group); document each with `##`.
- Collections are typed: `@export var biomes: Array[BiomeConfig] = []`.
- Use the specific export hints: `@export_range`, `@export_enum`, `@export_file("*.tscn")`, `@export_multiline`, `@export_flags`.
- Keep Resources to data and small pure helpers (`get_display_name()`). Behaviour that needs the tree belongs in a node.
- Split by concern: a `BallConfig`, a `ShotConfig`, a `CameraConfig` rather than one `GameConfig` with everything; `BiomeConfig` is made of six small ones.

Prefer a Resource to a `Dictionary` (no types, no editor), to exported values scattered over scenes (not reusable), and to an autoload (hard to test).

## Shared by default

`load()` and `preload()` return the cached Resource: every user of `res://resources/core/ball_config.tres` gets the same object. Changing one changes it for all, and in the editor it can even end up saved.

- Read-only use: share freely.
- Runtime changes: `var copy := base.duplicate()` (`duplicate(true)` copies nested Resources too), or tick `resource_local_to_scene` so each scene instance gets its own copy.
- Keep runtime state (the ball's motion) out of definition Resources; it goes in a node or a separate runtime object.
- **Configs are shared on purpose.** The config panel changes the one object every user holds, through `EditableConfig.set_value()`, which emits `changed`. Code that uses a config reads its values each time, or applies them again on `changed` (ARC-03). Don't duplicate a config to change it, and don't cache its values where a live edit can't reach them.

## Loading

| | When it loads | Use for |
|---|---|---|
| `const X = preload("res://…")` | when the script loads | what the script always needs; gives autocompletion |
| `load("res://…")` | when the line runs | what is chosen at runtime, never per frame |
| `ResourceLoader.load_threaded_request()` + `load_threaded_get_status()` + `load_threaded_get()` | in the background | a course or biome, during a transition |

An exported variable's default should be `null` or empty: an inspector value overwrites it anyway, and a preloaded default loads for nothing. A preloaded constant lives as long as the script; for something heavy you'll release, hold it in a variable and set it to `null`.

Set a node's properties before `add_child()` when you can: some setters do expensive work once the node is in the tree.

## Materials and shaders

- Materials, meshes and shaders are resources, not built in code. The exceptions are geometry the GDD builds in code: the trail's ribbon, laid in chunks at runtime (ARC-09), and the model `TileHoleBuilder` bakes from a hole when it is opened (ARC-05).
- Colours are never written in code. The biome colours the world, through global shader parameters the shaders read (ARC-04, ARC-16); the ball and the HUD carry their own colours in their configs (ART-01).
- One material per look, shared. Per-object differences go through instance uniforms (`instance uniform vec4 tint;` set with `set_instance_shader_parameter()`), so objects still share one material and batch together.
- `StandardMaterial3D`s with the same features share a shader, whatever their values.

## Data structures

- `Array`: fast to iterate, index, and add or remove at the end; slow to insert or remove at the front or middle, and to search by value.
- `Dictionary`: fast lookup, insertion and removal by key; iterates in insertion order.
- `PackedVector3Array`, `PackedInt32Array` and friends for large numeric data.
- Enums compare as integers; strings only when shown or saved.

## Saving

From later prototypes on: Prototype I keeps no progress. The configs and biomes its debug tools save are project files in `resources/core/` (DBG-01, DBG-02), not save data.

```gdscript
const SAVE_PATH: String = "user://progress.json"
const SAVE_VERSION: int = 1
```

- Save to `user://`, never `res://` (read-only in exports).
- Version the format from the first save, and migrate older versions step by step on load.
- Read with defaults for every missing field, so an old or damaged save still loads.
- Write to a temporary file, then rename it over the old one, so a crash mid-write leaves the last good save: `FileStore.save_to()` does (see Data kept in files).
- Keep settings (sound, haptics) apart from progress (unlocked holes).
- Save at safe points and when the app is paused (see the input and mobile reference).
- Store ids and resource paths, never node paths or object references.

## Data kept in files

What the game reads from and writes to its own files (levels, biomes; progress and settings from later prototypes on) is built one way, with `lib/storage/`. Three small classes per kind of data, and a library when it has many files:

```gdscript
class_name HoleFormat           # what the text says: parse it, write it, check every field
extends JsonFormat

func _read(source: Dictionary) -> Parsed: ...
func _to_text(value: Variant) -> String: ...
```

```gdscript
class_name HoleStore            # the disk: which format, and the largest file read
extends TextStore

const MAX_FILE_BYTES: int = 1 << 20

func _init() -> void:
	super(HoleFormat.new(), MAX_FILE_BYTES)
```

```gdscript
class_name HoleData             # the data names its store
static var store := HoleStore.new()
```

```gdscript
class_name HoleLibrary          # all the files of the kind: the game's and the person's
extends FileLibrary

func _init(directories: PackedStringArray = ...) -> void:
	super(HoleData.store, directories)
```

```gdscript
var parsed: Parsed = HoleData.store.load_from(path)
if parsed.value == null:
	push_warning(parsed.error)
	return
var hole: HoleData = parsed.value
HoleData.store.save_to(hole, path)
```

- The **format** knows nothing of the disk. It refuses a text whole, with a reason a person can act on, and never guesses. `JsonFormat` already refuses what is not JSON or not an object; `_to_text` returns an empty text for a value of another kind.
- The **store** adds nothing but its format and its limit. `TextStore` refuses a missing or too large file, and saves through a draft beside the old file, so a failed save loses nothing. A value that could not be read back is not saved (`ERR_INVALID_DATA`).
- The **data class** stays plain data: its one line names the store, so a caller never needs the store's name.
- The **library** names its store and its folders. Listing, saving, deleting, free ids and copies under a new name (`copy_of()`) are `FileLibrary`'s, and are never written again. So is the care for a saved file that cannot be read: once `read()` has refused it, `save()` sets it aside before a new one takes its place. One that also lists what is no file of its own, as `ColourPaletteLibrary` does the colours of the biomes, extends `ids()`, `has()` and `read()`.
- A **copy** is made by `Duplicator`, attribute by attribute. A class names only the attributes that are not simply duplicated, in a `static var copied_by` beside its store, each with a function that is given the original (`HoleData` copies each of its layers). An object of ours, or a list of objects, needs an entry: without one it is an error. A part that shares something on purpose writes its own `copy()`, as `HoleLayer` does with its tiles.
- **Images** go through the same library with another store: `FileStore` is what any kind of file needs, `TextStore` adds the format and `ImageStore` the PNG and how Godot imports it. So `LevelPictureLibrary` extends `FileLibrary` and gives it an `ImageStore`. It adds only what is special: the id of a picture says what its level looks like, and a new one deletes the outdated one. An `ImageStore` is given an `Image` and gives back a `Texture2D`.
- `Parsed` holds the value or the reason, never both: check `value == null`, then give the value its type.
- Ids written in such files, and used as file names, pass `StorageId.is_valid()`.
- Code that needs the text itself (a watcher comparing it) asks the store: `store.text_at(path)`, then `store.read(text)`.
- `tests/scenes/core/test_stored_data.gd` finds every class with a `store` and every `TextStore` by itself, and fails until each store belongs to one data class, loads back what it saves, and refuses other text with a reason. Its first test names the kinds the game stores: a new kind is added there.
- A format and a store are shared by every caller (one instance in the static `store`), so they hold no state of a read or a save in members: pass it down as parameters.
- Configs saved by the debug tools as `.tres` in `resources/core/` are project files, not this.

## Texts and translations

The texts the player reads live in one gettext file per language, `resources/core/translations/<language>.po`, loaded by the project settings (Localization). `en.po` is the one the others are written from; a key a language lacks is read from it, because Godot's fallback locale is `en` unless the project settings name another.

```po
msgid "hud.guide.aim"
msgstr "Pull back to aim"

msgid "editor.move.outside"
msgid_plural "editor.move.outside"
msgstr[0] "{count} tile outside"
msgstr[1] "{count} tiles outside"
```

- **A key** is lowercase words with dots between them, from the part of the game to the text: `hud.guide.aim`, `editor.undo.hint`. Its first word is one of the `AREAS` of the translations spec.
- **In a scene** the key goes where the text was (`text = "hud.guide.aim"`). A `Label` or `Button` draws the text of a key on its own, and so does a `Ui*` component that hands its text to one, except the title of a `UiTab`, `UiListRow`, `UiThumbnail` or `UiBrowserItem`, which is a name shown as it is given; a control that draws its own text calls `atr()`.
- **In code**: `tr(KEY)` with the key as a `StringName` constant; values go in by name, `tr(KEY).format({reason = error})`, so a language can move them; a text that changes with a number is `tr_n(KEY, KEY, count)`, and the file gives each form.
- **A name the player typed** is not a key: the label that shows it sets `auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED`.
- **Keys are written whole**, never glued from parts, so the spec can find them: it fails on a key with no text, a key nobody uses, and words left in any scene, script or resource.
- **Every file is checked**, a new one without being listed. The spec's `EXEMPT` list names the few that can hold words, each with why: development tools, names a person can change, messages for the programmer. A text a player reads is no reason to add one.
- **What the spec can't see** is for the review: in a script, a single word in lower case or in capitals (`"score"`, `"OK"`), a text in triple quotes, and a text built from parts. A node named in code is a `StringName` (`&"Ball"`), so it is not taken for a text.

## Untrusted content

Anything that came from outside the build is untrusted: shared levels (planned), downloads, and even the game's own save files, which a player can edit.

- **Never load it as `.tres`, `.tscn` or `.res`.** Godot resources can embed scripts that run when loaded.
- Use plain data: JSON or `ConfigFile`, then validate every field (type, range, length) and cap sizes and counts before using it. A format and a store from `lib/storage/` are where that lives (see Data kept in files).
- No `str_to_var()` / `bytes_to_var()` with objects allowed on such data (`bytes_to_var` without objects is fine).
- No `call()`, `set()` or `get()` with a name read from such data unless it's checked against a `const` allowlist.
- No keys, keystores, signing passwords or tokens in the repo or in `export_presets.cfg`; CI reads them from secrets.
