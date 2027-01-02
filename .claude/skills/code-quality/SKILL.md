---
name: code-quality
description: A Minigolf Game's code-quality checklist for Godot 4 and GDScript — checks and warnings, tests, GDScript style and typing, scene architecture and communication, Resources and data, node lifetime and async, frames and physics, performance on phones and the web, the Compatibility renderer, input and mobile, game code patterns, assets, secrets and project rules. Use while planning or writing game code, and when reviewing a change; the `code-reviewer` agent applies it to every pull request.
---

# Code quality

The conventions every change to the game follows. Apply them while writing code, not only at review. When a file you touch breaks one of them, fix it in the same PR rather than copying the pattern.

Each rule names the label the `code-reviewer` agent gives a breach: 🔴 blocking, 🟡 suggestion, 🔵 question, ⚪ nit. Most sections link a reference file with the reasoning, examples and Godot APIs behind its rules; read it when a rule is unclear or a finding needs explaining.

The spec is the GDD (`docs/gdd/`). A rule that comes from it names the requirement ID (ARC-08, CODE-03); when the two disagree, the GDD wins and this skill is fixed.

| Section | Reference |
|---|---|
| 1. Checks and warnings | [`references/gdscript.md`](references/gdscript.md) §Warnings |
| 2. Tests | [`references/testing.md`](references/testing.md) |
| 3. GDScript style and typing | [`references/gdscript.md`](references/gdscript.md) |
| 4. Scene architecture | [`references/scenes.md`](references/scenes.md) |
| 5. Communication | [`references/scenes.md`](references/scenes.md) §Communication |
| 6. Resources and data | [`references/resources.md`](references/resources.md) |
| 7. Node lifetime and async | [`references/lifetime.md`](references/lifetime.md), and [`references/animation.md`](references/animation.md) for numbers animated from code |
| 8. Frames and physics | [`references/performance.md`](references/performance.md) §Physics |
| 9. Performance on phones and the web | [`references/performance.md`](references/performance.md) |
| 10. Compatibility renderer | [`references/performance.md`](references/performance.md) §Compatibility renderer |
| 11. Input and mobile | [`references/input-and-mobile.md`](references/input-and-mobile.md) |
| 12. Game code patterns | [`references/patterns.md`](references/patterns.md) |
| 13. Assets, secrets and project rules | [`references/resources.md`](references/resources.md) §Untrusted content |

## 1. Checks and warnings

- `tools/lint.sh` passes: gdformat and gdlint on every `.gd` file, with the settings in `.gdformatrc` and `.gdlintrc`. 🔴 It needs only `uv` (`brew install uv`); `tools/lint.sh --fix` reformats. CI runs the same script when the `run-ci` label is added to a PR.
- The project opens and runs with no new errors or warnings in the Output and Debugger panels. 🔴
- The GDScript warnings in the project settings stay as configured: untyped declarations, unsafe property and method access, unsafe casts and unsafe call arguments are errors; inferred declarations are allowed. Loosening one: 🔴 unless the ticket agreed it.
- A suppression (`@warning_ignore`, `@warning_ignore_start`, `# gdlint:ignore`, `# gdlint: disable`, `# gdformat: off`) sits on the narrowest scope and carries a one-line reason. 🟡
- `print()` left in gameplay code: ⚪. Use `print_debug()` or `push_warning()` while working, and remove them before review.

## 2. Tests

- Rules the game depends on (shot maths, holed and lost) live in classes that run without the scene tree, such as `ShotMath` and `LevelGameState`; the ball's physics and rest rule live in the `Ball` scene and are tested by firing shots at it without a screen (CODE-04, ARC-08). 🟡 Stroke counting, the stroke limit, the last lie and unlock order arrive with later prototypes, under the same rule.
- Tests come at three levels (QA-02): unit tests for logic, simulation tests that fire shots without a screen, and scene tests that drive a drag with simulated input. 🟡
- New or changed behaviour in such code gets tests (gdUnit4, run by `tools/test.sh`). 🔴 Feel and visuals are checked by playing, and the PR body says how and where (editor, phone, web build). A behaviour change with neither: 🔴. When it can't be played yet (no web build) and the body says Alberto plays it in the editor at review, naming what to try: 🔵
- A test can fail: it asserts on results, not on the double it set up, and goes red if the code under test is removed. Doubles stand in for dependencies, never for the unit under test. 🔴
- Tests follow Sandi Metz's message rules ([`references/testing.md`](references/testing.md) §Which messages to test): an incoming query is tested by what it returns, an incoming command by its direct public side effect, an outgoing command by asserting it was sent (signal, mock `verify()`, pushed error). Private methods and outgoing queries are not asserted. A test that reaches into private state or tests a `_` method: 🟡
- One behaviour per test, named after it in plain words (`test_slow_ball_drops_into_the_cup`), with arrange, act and assert apart. Requirement IDs go in the suite's `##` doc comment, not in test names (CODE-05). Floats compared with a tolerance. Nodes a test adds are freed by the framework's auto-free helper. 🟡
- Tests don't depend on frame timing or unseeded randomness: they step physics or seed the generator. 🔴
- Don't test the engine (that `add_child` works, that an export shows), private state, or rendering output. ⚪

## 3. GDScript style and typing

- Formatting is gdformat's: tabs, two blank lines around functions and classes, lines of at most 100 characters, trailing commas in multi-line collections. Hand formatting that gdformat would undo: ⚪.
- Static types on every member, local, constant, parameter and return value, including typed collections (`Array[Hole]`, `Dictionary[StringName, int]`) and typed signal parameters. `:=` only when the type is obvious on the same line; `get_node()`, `$`, `Array.pop_back()` and other `Variant` results get an explicit type. 🔴
- Use the typed math functions (`absf`, `clampf`, `clampi`, `lerpf`, `roundi`, `signf`, `Vector3.clamp()`) over the untyped globals. ⚪
- Casts: `is` then a typed local when a mismatch is possible; `as` only when `null` on failure is handled. Calling a method or reading a property on a base-typed reference that only a subclass has: 🔴 (it is an unsafe access).
- Godot 4 syntax only: annotations (`@export`, `@onready`, `@tool`), `signal.emit()`, `signal.connect(callable)`, `await`, `super()`, `instantiate()`. Never `emit_signal("name")` or string `connect`. 🔴
- Names, from the GDScript style guide: `snake_case` files, folders, functions, variables and signals; `PascalCase` classes, nodes and enum names (singular); `CONSTANT_CASE` constants and enum values; a leading `_` on private members, private functions and virtual methods meant to be overridden (CODE-02). 🟡
- Type names (ARC-02): `*Config` for values tuned live (extends `EditableConfig`), `*Data` for data that is authored or passed around, `*Controller` for nodes that turn input into actions, `*Library` for what the rest of the game asks for a level, a biome or a picture (`LevelLibrary`), `*Store` for what reads and writes the files of a kind, under the library when there is one (`LevelStore`). The library of a kind never sits under its store, and neither is called `*Files`, `*Loader` or `*Cache`; pure logic is named after what it computes (`ShotMath`, `CameraFraming`). 🟡
- Names read as plain words: no abbreviations (`pull_distance`, not `pull_dist`); booleans start with `is_`, `has_` or `can_`; signals are past-tense events (`came_to_rest`, `shot_taken`, `aim_started`); a method doesn't repeat its class (`Ball.shoot(velocity)`, not `shoot_ball`); a name says what it is of when its class doesn't (`level_picture` on a menu page, not `picture`); functions that undo each other are a pair of plain opposites that say what happens (`load_level_pictures()` and `unload_level_pictures()`, not `take` and `release`); signal callbacks are `_on_<node>_<signal>`; a signal may also connect straight to a method that already does the job (`level.ball_lost.connect(level.reset)`). 🟡
- Member order, from the style guide: `@tool`/`@icon`; `class_name`; `extends`; `##` doc comment; signals; enums; constants; static variables; `@export` variables; other variables; `@onready` variables; `_static_init()`; static methods; built-in virtuals (`_init`, `_enter_tree`, `_ready`, `_process`, `_physics_process`, the rest); overridden custom methods; other methods; inner classes. Public before private in each group. 🟡
- A member variable used by one method only is a local; locals are declared where first used. 🟡
- `class_name` only on types other scripts use by name; never two scripts with the same `class_name`, and never one that shadows a built-in class (`TileData`). 🔴 for a clash, 🟡 otherwise.
- `match` has a `_:` branch whenever the cases aren't exhaustive over an enum. 🟡
- Overridden virtuals call `super()` when the parent class implements them. 🔴
- Implement only what is used: every public method, signal, export, constant and enum value has a caller in the game, or is named by the ticket the PR implements. Nothing goes in for a later ticket. 🟡
- No magic values: a number or string with a meaning gets a named constant next to its use or, when it is tuning (aim, power, friction, timings, camera, looks), a field in a `*Config` (ARC-03, CODE-04). A colour is never written in code: it comes from the biome palette or a config (ART-01). Repeated string identifiers (actions, groups, animations) are `StringName` constants (`&"reset"`). ⚪ (🟡 for a design value in code)
- Guard clauses return early at the top; the main path is not nested. 🟡
- `assert()` only for programmer mistakes (it is stripped from release builds); bad data gets `push_error()` and a safe fallback. Never put side effects inside an `assert`. 🔴
- `##` doc comments on every public class, method, signal and export, written as what it does ("Returns the power of a pull…"). A class's doc comment also names the requirement IDs it covers (`## … BALL-02, BALL-10.`) (CODE-05). Other comments say why (a constraint, an engine quirk, a GDD decision) in one or two lines; no commented-out code. 🟡

## 4. Scene architecture

- One scene, one concept. If its name needs "and", or it grows past about 15 nodes, look for a part to split out. A split is worth it when the part is reused, can be run on its own, or carries its own logic; a two-node helper used once stays inline. 🟡
- Every scene runs on its own with F6 and sensible defaults: it does not reach outside itself for what it needs. 🟡 A scene that needs something from its parent receives it (see §5) and, as a `@tool` script, reports a missing dependency through `_get_configuration_warnings()`. ⚪
- Composition over inheritance: behaviour comes from small child nodes or child scenes (a surface, a bumper response, a trail). Scene inheritance only when variants share the same node layout and differ in exported values. Script inheritance more than two levels deep: 🔵 asking whether a component would do.
- A child is a child only when it is part of its parent (freeing the parent should free it). Otherwise it is a sibling, kept in place with `top_level`, a plain `Node` in between, or `RemoteTransform3D`. 🟡
- Positioned things are grouped under `Node3D` containers, never with a plain `Node` between two of them (which breaks the transform chain); a plain `Node` root with nothing to inherit, such as `LevelGameLoop`, is fine; a `CollisionShape3D` is a direct child of its body. 🔴
- A part of the game with a start and an end (a level being played, a level selection, a menu) is a `Loop` from `lib/loop/` (ARC-17), added with its transitions in `Game`, the main loop. A loop never quits the game, changes scene or starts another loop, except the ones it holds in its `nested_loop` (ARC-25): it calls `end(outcome)`, as the last thing it does, and the loop around it decides what follows. A loop reads from its `parent_loop` and never commands it. Outcomes are `StringName` constants on the loop. 🔴
- A loop's input comes in through its `LoopController` (ARC-17): the controller says what the player asks for with signals (`reset_requested`) and holds no rules; the loop decides. The loop, its level and the scenes under them read no input of their own. Nothing but the focus, which the main loop gives and each loop passes down to its `nested_loop` (ARC-25), turns a controller on or off. 🟡 A loop's scene run alone with F6 shows but takes no input, because nobody gives it the focus: play the main scene.
- The root of a level or hole is a composition root: it places scenes and wires their signals, with no gameplay logic of its own. 🟡
- Data that needs no tree, no processing and no signals is a `RefCounted` or a `Resource`, not a `Node`. 🟡
- Prototype I has no autoloads: parents wire their children (CODE-03, ARC-14). Adding one: 🔴. From later prototypes on: autoloads only for systems that manage their own data, are needed by the whole game and stand alone (`Events`, `Save`, `Audio`). No gameplay state in them, and no autoload that reaches into scenes. A new autoload: 🔵 asking why a node, a `static func`, a `static var` or a Resource won't do.
- Folders follow ARC-02: one folder per scene, in the group of `scenes/core/` that says what it is for (`game/`, `menu/`, `play/`, `world/`, `data/`, `editor/`), holding its scripts, shaders and materials (`scenes/core/world/ball/ball.tscn`, `ball.gd`, `ball_config.gd`), except `game/`, which is just the game and holds its files itself (`scenes/core/game/game.tscn`); development tools in `scenes/debug/`; building blocks that know nothing about minigolf in `utils/` (`nodes/`, `resources/`, `shaders/`, `scripts/`); the patterns the game is built on in `lib/`, one folder each (`lib/loop/`, `lib/drag_input/`, `lib/parameter_animation/`); `.tres` files in `resources/core/`; files made outside Godot in `assets/`; third-party code in `addons/`; `tests/` mirrors `scenes/`, `utils/` and `lib/`. A scene, its root node and its script share one name. Everything is lowercase `snake_case`, because exported builds are case-sensitive. 🟡
- Dependencies go one way (ARC-02): core uses `utils/` and `lib/`; `utils/` and `lib/` never use core or anything in `scenes/`; core never refers to `scenes/debug/`, which wraps the game instead. Inside core, a group uses only the ones after it: game, menu, play, world, data; the editor uses only the world and the data, and no other group uses the editor. 🔴
- How the player wants things, such as less motion, is asked of `Settings` (`scenes/core/data/settings/`) where it is needed: `Settings.reduces_motion()`. No script declares it, keeps a copy or hands it to its children. 🔴 A new question to the system about the player's device goes in `DeviceSettings` beside it, never in the script that needs the answer. 🟡 `lib/` and `utils/` cannot ask it: whoever places a part of theirs tells it, as `LevelGameHud` fills the `UiSettings` of its theme.

## 5. Communication

- **Call down, signal up.** A node calls methods on its own children; it tells its parent and anyone else what happened through signals. Siblings never reach each other directly: a common ancestor wires them. 🔴 for `get_parent()` chains, `../` paths or absolute `/root/...` paths in gameplay code (CODE-03).
- When a child needs something from outside, the parent injects it, by connecting to the child's signal when it only needs to hear what happened, or by assigning a typed reference through an `@export` or a property when the child must read or call the other node, as `BallFeedback` gets its `subject` (CODE-03); a `Callable` when neither fits. 🟡
- Nodes a script owns are reached through typed `@onready` variables (`@onready var _trail: BallTrail = %Trail`) with unique names or short child paths, never through `get_node()` or `$` inside methods. A node another scene provides is an `@export` typed reference. 🟡 (🔴 inside `_process` or `_physics_process`)
- Signals are connected in `_ready()` (or in the editor when the scene owns both ends), never inside `_process` or repeated callbacks. 🔴 A node whose source can be swapped at runtime connects where it is swapped, disconnecting the old one first, as `BiomePart.apply()` does (ARC-04); a node built in code is connected where it is created.
- No autoloads in Prototype I, so no event bus yet: a parent connects its children's signals, or gives one a typed reference through an export (CODE-03). 🔴 From later prototypes on, events between unrelated systems (gameplay to audio, haptics, camera) go through the `Events` autoload: typed signals, emitted by the system that knows, with a Resource or typed values as payload, never a loose `Dictionary`. A parent talking to its own child through the bus: 🟡 (use a direct call or signal). A bus handler that re-emits what it handles, or a chain of bus handlers that call each other: 🔴 Passing a child's signal up to the parent's own listeners, as `Hole` does with `ball_fell_out`, is fine (ARC-10).
- Groups are an informal interface: a group a script relies on is a `StringName` constant, named in its doc comment. 🟡
- No circular dependencies between scenes or scripts (A preloads B, B preloads A; A listens to B, B calls A). 🔴 Two circles are allowed: the storage convention of §6, where a data class names its store, whose format builds that data class; and `Loop` and `GameLoop`, since a loop can hold loops (ARC-25).

## 6. Resources and data

- No design value in code (CODE-04): tuning lives in `*Config` resources (ARC-03), level data in `*Data` resources, a biome in a `BiomeConfig`. They are typed custom Resources with `class_name`, typed `@export`s grouped with `@export_group` and documented, saved as `.tres` in `resources/core/`: one script, many data files. No one-script-per-hole: a hole is a JSON file in `resources/core/holes/`, and its model is baked from it when it is opened (ARC-05). 🟡
- Resources hold data and small pure helpers; behaviour that needs the tree lives in nodes. 🟡 One huge configuration Resource is split into focused ones. ⚪
- Loaded Resources are shared by every user of that path: `duplicate()` (or `duplicate(true)` for nested data) before changing one at runtime, or mark it `resource_local_to_scene`. 🔴 Configs are the exception: they are shared and edited live on purpose, through `EditableConfig.set_value()`, and their users read the values each time or apply them again on `changed` (ARC-03).
- `preload()` into a `const` for what a script always needs; `load()` only for what is chosen at runtime, never per frame. Large runtime loads use `ResourceLoader.load_threaded_request()` before play needs them. An `@export` default is `null` or empty, not a preload the inspector will overwrite. 🟡
- No materials, meshes or shaders built in code; they are resources. The exceptions are geometry the GDD builds in code: the trail's ribbon at runtime (ARC-09) and the model `TileHoleBuilder` bakes from a hole when it is opened (ARC-05). One shared material per look, with per-instance values through instance uniforms, not a unique material per instance. 🟡
- Enums for fixed sets compared in code; strings only when they are shown or saved. ⚪
- A text the player reads is never written as words, in a scene, in code or in a resource, not even for now: it is a key of `resources/core/translations/en.po`, named whole (`hud.guide.aim`, never built from parts). A scene holds the key where the text was; code calls `tr()` on a `StringName` constant, fills named placeholders with `format()` (`{count}`, not `%d`) and uses `tr_n()` for a text that changes with a number. A label that shows a name the player typed has `auto_translate_mode` disabled. `tests/resources/core/test_translations.gd` checks every scene, script and resource, new ones too; the web page around the game (`web/`) is outside it. A file is added to its `EXEMPT` list only when no player reads its words, with the reason. 🔴
- From later prototypes on (Prototype I keeps no progress): save data and settings are versioned from the first version, saved to `user://`, written so a crash mid-write can't corrupt the last good save, and read with defaults for missing fields. 🔴
- Data kept in a file the game reads and writes itself (a hole, a biome; progress and settings later) goes through `lib/storage/`: a `*Format` (extends `TextFormat` or `JsonFormat`) turns it into text and back and checks every field, a `*Store` (extends `TextStore`) names the format and the largest file, and the data class names its store as `static var store` (`HoleData.store.load_from(path)`, `BiomeConfig.store.save_to(biome, path)`). No other code opens, parses or writes such a file; ids in it are checked with `StorageId`. A kind with many files has a `*Library` that extends `FileLibrary`, which lists, saves, copies and deletes for all of them; a value is copied by `Duplicator`, with a `copied_by` entry only for what is special. `tests/scenes/core/test_stored_data.gd` checks every kind kept as text. A kind kept as images has a `*Library` that extends `FileLibrary` too, with an `ImageStore` (`LevelPictureLibrary`). 🔴 for a second parser or writer of such a file, 🟡 otherwise.
- **Never load player-shared, downloaded or saved-and-reloaded content as `.tres`, `.tscn` or `.res`**: Godot resources can carry scripts that run on load. Configs and biomes the debug tools save into the project (`resources/core/`, DBG-01, DBG-02) are authored content, not this; anything read back from `user://` is. That data is plain (JSON or `ConfigFile`), validated field by field with size and count limits. No `str_to_var` or `bytes_to_var` with objects allowed, and no `call()`/`set()` with names from such data unless they are checked against an allowlist. 🔴

## 7. Node lifetime and async

- Nodes are freed with `queue_free()`, never `free()`. 🔴
- After every `await`, the code checks that what it uses is still valid (`is_instance_valid()`) and that the state is still what it expected; work that must happen runs before the `await`. 🔴
- `_ready()` finishes everything other nodes read from this one before its first `await`; otherwise the node exposes an `initialized` signal. 🔴
- An `await` on a signal that may already have fired, or may never fire, has a guard or a timeout. 🔴
- A lambda connected to a signal that captures a node, or doesn't use `self`, is disconnected in `_exit_tree()` or replaced with a bound method. Fire-and-forget connections use `CONNECT_ONE_SHOT`. 🔴
- A number animated from code that can be sent elsewhere halfway (a fade, a press, a lean) is a `ParameterAnimation` from `lib/parameter_animation/` ([`references/animation.md`](references/animation.md)). A script that keeps a `Tween` of its own to kill and start again for it, or eases it by hand in `_process`: 🟡
- Any other tween (several steps, or several properties at once) is created with `create_tween()` on the node it animates, so it dies with it; two tweens never drive the same property at once; a running tween is killed before a new one replaces it. 🟡
- `call_deferred()` only to cross a frame, leave a physics callback or break a call cycle, with a one-line reason. 🟡
- `@tool` scripts guard game work with `Engine.is_editor_hint()` and check `is_inside_tree()` before touching the tree from a setter. 🔴
- Timers for infrequent work, not a counter in `_process`. ⚪

## 8. Frames and physics

- Gameplay and physics in `_physics_process` (fixed tick), visuals in `_process`; the engine moves and spins the ball in the physics step, the trail follows it there, and physics interpolation smooths them (ARC-01), while per-frame visuals such as the occlusion cutout stay in `_process` (ARC-07); everything time-based scales by `delta` and still behaves at 30, 60 and 120 fps and after a 200 ms hitch. 🔴
- The ball is a `RigidBody3D` that the physics engine moves (ARC-08). `Ball` changes its velocity only inside `_integrate_forces()`; the tee and resets go through `Ball.place_at()`, and a shot through `Ball.shoot()`. Anything else that sets its position or velocity, or a second physics step of our own: 🔴
- The Jolt settings that size the engine for a small ball (penetration slop, speculative contact distance, bounce threshold, maximum angular velocity) are set in the project settings and explained in ARC-08. Changing one without the ball tests and a play check: 🔴
- The ball's tuning (radius, mass, grip, gravity, rolling, bounce, rest rule) lives in `BallConfig`, which `Ball` applies to its body, shape and physics material; values set by hand on the body or in the scene instead: 🟡
- Collision shapes are primitives (sphere, box, capsule, convex) on anything that moves; `ConcavePolygonShape3D` (trimesh) only on static geometry. 🔴 on a moving body.
- Collision layers and masks are named in the project settings and as narrow as the interaction needs. 🟡
- The cup and out-of-bounds checks are sensors: the cup's `Area3D` and the level's report the ball, and the pure `LevelGameState` turns the reports into holed and lost (ARC-05, ARC-10, ARC-14). Other detection uses `Area3D` signals (`body_entered`, `body_exited`) too, rather than per-frame distance checks. 🟡
- The physics tick stays at 60 steps per second with physics interpolation on, and the frame rate is capped at 60, or at a steady 30 where a platform can't hold it (ARC-01). A change to any of them: 🔵
- Bodies that can rest have `can_sleep` on; nodes with nothing to do stop processing (`set_process(false)`). ⚪
- Behaviour that depends on randomness uses a seeded `RandomNumberGenerator` the code owns. 🟡

## 9. Performance on phones and the web

- Measure before optimising, on a real phone and in the web build, with the profiler and monitors; the PR says what was measured when it claims a speed-up. 🔵 when it doesn't.
- No allocations in `_process`, `_physics_process` or input handlers: no new arrays, dictionaries, strings (including `print` and `%` formatting), `new()` or `instantiate()`. Reuse, cache or pool. 🟡 (🔴 in the ball's roll or the aim drag)
- No node lookups, `get_nodes_in_group()`, or `load()` per frame. 🔴
- Short-lived objects that appear often (particles, impact records, sound players) come from a pool. 🟡
- Draw calls stay low (around 500 at most on phones): shared materials, texture atlases, `MultiMeshInstance3D` for repeated props, static meshes merged when the hole is baked (ARC-05). 🟡
- Transparency covers small areas, with few stacked layers; shadows only where they read; shaders as simple as the look allows. 🟡
- Textures use VRAM compression with mipmaps for 3D, sized for a phone screen; the project imports ETC2/ASTC. Long audio streams; short sounds are loaded. 🟡
- Heavy work (loading a course, building a level) happens during a transition or on a loading thread, never on a frame of play. 🟡
- Anything whose cost grows with holes, tiles or strokes: 🔵 asking what bounds it.

## 10. Compatibility renderer

- The game runs in the Compatibility renderer, the only one on the web and the one for low-end phones. A setting, node or shader that needs Forward+ or Mobile: 🔴
- Not available there, so never relied on: volumetric fog, SDFGI, VoxelGI, screen-space reflections and indirect light, TAA, FXAA, SMAA, FSR, compute shaders, particle trails and collisions with SDFs, depth-of-field blur, subsurface scattering, light projectors, contact shadows. 🔴
- Lights: at most 8 omni and 8 spot lights per mesh, shadowed lights cost an extra pass each; two reflection probes per mesh. Baked lightmaps render, but are baked on a machine with a modern GPU. 🟡
- Screen and depth textures work but cost fill rate on phones: 🔵 asking whether the effect needs them.

## 11. Input and mobile

- All touch and mouse input goes through the one input layer (a loop's `LoopController` with its `DragInputRouter`, and the `Draggable`s connected to it, ARC-11, ARC-17), which turns touch and mouse into the same gestures; no other script reads raw `InputEventScreenTouch`, `InputEventScreenDrag` or mouse events. 🔴
- New input is read in a loop's controller or in a node under it, so it goes quiet when the loop loses the focus (ARC-17). A `Draggable` gets its router from whoever wires its part of the game (`Draggable.connect_all_in`); no group or global lookup ties input to its listeners. 🟡
- Gameplay input is handled in `_unhandled_input()`, so UI can take events first, and marked handled once used. No polling of input in `_process`. 🟡
- Actions and gestures have names (Input Map actions, gesture constants), not hard-coded keys or buttons. 🟡
- A second finger, a finger lifted outside the window, emulated mouse events from touch, and zero-length, very short and very long drags are handled on purpose. 🔴
- Input that arrives in a state that should ignore it is ignored: a shot drag while the ball moves (SHOT-03), anything during a hole transition. Resetting and turning the view work while the ball rolls (FLOW-03, SCN-07). 🔴
- When gestures can compete (the shot, turning the view, the reset tap), the code makes clear which one wins and when. 🔵
- The app going to the background and back (`NOTIFICATION_APPLICATION_PAUSED`, `NOTIFICATION_APPLICATION_RESUMED`, focus in and out) mid-shot or mid-transition keeps a consistent state: a drag in progress is cancelled (ARC-11). From later prototypes on, progress is saved on pause. Android's back gesture (`NOTIFICATION_WM_GO_BACK_REQUEST`) does what the GDD says. 🔴
- Layouts are portrait and keep touch targets and anything that matters inside `DisplayServer.get_display_safe_area()`. 🟡
- Haptics (`Input.vibrate_handheld()`) and sound follow the player's settings. 🟡
- Every interaction gives the feedback the GDD describes; one that gives none is a 🔵. A new button or HUD element where a gesture or the world could do the job: 🔵 naming the GDD requirement it works against.

## 12. Game code patterns

Suggest a pattern only when it removes a real bug risk, duplication or coupling in the change, never for its own sake, and explain it in plain words first. 🟡 [`references/patterns.md`](references/patterns.md) covers each with what it fixes, how it looks in Godot, and when not to use it: loops, feedback, state machine (enum, node-based, pushdown, hierarchical), observer and event bus, command, type object and data-driven Resources, component, object pool, strategy, dependency injection and services, sequencer, dirty flag.

Smells to look for first: 🟡
- a new part of the game (a level being played, a level selection, a menu) wired into another part, or deciding itself what comes next: a `Loop` that ends with an outcome, with its transition declared in `Game` (ARC-17, [`references/patterns.md`](references/patterns.md) §Loops);
- `FileAccess`, `JSON` or a `.tmp` file used to keep the game's own data, outside a format or a store: a `*Format` and a `*Store` from `lib/storage/` ([`references/resources.md`](references/resources.md) §Data kept in files);
- a thing that owns a sound player, a particle node or a pulse and plays it itself, or a new effect written outside the thing's `Feedback`: a `FeedbackChannel` under an event of its feedback (ARC-18, [`references/patterns.md`](references/patterns.md) §Feedback);
- booleans that can contradict each other (`is_rolling`, `can_hit`, `is_transitioning`): a state machine;
- input code moving the ball directly: `ShotController` turns the drag into an `AimData` and calls `Ball.shoot(velocity)` (ARC-12);
- the ball calling audio, camera or UI: signals (and the event bus, from later prototypes on); what answers the ball itself goes through its feedback;
- `if OS.has_feature("mobile")` branches in input or gameplay code: a strategy behind the input layer (the one platform branch the GDD asks for, quitting or restarting when holed, stays in `Game`: FLOW-02);
- `instantiate()` and `queue_free()` for things that come and go every shot: a pool.

## 13. Assets, secrets and project rules

- Every third-party asset, addon, font or tool output that ships has a row in `CREDITS.md` with a licence that allows commercial use. 🔴
- A new addon, plugin or tool is approved by Alberto in the ticket or PR. 🔴 when it is not.
- No keys, keystores, signing passwords or tokens in the repo, in `export_presets.cfg` or in exported files; CI reads them from secrets. 🔴
- `.godot/` is never committed; `.uid` and `.import` files are. Line endings follow the repo's `.gitattributes` (LF). Large binaries go through Git LFS once it is set up. 🔴
- Release exports exclude debug features and editor-only tools. 🔴
- The project makes two apps, the game and the level editor (PLAT-04). A file in `resources/` or `assets/` that only one of them uses is in the `exclude_filter` of the other's preset in `export_presets.cfg`, and one that both use is in neither. 🟡 when it is carried for nothing, 🔴 when an app lacks a file it needs: no test sees that, so export and open the app when a filter changes.
- Commits, branch and PR follow `git-workflow`: Conventional Commits with the issue number when there is one, one topic, and no assistant name, tag, `Co-Authored-By` or "Generated with" line anywhere. 🔴 for attribution, 🟡 otherwise.
- Code that contradicts the GDD: 🔵. The GDD is fixed first, or the code follows it.

## Sources

Written in our own words from: Godot's documentation (GDScript style guide, static typing, warning system, the Best practices section, performance and renderer pages; CC BY 3.0), GDQuest's GDScript guidelines, the gdtoolkit linter rules, and the MIT-licensed Claude skills [GodotPrompter](https://github.com/jame581/GodotPrompter) (code review, scene organization, optimization, testing, GDScript patterns and advanced, event bus, resources, mobile), [jwynia/agent-skills](https://github.com/jwynia/agent-skills) (Godot best practices) and [wshobson/agents](https://github.com/wshobson/agents) (GDScript patterns), plus the review checklist of this repo's first version. Numbers that come from the community skills (draw-call budgets, scene size) are rules of thumb, not engine limits.
