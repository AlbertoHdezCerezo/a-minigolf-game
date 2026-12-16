# Scene architecture and communication

The reasoning and examples behind §4 and §5 of the checklist. Based on Godot's Best practices pages (scene organization, scenes versus scripts, autoloads versus regular nodes, avoiding nodes for everything, Godot interfaces, project organization) and the scene-organization and event-bus guidance of the community skills.

## Scenes are self-contained

A scene should work wherever it is instanced. Open it alone with F6: if it errors because a parent, a sibling or an autoload isn't there, it depends on its surroundings. Give it what it needs from outside instead (see "Dependency injection") and, for a `@tool` script, say what's missing in the Scene dock:

```gdscript
func _get_configuration_warnings() -> PackedStringArray:
	if tuning == null:
		return PackedStringArray(["Set a BallTuning resource."])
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

- **Composition** (the default): behaviour comes from child nodes or child scenes you can mix: `SurfaceFriction`, `BonkFeedback`, `StrokeMarker`. A new obstacle is a new combination, not a new subclass.
- **Scene inheritance**: only when the variants have the same node layout and differ in exported values (three bumper sizes).
- **Script inheritance**: shallow. Two levels (a base `Obstacle` and its kinds) is fine; more is a sign a component is missing.

## Parent, child or sibling

A node is a child only when it belongs to its parent: freeing the parent should free it, and it should move with it. Otherwise it's a sibling. To keep a node in a parent without inheriting its transform, set `top_level = true`, put a plain `Node` between them, or let a `RemoteTransform3D` drive it.

Positioned nodes are grouped under `Node3D` containers (`Visuals`, `Colliders`); a plain `Node` in between breaks the transform chain. A `CollisionShape3D` must be the direct child of its body or area.

## The game's tree

```
Main (Node)                  # main.gd: entry point, swaps the current course
├── World (Node3D)
│   └── <current hole scene>  # composition root: places scenes, wires signals
├── Camera (Node3D)
└── Overlay (CanvasLayer)     # what little UI the game has
```

A hole's root places the tee, cup, obstacles and the ball, and connects their signals; it holds no gameplay rules of its own. Changing hole swaps the child of `World`.

## Not everything is a node

Every node costs memory and a place in the tree's processing. For data or logic that needs no tree, no processing and no signals:

| Type | Freed | Use for |
|---|---|---|
| `RefCounted` | automatically, when unreferenced | rule objects, a `Shot`, a stroke counter |
| `Resource` | like `RefCounted`, plus saved to `.tres` and edited in the inspector | hole, course, biome and tuning data |
| `Object` | by hand with `free()` | almost never |

## Autoloads

An autoload is a node added under the root at start; it survives scene changes and is reachable by name everywhere. That global access is why it's easy to misuse: anything can change it, and bugs are hard to trace.

Use one only for a system that manages its own data, that the whole game needs, and that stands alone: `Events` (signals only), `Settings`, `Save`, `Audio`. Gameplay state (the current hole, the stroke count) belongs to the scene that plays it.

Before adding one, check the lighter options:
- shared functions: a `class_name` script with `static func`;
- shared values across instances: `static var`;
- shared data: a Resource the scenes receive;
- something only a subtree needs: a node in that subtree.

## Project layout

Godot uses the file system as is. Group by feature: a scene, its script, its sub-scenes and assets together.

```
ball/          ball.tscn, ball.gd, ball_tuning.gd, ball_default.tres, ball.glb
hole/          hole.tscn, hole.gd, cup/, tee/
course/        course.gd, courses/meadow.tres
input/         gesture_input.gd
common/        shared materials, fonts, sounds
addons/        third-party code only
```

Names are lowercase `snake_case`: Windows and macOS ignore case, but Linux and exported builds don't, so `Ball.tscn` and `ball.tscn` can work in the editor and break on the phone. A scene, its root node and its script share one name. A folder with an empty `.gdignore` file is not imported.

## Communication

### Call down, signal up

- A parent knows its children and calls their methods: `_ball.strike(shot)`.
- A child doesn't know its parent: it announces what happened with a signal (`stopped`), and whoever cares connects.
- Siblings don't know each other: their common parent connects one's signal to the other's method.

Never climb the tree: no `get_parent().get_parent()`, no `$"../../Hole"`, no `get_node("/root/Main/World")`.

### Reaching nodes

From fastest and safest to slowest:
1. A typed `@onready` variable cached once: `@onready var _trail: Trail = %Trail`. Use unique names (`%`) for nodes a script owns, so moving them inside the scene doesn't break the path.
2. A typed `@export` reference set in the inspector, for a node another scene provides; it survives moves.
3. `get_node()` with a path each time: slow, fragile, and never inside `_process` or `_physics_process`.

A delegated reference is checked before use (`assert(target != null)` for a setup mistake, or `push_error` and return).

### Dependency injection

When a child needs something from outside, its parent gives it, in this order of preference:

1. **Connect to the child's signal.** The child says what happened; the parent decides what it means.
2. **Set a `Callable`.** The child calls it without knowing who is behind it: `cup.on_reached = _finish_hole`.
3. **Assign a reference.** A typed `@export` or property the parent sets: `camera.target = ball`.

### Signals

- Declared typed and past tense: `signal dropped_in_cup`, `signal stopped(at: Vector3)`.
- Emitted with `signal.emit(args)`; connected with `signal.connect(callable)` in `_ready()` (or in the editor, when the scene owns both ends).
- Not for starting behaviour: a signal reports, a method call commands.
- `CONNECT_ONE_SHOT` for a connection that should run once; disconnect in `_exit_tree()` when the listener can outlive the connection's reason.

### The event bus

For events that unrelated systems care about (audio, haptics, camera shake, the overlay), an `Events` autoload holds typed signals and nothing else:

```gdscript
extends Node
## Game-wide events. Holds signals only; no state, no logic.

signal ball_hit(power: float)
signal ball_bonked(surface: SurfaceDef, speed: float)
signal hole_finished(result: HoleResult)
```

The system that knows emits (`Events.ball_hit.emit(power)`); listeners connect in `_ready()`. Payloads are typed values or a Resource, never a loose `Dictionary`.

Don't use the bus:
- between a parent and its own child (call or signal directly);
- in tight loops (call directly);
- to chain behaviour: a handler that emits another event which triggers another handler hides the order of things. Put a sequence in one place (a sequencer, see the patterns).

A handler that re-emits what it handles makes a loop.

### Groups

Groups (`add_to_group(&"obstacles")`) are a light way to reach many nodes. They are an interface without a compiler: keep the group name in a `StringName` constant, document which scripts join it and what they must provide, and don't call `get_nodes_in_group()` per frame (it allocates).
