# Scene architecture and communication

The reasoning and examples behind §4 and §5 of the checklist. Based on Godot's Best practices pages (scene organization, scenes versus scripts, autoloads versus regular nodes, avoiding nodes for everything, Godot interfaces, project organization) and the scene-organization and event-bus guidance of the community skills.

## Scenes are self-contained

A scene should work wherever it is instanced. Open it alone with F6: if it errors because a parent, a sibling or an autoload isn't there, it depends on its surroundings. Give it what it needs from outside instead (see "Dependency injection") and, for a `@tool` script, say what's missing in the Scene dock:

```gdscript
func _get_configuration_warnings() -> PackedStringArray:
	if config == null:
		return PackedStringArray(["Set a BallConfig resource."])
	return PackedStringArray()
```

## When to split a scene

Split a part into its own scene when it:
- is used in more than one place;
- can be run and tried on its own;
- carries logic of its own;
- would make the parent too big to read (around 15 nodes is the point to look).

Keep it inline when it's two or three nodes used once, or when splitting would need several signals just to keep the two halves talking.

## Composition and inheritance

- **Composition** (the default): behaviour comes from child nodes or child scenes you can mix: `BallTrail`, `BallFeedback`, `OcclusionCutout`, `Draggable3D`. A new kind of thing is a new combination, not a new subclass.
- **Scene inheritance**: only when the variants have the same node layout and differ in exported values (three bumper sizes).
- **Script inheritance**: shallow. Two levels (a base `Obstacle` and its kinds) is fine; more is a sign a component is missing.

## Parent, child or sibling

A node is a child only when it belongs to its parent: freeing the parent should free it, and it should move with it. Otherwise it's a sibling. To keep a node in a parent without inheriting its transform, set `top_level = true`, put a plain `Node` between them, or let a `RemoteTransform3D` drive it.

Positioned nodes are grouped under `Node3D` containers (`Visuals`, `Colliders`); a plain `Node` in between breaks the transform chain. A `CollisionShape3D` must be the direct child of its body or area.

## The game's tree

Prototype I's tree, from ARC-10, ARC-14, ARC-15 and ARC-17:

```
DebugGame (Node)             # debug builds only: wraps the game and adds the tools
├── ConfigPanel, KeyboardAim, PerformanceOverlay
└── Game (GameLoop)              # main scene of release builds: the loops and their transitions
    └── (LevelGameLoop) (Loop)   # the loop being played: start, reset, end when completed or failed
        ├── LevelGameController  # the loop's input: on only while the loop has the focus
        │   ├── DragInputRouter
        │   └── TapDetector
        └── Hole (Node3D)        # composition root: places its children, wires their signals
            ├── Biome
            ├── (HoleBuild)      # baked from the hole when it is opened
            ├── Ball
            ├── CameraRig
            ├── OutOfBounds      # a sensor below the hole: the ball fell out
            ├── ShotController
            └── ShotHud
```

`Hole` holds no gameplay rules of its own: `LevelGameLoop` tells a `LevelGameState` what the ball, the cup and the hole report, and decides what happens next when the status changes. It gets its tiles as data and its biome as a config, so the same scene plays any hole.

## Not everything is a node

Every node costs memory and a place in the tree's processing. For data or logic that needs no tree, no processing and no signals:

| Type | Freed | Use for |
|---|---|---|
| `RefCounted` | automatically, when unreferenced | rule classes: `ShotMath`, `LevelGameState` |
| `Resource` | like `RefCounted`, plus saved to `.tres` and edited in the inspector | configs, level data and biomes |
| `Object` | by hand with `free()` | almost never |

## Autoloads

An autoload is a node added under the root at start; it survives scene changes and is reachable by name everywhere. That global access is why it's easy to misuse: anything can change it, and bugs are hard to trace.

Prototype I has none (CODE-03, ARC-14): parents wire their children.

From later prototypes on, use one only for a system that manages its own data, that the whole game needs, and that stands alone: `Events` (signals only), `Save`, `Audio`. Gameplay state (the current hole, the stroke count) belongs to the scene that plays it.

Before adding one, check the lighter options:
- shared functions: a `class_name` script with `static func`;
- shared values across instances: `static var`;
- shared data: a Resource the scenes receive;
- something only a subtree needs: a node in that subtree.

## Project layout

Godot uses the file system as is. The layout is ARC-02's:

```
scenes/
  core/        the game, one folder per scene with its scripts, shaders and materials:
               ball/ (ball.tscn, ball.gd, ball_config.gd), level/, cup/, …
    game/      starts everything, and joins the menu and play: its files, with no folder per scene
    menu/      everything in front of the level
    play/      playing courses and levels
    world/     what a hole is made of
    data/      what was played and how the player wants things, as plain classes
    editor/    the level editor
  debug/       development tools, left out of release builds
utils/         building blocks that know nothing about minigolf
  nodes/  resources/  shaders/  scripts/
lib/           the patterns the game is built on, one folder each: loop/, drag_input/, parameter_animation/
resources/core/  the .tres files: biomes/, levels/ and the configs in play
assets/        sounds, fonts and other files made outside Godot
addons/        third-party code only
tests/         mirrors scenes/, utils/ and lib/
```

- Every script of the game lives in the folder of the scene that owns it; a feature without nodes of its own becomes a small scene. A config's script goes with the scene it configures (`BallConfig` in `ball/`); generic configs go in `utils/resources/`.
- In `utils/`, files are sorted by what they extend, and a shared prefix keeps a feature together (`rolling_text*`).
- Dependencies go one way: core uses utils and lib; utils and lib never use core or `scenes/`; core never refers to `scenes/debug/`, because the debug tools wrap the game. Inside core, a group uses only the ones after it: game, menu, play, world, data; the editor uses only the world and the data, and no other group uses the editor, because the game and the level editor are exported as two apps. Tests check all of it.

Names are lowercase `snake_case`: Windows and macOS ignore case, but Linux and exported builds don't, so `Ball.tscn` and `ball.tscn` can work in the editor and break on the phone. A scene, its root node and its script share one name. A folder with an empty `.gdignore` file is not imported.

## Communication

### Call down, signal up

- A parent knows its children and calls their methods: `ball.place_at(tee_position)`.
- A child doesn't know its parent: it announces what happened with a signal (`came_to_rest`), and whoever cares connects.
- Siblings don't know each other: their common parent connects one's signal to the other's method.

Never climb the tree: no `get_parent().get_parent()`, no `$"../../Hole"`, no `get_node("/root/LevelGameLoop/Hole")`.

### Reaching nodes

From fastest and safest to slowest:
1. A typed `@onready` variable cached once: `@onready var _trail: BallTrail = %Trail`. Use unique names (`%`) for nodes a script owns, so moving them inside the scene doesn't break the path.
2. A typed `@export` reference set in the inspector, for a node another scene provides; it survives moves.
3. `get_node()` with a path each time: slow, fragile, and never inside `_process` or `_physics_process`.

A delegated reference is checked before use (`assert(target != null)` for a setup mistake, or `push_error` and return).

### Dependency injection

When a child needs something from outside, its parent gives it. CODE-03 names the first and the third way: a signal when the child only reports, a reference when it must read or call the other node.

1. **Connect to the child's signal.** The child says what happened; the parent decides what it means.
2. **Set a `Callable`.** The child calls it without knowing who is behind it: `panel.on_closed = _resume`.
3. **Assign a reference.** A typed `@export` or property the parent sets: `referee.ball = ball`.

### Signals

- Declared typed and past tense: `signal came_to_rest`, `signal wall_hit(impact: BallImpactData)`.
- Emitted with `signal.emit(args)`; connected with `signal.connect(callable)` in `_ready()` (or in the editor, when the scene owns both ends).
- Not for starting behaviour: a signal reports, a method call commands.
- `CONNECT_ONE_SHOT` for a connection that should run once; disconnect in `_exit_tree()` when the listener can outlive the connection's reason.

### The event bus

Not in Prototype I, which has no autoloads (CODE-03): there, a parent connects its children's signals. From later prototypes on, for events that unrelated systems care about (audio, haptics, camera shake, the overlay), an `Events` autoload holds typed signals and nothing else:

```gdscript
extends Node
## Game-wide events. Holds signals only; no state, no logic.

signal ball_hit(power: float)
signal ball_bounced(impact: BallImpactData)
signal hole_finished(result: HoleResultData)
```

The system that knows emits (`Events.ball_hit.emit(power)`); listeners connect in `_ready()`. Payloads are typed values or a Resource, never a loose `Dictionary`.

Don't use the bus:
- between a parent and its own child (call or signal directly);
- in tight loops (call directly);
- to chain behaviour: a handler that emits another event which triggers another handler hides the order of things. Put a sequence in one place (a sequencer, see the patterns).

A handler that re-emits what it handles makes a loop.

### Groups

Groups (`add_to_group(GROUP)`) are a light way to reach many nodes. They are an interface without a compiler: keep the group name in a `StringName` constant, document which scripts join it and what they must provide, and don't call `get_nodes_in_group()` per frame (it allocates).
