# GDScript style and typing

The reasoning and examples behind §1 and §3 of the checklist. Based on Godot's GDScript style guide, static typing and warning system pages, GDQuest's guidelines and gdtoolkit.

## A script, in order

```gdscript
@icon("res://assets/icons/ball.svg")
class_name Ball
extends RigidBody3D
## The golf ball: a rigid body the physics engine moves. Adds rolling resistance, the rest
## rule and the signals for what happened. BALL-01 to BALL-10, SHOT-01.

## A shot sent the ball off with `velocity`.
signal shot_taken(velocity: Vector3)
## The ball has stayed still long enough and can be shot again (BALL-10).
signal came_to_rest
## The ball hit a wall. `impact` is reused: read it at once.
signal wall_hit(impact: BallImpactData)

## The ball's tuning, applied to the body at start and whenever it changes.
@export var config: BallConfig

## True once the ball has stayed still long enough: only then can it be shot.
var is_at_rest: bool = true

var _still_time: float = 0.0
var _impact: BallImpactData = BallImpactData.new()

@onready var _feedback: BallFeedback = %Feedback


func _ready() -> void:
	wall_hit.connect(_feedback.hit_wall)


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if is_at_rest:
		return
	_read_contacts(state)
	_update_rest(state)


## Sends the ball off. Ignored unless the ball is at rest (SHOT-03).
func shoot(velocity: Vector3) -> void:
	if not is_at_rest:
		return
	is_at_rest = false
	linear_velocity = velocity
	shot_taken.emit(velocity)


func _update_rest(state: PhysicsDirectBodyState3D) -> void:
	_still_time += state.step
	if _still_time < config.rest_time:
		return
	is_at_rest = true
	came_to_rest.emit()
```

The example shows the order of a script, not the final `Ball`: ARC-09 has its shape, and the names it doesn't give (`hit_wall`, `_report`, `position`) are only illustrative.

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

- Annotate everything: `var power: float`, `func shoot(velocity: Vector3) -> void`, `const HOLED: StringName = &"holed"`.
- `:=` infers from the right-hand side. Use it when the type is obvious there (`var impact := BallImpactData.new()`, `var offset := Vector3.UP * 2.0`). Write the type when it isn't, and always for `get_node()`, `$Path`, `%Name`, `Array.pop_back()`, `Dictionary.get()` and anything else that returns `Variant`: inference would give `Node` or `Variant`.
- Typed collections: `Array[BallImpactData]`, `Dictionary[StringName, int]`. Nested typed arrays (`Array[Array[int]]`) aren't supported; use a small class. Assign a plain array into a typed one with `typed.assign(plain)`.
- Typed loop variables: `for impact: BallImpactData in impacts:`.
- Typed signal parameters: `signal shot_taken(velocity: Vector3)`.
- Typed math functions return typed results: `absf`/`absi`, `ceilf`/`ceili`, `clampf`/`clampi`, `floorf`/`floori`, `lerpf`, `roundf`/`roundi`, `signf`/`signi`, `snappedf`/`snappedi`, and the `Vector2`/`Vector3` methods (`clamp()`, `lerp()`, `round()`).
- Overrides may return a more specific type and accept a more general parameter than the parent.

### Casts and unsafe access

- `x as T` gives `null` when `x` is not a `T`, silently. Use it only when that `null` is handled.
- When a mismatch is a bug, check first: `if body is Ball:` then `var ball: Ball = body`.
- Reading a property or calling a method that only a subclass has, on a reference typed as the base class (`body.shoot(...)` on a `Node3D`), is an unsafe access. Check with `is` and use a typed local instead of `has_method()` + `call()`.

## Naming

| Thing | Style | Example |
|---|---|---|
| Files and folders | `snake_case` | `ball/ball_config.gd` |
| Class, node, enum name | `PascalCase` (enum singular) | `BallConfig`, `Phase` |
| Function, variable, signal | `snake_case` | `pull_distance`, `shoot()` |
| Constant, enum value | `CONSTANT_CASE` | `GROUP`, `Phase.SETTLING` |
| Private member or function | leading `_` | `_motion`, `_report()` |
| Signal | past-tense event | `came_to_rest`, `aim_started`, `shot_fired` |
| Boolean | `is_`, `has_`, `can_` | `is_at_rest` |
| Signal callback | `_on_<node>_<signal>`, or connect straight to a method that does the job | `_on_level_holed_out`, `ball_lost.connect(level.reset)` |
| Preloaded class constant | `PascalCase` | `const Flag = preload(...)` |
| Values tuned live | `*Config`, extends `EditableConfig` | `BallConfig`, `ShotConfig` |
| Data authored or passed around | `*Data` | `AimData`, `BallImpactData` |
| Node that turns input into actions | `*Controller` | `ShotController` |
| What the game asks for a level, a biome or a picture | `*Library` | `LevelLibrary`, `LevelPictureLibrary` |
| What reads and writes the files of a kind | `*Store`, under the library when there is one | `LevelStore`, `LevelPictureStore` |
| Something of a thing its class doesn't name | with the thing | `level_picture` on a menu page, not `picture` |
| Functions that undo each other | a pair of plain opposites | `load_level_pictures()`, `unload_level_pictures()` |
| Pure logic | what it computes | `ShotMath`, `CameraFraming` |

A file holding a named class is the class name in `snake_case` (`BallConfig` → `ball_config.gd`). Write words in full; short names are fine for locals inside a few lines. Don't repeat the class in its members (`Ball.shoot(velocity)`, not `Ball.shoot_ball(velocity)`). CODE-02 repeats the rules the GDD relies on; the type names are ARC-02's.

## Comments and docs

- `##` above a class, signal, export, property or method is its documentation and shows in the editor's help. Document every public one; write it as what it does: "Returns the power of a pull…".
- A class's doc comment names the requirement IDs it covers (CODE-05), as `Ball`'s does above. Test suites, commits and pull requests cite them too.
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
