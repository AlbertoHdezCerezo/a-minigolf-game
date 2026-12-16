---
name: code-quality
description: A Minigolf Game's code-quality checklist for Godot 4 and GDScript — checks and warnings, tests, GDScript style and typing, scene architecture and communication, Resources and data, node lifetime and async, frames and physics, performance on phones and the web, the Compatibility renderer, input and mobile, game code patterns, assets, secrets and project rules. Use while planning or writing game code, and when reviewing a change; the `code-reviewer` agent applies it to every pull request.
---

# Code quality

The conventions every change to the game follows. Apply them while writing code, not only at review. When a file you touch breaks one of them, fix it in the same PR rather than copying the pattern.

Each rule names the label the `code-reviewer` agent gives a breach: 🔴 blocking, 🟡 suggestion, 🔵 question, ⚪ nit. Most sections link a reference file with the reasoning, examples and Godot APIs behind its rules; read it when a rule is unclear or a finding needs explaining.

| Section | Reference |
|---|---|
| 1. Checks and warnings | [`references/gdscript.md`](references/gdscript.md) §Warnings |
| 2. Tests | [`references/testing.md`](references/testing.md) |
| 3. GDScript style and typing | [`references/gdscript.md`](references/gdscript.md) |
| 4. Scene architecture | [`references/scenes.md`](references/scenes.md) |
| 5. Communication | [`references/scenes.md`](references/scenes.md) §Communication |
| 6. Resources and data | [`references/resources.md`](references/resources.md) |
| 7. Node lifetime and async | [`references/lifetime.md`](references/lifetime.md) |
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

- Rules the game depends on (stroke counting, the stroke limit, out of bounds and the last lie, ball rest, cup capture, unlock order) live in code that runs without the full game: a `RefCounted` class, a `Resource` method or a small scene. 🟡
- New or changed behaviour in such code gets tests in the project's test framework, once it exists. 🔴 Until then, and for feel and visuals, the PR body says how the change was played and where (editor, phone, web build). A behaviour change with neither: 🔴. When it can't be played yet (no web build) and the body says Alberto plays it in the editor at review, naming what to try: 🔵
- A test can fail: it asserts on results, not on the double it set up, and goes red if the code under test is removed. Doubles stand in for dependencies, never for the unit under test. 🔴
- One behaviour per test, named after it (`test_ball_out_of_bounds_returns_to_last_lie`). Floats compared with a tolerance. Nodes a test adds are freed by the framework's auto-free helper. 🟡
- Tests don't depend on frame timing or unseeded randomness: they step physics or seed the generator. 🔴
- Don't test the engine (that `add_child` works, that an export shows), private state, or rendering output. ⚪

## 3. GDScript style and typing

- Formatting is gdformat's: tabs, two blank lines around functions and classes, lines of at most 100 characters, trailing commas in multi-line collections. Hand formatting that gdformat would undo: ⚪.
- Static types on every member, local, constant, parameter and return value, including typed collections (`Array[Hole]`, `Dictionary[StringName, int]`) and typed signal parameters. `:=` only when the type is obvious on the same line; `get_node()`, `$`, `Array.pop_back()` and other `Variant` results get an explicit type. 🔴
- Use the typed math functions (`absf`, `clampf`, `clampi`, `lerpf`, `roundi`, `signf`, `Vector3.clamp()`) over the untyped globals. ⚪
- Casts: `is` then a typed local when a mismatch is possible; `as` only when `null` on failure is handled. Calling a method or reading a property on a base-typed reference that only a subclass has: 🔴 (it is an unsafe access).
- Godot 4 syntax only: annotations (`@export`, `@onready`, `@tool`), `signal.emit()`, `signal.connect(callable)`, `await`, `super()`, `instantiate()`. Never `emit_signal("name")` or string `connect`. 🔴
- Names, from the GDScript style guide: `snake_case` files, folders, functions, variables and signals; `PascalCase` classes, nodes and enum names (singular); `CONSTANT_CASE` constants and enum values; a leading `_` on private members, private functions and virtual methods meant to be overridden. 🟡
- Names read as plain words: no abbreviations (`stroke_count`, not `strk_cnt`); booleans start with `is_`, `has_` or `can_`; signals are past-tense events (`stopped`, `dropped_in_cup`, `aim_started`); a method doesn't repeat its class (`Course.unlock(hole)`, not `unlock_hole`); signal callbacks are `_on_<node>_<signal>`. 🟡
- Member order, from the style guide: `@tool`/`@icon`; `class_name`; `extends`; `##` doc comment; signals; enums; constants; static variables; `@export` variables; other variables; `@onready` variables; `_static_init()`; static methods; built-in virtuals (`_init`, `_enter_tree`, `_ready`, `_process`, `_physics_process`, the rest); overridden custom methods; other methods; inner classes. Public before private in each group. 🟡
- A member variable used by one method only is a local; locals are declared where first used. 🟡
- `class_name` only on types other scripts use by name; never two scripts with the same `class_name`, and never one that shadows a built-in class (`TileData`). 🔴 for a clash, 🟡 otherwise.
- `match` has a `_:` branch whenever the cases aren't exhaustive over an enum. 🟡
- Overridden virtuals call `super()` when the parent class implements them. 🔴
- Implement only what is used: every public method, signal, export, constant and enum value has a caller in the game, or is named by the ticket the PR implements. Nothing goes in for a later ticket. 🟡
- No magic values: a number or string with a meaning gets a named constant next to its use or, when it is tuning (aim, power, friction, timings, camera), a field in a Resource. Repeated string identifiers (actions, groups, animations) are `StringName` constants (`&"aim"`). ⚪
- Guard clauses return early at the top; the main path is not nested. 🟡
- `assert()` only for programmer mistakes (it is stripped from release builds); bad data gets `push_error()` and a safe fallback. Never put side effects inside an `assert`. 🔴
- `##` doc comments on every public class, method, signal and export, written as what it does ("Returns the stroke count for…"). Other comments say why (a constraint, an engine quirk, a GDD decision) in one or two lines; no commented-out code. 🟡

## 4. Scene architecture

- One scene, one concept. If its name needs "and", or it grows past about 15 nodes, look for a part to split out. A split is worth it when the part is reused, can be run on its own, or carries its own logic; a two-node helper used once stays inline. 🟡
- Every scene runs on its own with F6 and sensible defaults: it does not reach outside itself for what it needs. 🟡 A scene that needs something from its parent receives it (see §5) and, as a `@tool` script, reports a missing dependency through `_get_configuration_warnings()`. ⚪
- Composition over inheritance: behaviour comes from small child nodes or child scenes (a surface, a bumper response, a trail). Scene inheritance only when variants share the same node layout and differ in exported values. Script inheritance more than two levels deep: 🔵 asking whether a component would do.
- A child is a child only when it is part of its parent (freeing the parent should free it). Otherwise it is a sibling, kept in place with `top_level`, a plain `Node` in between, or `RemoteTransform3D`. 🟡
- Positioned things are grouped under `Node3D` containers, never a plain `Node` (which breaks the transform chain); a `CollisionShape3D` is a direct child of its body. 🔴
- The root of a level or hole is a composition root: it places scenes and wires their signals, with no gameplay logic of its own. 🟡
- Data that needs no tree, no processing and no signals is a `RefCounted` or a `Resource`, not a `Node`. 🟡
- Autoloads only for systems that manage their own data, are needed by the whole game and stand alone (`Events`, `Settings`, `Save`, `Audio`). No gameplay state in them, and no autoload that reaches into scenes. A new autoload: 🔵 asking why a node, a `static func`, a `static var` or a Resource won't do.
- Folders group a scene with its script, sub-scenes and assets (`ball/ball.tscn`, `ball/ball.gd`); shared assets in `common/`; third-party code in `addons/`. A scene, its root node and its script share one name. Everything is lowercase `snake_case`, because exported builds are case-sensitive. 🟡

## 5. Communication

- **Call down, signal up.** A node calls methods on its own children; it tells its parent and anyone else what happened through signals. Siblings never reach each other directly: a common ancestor wires them. 🔴 for `get_parent()` chains, `../` paths or absolute `/root/...` paths in gameplay code.
- When a child needs something from outside, the parent injects it, in this order of preference: connects to the child's signal; sets a `Callable` on it; assigns a typed reference through an `@export` or a property. 🟡
- Nodes a script owns are reached through typed `@onready` variables (`@onready var _trail: Trail = %Trail`) with unique names or short child paths, never through `get_node()` or `$` inside methods. A node another scene provides is an `@export` typed reference. 🟡 (🔴 inside `_process` or `_physics_process`)
- Signals are connected in `_ready()` (or in the editor when the scene owns both ends), never inside `_process` or repeated callbacks. 🔴
- Events between unrelated systems (gameplay to audio, haptics, camera) go through the `Events` autoload: typed signals, emitted by the system that knows, with a Resource or typed values as payload, never a loose `Dictionary`. A parent talking to its own child through the bus: 🟡 (use a direct call or signal). A handler that re-emits what it handles, or a chain of handlers that call each other: 🔴
- Groups are an informal interface: a group a script relies on is a `StringName` constant, named in its doc comment. 🟡
- No circular dependencies between scenes or scripts (A preloads B, B preloads A; A listens to B, B calls A). 🔴

## 6. Resources and data

- Holes, courses, biomes, tiles and tuning are typed custom Resources (`.tres`) with `class_name`, typed `@export`s grouped with `@export_group` and documented: one script, many data files. No hole or biome data hard-coded in scripts, no one-script-per-hole. 🟡
- Resources hold data and small pure helpers; behaviour that needs the tree lives in nodes. 🟡 One huge configuration Resource is split into focused ones. ⚪
- Loaded Resources are shared by every user of that path: `duplicate()` (or `duplicate(true)` for nested data) before changing one at runtime, or mark it `resource_local_to_scene`. 🔴
- `preload()` into a `const` for what a script always needs; `load()` only for what is chosen at runtime, never per frame. Large runtime loads use `ResourceLoader.load_threaded_request()` before play needs them. An `@export` default is `null` or empty, not a preload the inspector will overwrite. 🟡
- No materials, meshes or shaders built in code; they are resources. One shared material per look, with per-instance values through instance uniforms, not a unique material per instance. 🟡
- Enums for fixed sets compared in code; strings only when they are shown or saved. ⚪
- Save data and settings are versioned from the first version, saved to `user://`, written so a crash mid-write can't corrupt the last good save, and read with defaults for missing fields. 🔴
- **Never load player-shared, downloaded or saved-and-reloaded content as `.tres`, `.tscn` or `.res`**: Godot resources can carry scripts that run on load. That data is plain (JSON or `ConfigFile`), validated field by field with size and count limits. No `str_to_var` or `bytes_to_var` with objects allowed, and no `call()`/`set()` with names from such data unless they are checked against an allowlist. 🔴

## 7. Node lifetime and async

- Nodes are freed with `queue_free()`, never `free()`. 🔴
- After every `await`, the code checks that what it uses is still valid (`is_instance_valid()`) and that the state is still what it expected; work that must happen runs before the `await`. 🔴
- `_ready()` finishes everything other nodes read from this one before its first `await`; otherwise the node exposes an `initialized` signal. 🔴
- An `await` on a signal that may already have fired, or may never fire, has a guard or a timeout. 🔴
- A lambda connected to a signal that captures a node, or doesn't use `self`, is disconnected in `_exit_tree()` or replaced with a bound method. Fire-and-forget connections use `CONNECT_ONE_SHOT`. 🔴
- Tweens are created with `create_tween()` on the node they animate, so they die with it; two tweens never drive the same property at once; a running tween is killed before a new one replaces it. 🟡
- `call_deferred()` only to cross a frame, leave a physics callback or break a call cycle, with a one-line reason. 🟡
- `@tool` scripts guard game work with `Engine.is_editor_hint()` and check `is_inside_tree()` before touching the tree from a setter. 🔴
- Timers for infrequent work, not a counter in `_process`. ⚪

## 8. Frames and physics

- Gameplay and physics in `_physics_process` (fixed tick), visuals in `_process`; everything time-based scales by `delta` and still behaves at 30, 60 and 120 fps and after a 200 ms hitch. 🔴
- The ball is a `RigidBody3D`: move it with impulses, forces or `_integrate_forces()`. Setting its position, transform or velocity from outside while it simulates only for an intentional teleport (the last lie), done through `_integrate_forces()` or with the body frozen. 🔴
- The fast, small ball uses continuous collision detection; its tuning (mass, damping, friction, bounce) lives in a Resource and a `PhysicsMaterial`. 🟡
- Collision shapes are primitives (sphere, box, capsule, convex) on anything that moves; `ConcavePolygonShape3D` (trimesh) only on static geometry. 🔴 on a moving body.
- Collision layers and masks are named in the project settings and as narrow as the interaction needs. 🟡
- Detection uses `Area3D` signals (`body_entered`, `body_exited`) rather than per-frame distance checks or queries. 🟡
- The physics tick stays at the default unless the ticket measured a reason; physics interpolation smooths visuals if the ball looks jittery. 🔵
- Bodies that can rest have `can_sleep` on; nodes with nothing to do stop processing (`set_process(false)`). ⚪
- Behaviour that depends on randomness uses a seeded `RandomNumberGenerator` the code owns. 🟡

## 9. Performance on phones and the web

- Measure before optimising, on a real phone and in the web build, with the profiler and monitors; the PR says what was measured when it claims a speed-up. 🔵 when it doesn't.
- No allocations in `_process`, `_physics_process` or input handlers: no new arrays, dictionaries, strings (including `print` and `%` formatting), `new()` or `instantiate()`. Reuse, cache or pool. 🟡 (🔴 in the ball's roll or the aim drag)
- No node lookups, `get_nodes_in_group()`, or `load()` per frame. 🔴
- Short-lived objects that appear often (stroke marks, particles, trail pieces, sound players) come from a pool. 🟡
- Draw calls stay low (around 500 at most on phones): shared materials, texture atlases, `MultiMeshInstance3D` for repeated props, static meshes merged in the modelling tool. 🟡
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

- All gameplay input goes through the one input layer, which turns touch and mouse into the same gestures; no other script reads raw `InputEventScreenTouch`, `InputEventScreenDrag` or mouse events. 🔴
- Gameplay input is handled in `_unhandled_input()`, so UI can take events first, and marked handled once used. No polling of input in `_process`. 🟡
- Actions and gestures have names (Input Map actions, gesture constants), not hard-coded keys or buttons. 🟡
- A second finger, a finger lifted outside the window, emulated mouse events from touch, and zero-length, very short and very long drags are handled on purpose. 🔴
- Input that arrives in a state that should ignore it (ball rolling, hole transition) is ignored. 🔴
- When gestures can compete (aim, camera, restart swipe), the code makes clear which one wins and when. 🔵
- The app going to the background and back (`NOTIFICATION_APPLICATION_PAUSED`, `NOTIFICATION_APPLICATION_RESUMED`, focus in and out) mid-shot or mid-transition keeps a consistent state; progress is saved on pause. Android's back gesture (`NOTIFICATION_WM_GO_BACK_REQUEST`) does what the GDD says. 🔴
- Layouts are portrait and keep touch targets and anything that matters inside `DisplayServer.get_display_safe_area()`. 🟡
- Haptics (`Input.vibrate_handheld()`) and sound follow the player's settings. 🟡
- Every interaction gives the feedback the GDD describes; one that gives none is a 🔵. A new button or HUD element where a gesture or the world could do the job: 🔵 naming the design pillar it works against.

## 12. Game code patterns

Suggest a pattern only when it removes a real bug risk, duplication or coupling in the change, never for its own sake, and explain it in plain words first. 🟡 [`references/patterns.md`](references/patterns.md) covers each with what it fixes, how it looks in Godot, and when not to use it: state machine (enum, node-based, pushdown, hierarchical), observer and event bus, command, type object and data-driven Resources, component, object pool, strategy, dependency injection and services, sequencer, dirty flag.

Smells to look for first: 🟡
- booleans that can contradict each other (`is_rolling`, `can_hit`, `is_transitioning`): a state machine;
- input code applying forces directly: a command (`Shot`);
- the ball calling audio, camera or UI: signals or the event bus;
- `if OS.has_feature("mobile")` branches in gameplay: a strategy behind the input layer;
- `instantiate()` and `queue_free()` for things that come and go every shot: a pool.

## 13. Assets, secrets and project rules

- Every third-party asset, addon, font or tool output that ships has a row in `CREDITS.md` with a licence that allows commercial use. 🔴
- A new addon, plugin or tool is approved by Alberto in the ticket or PR. 🔴 when it is not.
- No keys, keystores, signing passwords or tokens in the repo, in `export_presets.cfg` or in exported files; CI reads them from secrets. 🔴
- `.godot/` is never committed; `.uid` and `.import` files are. Line endings follow the repo's `.gitattributes` (LF). Large binaries go through Git LFS once it is set up. 🔴
- Release exports exclude debug features and editor-only tools. 🔴
- Commits, branch and PR follow `git-workflow`: Conventional Commits with the issue number when there is one, one topic, and no assistant name, tag, `Co-Authored-By` or "Generated with" line anywhere. 🔴 for attribution, 🟡 otherwise.
- Code that contradicts the GDD: 🔵. The GDD is fixed first, or the code follows it.

## Sources

Written in our own words from: Godot's documentation (GDScript style guide, static typing, warning system, the Best practices section, performance and renderer pages; CC BY 3.0), GDQuest's GDScript guidelines, the gdtoolkit linter rules, and the MIT-licensed Claude skills [GodotPrompter](https://github.com/jame581/GodotPrompter) (code review, scene organization, optimization, testing, GDScript patterns and advanced, event bus, resources, mobile), [jwynia/agent-skills](https://github.com/jwynia/agent-skills) (Godot best practices) and [wshobson/agents](https://github.com/wshobson/agents) (GDScript patterns), plus the review checklist of this repo's first version. Numbers that come from the community skills (draw-call budgets, scene size) are rules of thumb, not engine limits.
