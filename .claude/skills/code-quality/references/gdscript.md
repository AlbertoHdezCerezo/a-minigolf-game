# GDScript style and typing

The reasoning and examples behind §1 and §3 of the checklist. Based on Godot's GDScript style guide, static typing and warning system pages, GDQuest's guidelines and gdtoolkit.

## A script, in order

```gdscript
@icon("res://ball/ball_icon.svg")
class_name Ball
extends RigidBody3D
## The ball: takes a Shot, rolls, and says when it stops, drops or leaves the course.

signal hit(shot: Shot)
signal stopped(at: Vector3)
signal dropped_in_cup
signal went_out_of_bounds

enum State { RESTING, ROLLING, IN_CUP }

const REST_SPEED: float = 0.05
const REST_FRAMES: int = 10

@export var tuning: BallTuning

var state: State = State.RESTING

var _frames_below_rest_speed: int = 0

@onready var _trail: Trail = %Trail


func _ready() -> void:
	hit.connect(_trail.start)


func _physics_process(_delta: float) -> void:
	if state != State.ROLLING:
		return
	_track_rest()


## Applies a shot. Ignored unless the ball is resting.
func strike(shot: Shot) -> void:
	if state != State.RESTING:
		return
	apply_central_impulse(shot.impulse())
	state = State.ROLLING
	hit.emit(shot)


func _track_rest() -> void:
	if linear_velocity.length() >= REST_SPEED:
		_frames_below_rest_speed = 0
		return
	_frames_below_rest_speed += 1
	if _frames_below_rest_speed >= REST_FRAMES:
		state = State.RESTING
		stopped.emit(global_position)
```

The full order: `@tool`, `@icon`, `@static_unload`; `class_name`; `extends`; `##` doc; signals; enums; constants; static variables; `@export` variables; other variables; `@onready` variables; `_static_init()`; static methods; built-in virtuals (`_init`, `_enter_tree`, `_ready`, `_process`, `_physics_process`, then the rest); overridden custom methods; other methods; inner classes. Public before private inside each group. gdlint's `class-definitions-order` check enforces most of it.

## Formatting

gdformat owns formatting; don't fight it. What it and the style guide expect:

- Tabs for indentation; continuation lines two levels in, except inside arrays, dictionaries and enums (one level).
- Two blank lines around functions and classes; one inside a function to separate steps.
- One statement per line (a short ternary is fine).
- Long conditions wrapped in parentheses, with `and`/`or` starting the continuation line. Prefer `and`, `or`, `not` to `&&`, `||`, `!`.
- No redundant parentheses (`if is_resting():`, not `if (is_resting()):`).
- Spaces around operators and after commas; none inside call parentheses or brackets.
- Multi-line arrays, dictionaries and enums: one item per line, trailing comma.
- Double quotes, unless single quotes avoid escaping.
- Floats keep both zeros (`0.5`, `2.0`); hex in lower case; `_` separators only from a million up.
- `# comment` and `## doc` have a space after the hashes; `#region` and `#endregion` don't.
- 100 characters at most per line; aim for 80.

## Typing

Types make the editor and the compiler catch mistakes, give autocompletion, and let GDScript use faster typed instructions.

- Annotate everything: `var power: float`, `func strike(shot: Shot) -> void`, `const HOLES: Array[HoleDef] = []`.
- `:=` infers from the right-hand side. Use it when the type is obvious there (`var shot := Shot.new()`, `var offset := Vector3.UP * 2.0`). Write the type when it isn't, and always for `get_node()`, `$Path`, `%Name`, `Array.pop_back()`, `Dictionary.get()` and anything else that returns `Variant`: inference would give `Node` or `Variant`.
- Typed collections: `Array[Stroke]`, `Dictionary[StringName, int]`. Nested typed arrays (`Array[Array[int]]`) aren't supported; use a small class. Assign a plain array into a typed one with `typed.assign(plain)`.
- Typed loop variables: `for hole: HoleDef in course.holes:`.
- Typed signal parameters: `signal stopped(at: Vector3)`.
- Typed math functions return typed results: `absf`/`absi`, `ceilf`/`ceili`, `clampf`/`clampi`, `floorf`/`floori`, `lerpf`, `roundf`/`roundi`, `signf`/`signi`, `snappedf`/`snappedi`, and the `Vector2`/`Vector3` methods (`clamp()`, `lerp()`, `round()`).
- Overrides may return a more specific type and accept a more general parameter than the parent.

### Casts and unsafe access

- `x as T` gives `null` when `x` is not a `T`, silently. Use it only when that `null` is handled.
- When a mismatch is a bug, check first: `if body is Ball:` then `var ball: Ball = body`.
- Reading a property or calling a method that only a subclass has, on a reference typed as the base class (`body.strike(...)` on a `Node3D`), is an unsafe access. Check with `is` and use a typed local instead of `has_method()` + `call()`.

## Naming

| Thing | Style | Example |
|---|---|---|
| Files and folders | `snake_case` | `ball/ball_tuning.gd` |
| Class, node, enum name | `PascalCase` (enum singular) | `BallTuning`, `State` |
| Function, variable, signal | `snake_case` | `stroke_count`, `strike()` |
| Constant, enum value | `CONSTANT_CASE` | `REST_SPEED`, `State.IN_CUP` |
| Private member or function | leading `_` | `_trail`, `_track_rest()` |
| Signal | past-tense event | `stopped`, `aim_started`, `aim_finished` |
| Boolean | `is_`, `has_`, `can_` | `is_resting` |
| Signal callback | `_on_<node>_<signal>` | `_on_rest_timer_timeout` |
| Preloaded class constant | `PascalCase` | `const StrokeMark = preload(...)` |

A file holding a named class is the class name in `snake_case` (`BallTuning` → `ball_tuning.gd`). Write words in full; short names are fine for locals inside a few lines. Don't repeat the class in its members (`Course.unlock(hole)`, not `Course.unlock_hole(hole)`).

## Comments and docs

- `##` above a class, signal, export, property or method is its documentation and shows in the editor's help. Document every public one; write it as what it does: "Returns the number of strokes…".
- Other comments are rare and say why: a constraint, an engine quirk with a link, a GDD decision. Never what the next line does, never commented-out code.
- `#region Name` / `#endregion` may fold long sections in the editor; a script that needs many regions probably needs splitting.

## Errors

- `assert(condition, "message")` for things that can only be false through a programmer mistake. Asserts are removed from release builds, so nothing the game needs may happen inside one.
- `push_error()` (or `push_warning()`) plus a safe fallback for bad data: a broken hole file, a missing save field.
- Return early from guard clauses rather than nesting the main path.
- `match` lists a `_:` branch unless it covers every value of an enum; an unmatched value otherwise passes silently.

## Warnings

GDScript warnings are set under Project Settings → Debug → GDScript (turn on Advanced Settings). Each maps to `debug/gdscript/warnings/<name>` and can be Ignore, Warn or Error; an Error stops the script from compiling. The project sets:

| Warning | Level | Why |
|---|---|---|
| `untyped_declaration` | Error | Every declaration is typed. |
| `inferred_declaration` | Ignore | `:=` is allowed when the type is obvious. |
| `unsafe_property_access`, `unsafe_method_access` | Error | No calls on members the static type doesn't have. |
| `unsafe_cast`, `unsafe_call_argument` | Error | Casts and arguments are checked, not trusted. |
| everything else | the engine default (Warn) | Fixed, not ignored. |

Suppress one only when the code is right and the warning can't see it: `@warning_ignore("unused_parameter")` on the line, or `@warning_ignore_start("name")` … `@warning_ignore_restore("name")` around a region, with a one-line reason.

## gdtoolkit

`tools/lint.sh` runs both tools through `uvx` with the version pinned in one place, locally and in CI; `--fix` reformats instead of checking.

- `gdformat` formats; `gdformat --check` fails instead of changing files. `# gdformat: off` / `# gdformat: on` protect a region; `.gdformatrc` sets the line length and excluded folders (`.godot/`, `addons/`).
- `gdlint` checks names (functions, classes, signals, variables, arguments, loop variables, enums, constants, preloads), definition order, unused arguments (prefix `_` to mark one intentionally unused), pointless expressions and `pass`, duplicated loads, calls to another object's private methods, `elif`/`else` after `return`, line length, file length, number of public methods and of arguments, trailing whitespace and mixed indentation. `.gdlintrc` overrides its defaults (dump them with `gdlint -d`). `# gdlint:ignore = check-name` covers the next line; `# gdlint: disable=check-name` … `enable` a region.
- `gdradon cc` reports cyclomatic complexity; a function it rates C or worse is worth a 🔵.
