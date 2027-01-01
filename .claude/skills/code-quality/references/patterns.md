# Game code patterns

The patterns behind §12 of the checklist. Suggest one only when it removes a real bug risk, duplication or coupling in the change, and explain it in plain words first: the problem, then how it looks here. Each entry says when not to use it.

Further reading: Robert Nystrom, *Game Programming Patterns* (free at gameprogrammingpatterns.com); Henrique Campos, *Game Development Patterns with Godot 4*; Godot's Best practices pages.

## State machine

**Idea:** an object is in exactly one state at a time; each state decides what input it accepts, what it does each tick, and which states it can move to.

**Here:** the aim gesture (idle, dragging, armed, cancelled) and the camera rig (resting, dragged, settling). The ball needs none: it is at rest or not (`Ball.is_at_rest`), and holed and lost are statuses of `LevelGameState` (ARC-14). Later prototypes add the game flow (course select, playing, between holes).

**Smell it fixes:** booleans that can contradict each other (`is_rolling`, `can_hit`, `is_transitioning`); input handled at the wrong moment; `if` ladders in `_physics_process`.

**Godot shapes**, smallest first:

1. **Enum and `match`**, for a few states with little logic each. A setter runs the exit and enter steps, so a state can't change without them:
   ```gdscript
   enum State { RESTING, DRAGGED, SETTLING }

   signal state_changed(from: State, to: State)

   var state: State = State.RESTING:
   	set(value):
   		if value == state:
   			return
   		var previous := state
   		_exit(previous)
   		state = value
   		_enter(value)
   		state_changed.emit(previous, value)
   ```
2. **A node per state**, when states carry their own logic. A `StateMachine` node forwards `_physics_process` and `_unhandled_input` to the current `State` child, which has `enter()`, `exit()`, `physics_update(delta)` and `handle_input(event)`, and asks the machine to `transition_to(&"Rolling")`. Inactive states have `process_mode = PROCESS_MODE_DISABLED`.
3. **Pushdown automaton** (a stack of states), when you must return to where you were: a pause overlay pushed over play, popped to resume.
4. **Hierarchical**, when several states share behaviour: "on the course" with "aiming" and "rolling" inside it.

**Rules:** transitions are checked (a small table of allowed moves, or a guard that rejects unknown names with `push_error`); a transition to the current state does nothing; states talk to the outside with signals; transitions get unit tests.

**Don't use** for two states that a single boolean describes without contradiction.

## Loops

**Idea:** the game is made of parts with a start and an end. Each part is a loop that knows how it starts and how it ends, and one main loop decides which loop follows which.

**Here:** `lib/loop/` (ARC-17). `LevelGameLoop` is a `Loop`: it starts with the ball on the tee and ends with `COMPLETED` or `FAILED`. `Game`, the main scene, is the `GameLoop`: it declares the loops and their transitions, and listens to the loop being played. Later: the level selection and the options menu.

**Smell it fixes:** a part of the game that loads the next scene itself, quits the game, or reaches into another part to start it.

**Godot shape:**

```gdscript
class_name LevelSelectionLoop
extends Loop

const PICKED: StringName = &"picked"


func _start(_data: Dictionary) -> void:
	_show_holes()


func _on_hole_pressed(hole: HoleData) -> void:
	end(PICKED, {"hole": hole})
```

```gdscript
# game.gd
add_loop(LEVEL_SELECTION, LEVEL_SELECTION_LOOP)
add_transition(LEVEL_SELECTION, LevelSelectionLoop.PICKED, LEVEL)
```

- Outcomes are `StringName` constants on the loop that ends with them.
- What happens while a loop runs stays inside it: a reset is not an end.
- An outcome without a transition finishes the game.
- A loop that takes input has a `LoopController` under it, named in `Loop.controller`. The controller turns keys and touches into requests (signals such as `reset_requested`); the loop connects to them and decides. The loop turns its controller on while it has the focus, which the main loop gives it, and off otherwise, so a loop never checks whether it has the focus.

```gdscript
class_name LevelSelectionController
extends LoopController

signal back_requested


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(BACK_ACTION):
		back_requested.emit()
		get_viewport().set_input_as_handled()
```

**Don't use** for a step inside a part of the game (the shot, the camera settling): that is a state machine. Nest loops (`Loop.nested_loop`, ARC-25) only when a part of the game plays other parts one after another, as a course plays levels.

## Feedback

**Idea:** what a thing shows or sounds in answer to what happens to it is built one way: the thing says what happened, and a tree of events and channels answers.

**Here:** `lib/feedback/` (ARC-18). `BallFeedback` is the ball's: `Roll`, `WallHit`, `Landing`, `Shot` and `Ready` are its events, and their children the channels (a sound, the sparks, the ready pulse). The ball holds no effect nodes.

**Smell it fixes:** a thing that owns a sound player, a particle node or a pulse and plays it itself; each effect working out by itself whether a hit was hard enough; a new effect that needs a change in the thing's script.

**Godot shape:**

```gdscript
class_name CupFeedback
extends Feedback


func swallow(collision: Collision3D) -> void:
	_swallowing.play(FeedbackCue.from_collision(subject, collision))
```

```
Feedback (CupFeedback)
└── Swallowing (FeedbackEvent)
    ├── Sound      BurstSoundFeedbackChannel     sound = THUD
    └── Ripple     CupRippleFeedbackChannel      speeds, config
```

- If it answers something that happened and changes nothing in the game, it is feedback: build it as a channel, whether it is a sound, particles, a pulse, a flash, a rumble or a shake.
- One event per thing that happens, named in the game's words; one channel per answer, set up by its parameters in the scene.
- A channel is played; `stop` ends an answer still playing, in the channel's own way (a sound dies away, a pulse is cut at once). It knows how to play, not when: which cues it answers and how strong come from its `speeds`.
- Use the library's generic channels where one fits (`BurstSoundFeedbackChannel`, `ContinuousSoundFeedbackChannel`); write a channel of the game's own only for a look of its own.
- Channel classes end in `FeedbackChannel`; code says `feedback_cue`, `feedback_channel` and `feedback_event` in full.
- What a channel needs of its thing beyond the cue, its feedback hands it; the thing's script never reaches a channel.

**Don't use** for what shows a state while it holds and takes part in play (the shot HUD while aiming, a score), or for anything that changes the game.

## Observer: signals and the event bus

**Idea:** something announces "this happened"; whoever cares listens. The announcer doesn't know who listens.

**Here:** the ball's `shot_taken`, `came_to_rest`, `wall_hit`, `landed`, `left_ground` (ARC-09). Audio, particles and the trail react without the physics knowing about them.

**Smell it fixes:** the ball script calling the audio player, the camera and the overlay; a change in one system breaking another.

**Godot shape:** a typed `signal` on the emitter for wiring inside a scene; from later prototypes on, the `Events` autoload (signals only) for events that cross scenes; Prototype I has no autoloads (CODE-03). See the scenes reference for when not to use the bus.

**Don't use** to command: "do this" is a method call down the tree, not a signal.

## Command

**Idea:** turn an action into a small object instead of a direct call.

**Here:** not needed in Prototype I: `ShotController` turns the drag into an `AimData` and calls `Ball.shoot(velocity)` (ARC-12). A `Shot` object earns its place once shots are stored or fed to a hole again:

```gdscript
class_name Shot
extends RefCounted
## One stroke: where it was aimed and how hard.

var direction: Vector3
var power: float


func velocity(config: ShotConfig) -> Vector3:
	return direction * power * config.max_speed
```

**What it gives:** automated playtests (feed recorded shots to a hole), a trajectory preview from the same numbers, tests without touch input. It does not give replays: the same shot does not always end in the same place, so a replay moves the ball along the places it was in (`LevelReplay`, GDD 3 RULE-09, ARC-41) and never simulates it again.

**Smell it fixes:** input code moving the ball directly, impossible to test.

**Don't use** for actions that are never stored, fed back or previewed.

## Type object (data-driven design with Resources)

**Idea:** describe kinds of things in data, not code: one script, many data files.

**Here:** `BallConfig`, `ShotConfig`, `BiomeConfig` (ARC-03) and the tiles of the `CourseTileLibrary` as Resources; a hole is a JSON file in `resources/core/holes/`. A new biome is a new `.tres`, not a new script.

**Smell it fixes:** one script per hole or biome; tuning numbers scattered through scripts; a designer change needing a code change.

**Watch:** shared Resources are shared (duplicate before changing, except configs, which are edited live on purpose: ARC-03); player-shared content is never loaded as a Resource (resources reference).

## Component (composition)

**Idea:** build behaviour by attaching small, focused parts instead of deep inheritance.

**Here:** the ball's parts (`BallTrail`, `BallFeedback`) and the shared `OcclusionCutout` and `Draggable` are child nodes, most with a config of their own (ARC-07, ARC-09, ARC-11). Later, obstacles get components instead of a class tree of obstacle types.

**Smell it fixes:** `class SandRampBumper extends RampBumper extends Bumper`; copy-pasted behaviour between obstacles.

**Don't use** for a part that only ever exists in one place and has no logic of its own.

## Object pool

**Idea:** create a fixed set of objects once and reuse them, instead of creating and freeing them during play.

**Here:** the bounce particles (a pool of three) and the one impact record `Ball` reuses for every impact (ARC-08, ARC-09).

**Godot shape:** a pool node with the scene to pool and an initial size; `acquire()` re-enables and shows an instance, `release()` hides it, stops its processing and parks it. Released objects reset their state.

**Smell it fixes:** stutter on phones from `instantiate()` and `queue_free()` every shot.

**Don't use** for things created once per hole; measure before pooling.

## Strategy

**Idea:** swap one piece of behaviour behind a common interface.

**Here:** nothing yet: the mouse arrives as touch, so there is one input path (ARC-11). Later, camera framing rules per hole.

**Godot shape:** a small base class or a `Callable` the owner is given.

**Smell it fixes:** `if OS.has_feature("mobile")` branches spread through input and gameplay code. One branch in one place, as `Game` closing on desktop and starting the hole again elsewhere (FLOW-02), needs no strategy.

**Don't use** for a single implementation "in case".

## Dependency injection and services

**Idea:** a part receives what it needs instead of finding it.

**Here:** `Hole` gives the referee its ball and cup, and each part its config. Prototype I has no autoloads (CODE-03); from later prototypes on, game-wide services (`Save`, `Audio`, `Events`) are the only ones, and what the player wants is asked of `Settings`, which is static and no autoload.

**Godot shape:** the parent connects to the child's signal, or assigns a typed `@export` reference when the child must read or call the other node (CODE-03); a `Callable` when neither fits. Services stay few, own their data, and hold no gameplay state.

**Smell it fixes:** nodes reaching up the tree or into autoloads for what they need; scenes that can't run alone.

## Sequencer

**Idea:** a timed sequence of steps (camera move, sound, fade, next hole) written in one place and cancellable as a unit.

**Here:** dropping in the cup, moving between holes, the course start.

**Godot shape:** one tween with chained steps (`tween_property`, `tween_interval`, `tween_callback`), or one function with checked `await`s, owned by the node that runs the sequence. Killing the tween cancels it.

**Smell it fixes:** a sequence spread across signal handlers in several scripts, impossible to follow or interrupt.

## Dirty flag

**Idea:** recompute something expensive only when its inputs change.

**Here:** the aim preview, a course preview, anything derived from the drag that doesn't need recomputing every frame.

**Godot shape:** a setter marks the value dirty; the next `_process` recomputes once and clears the flag.

## Game loop details

- **Fixed timestep:** gameplay in `_physics_process` for stable, repeatable results; physics interpolation (or interpolating in `_process`) smooths what you see.
- **Update order:** don't rely on the order nodes process in; if one result feeds another in the same tick, make the call explicit, or use `process_priority`.
