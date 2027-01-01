# Node lifetime and async

The reasoning and examples behind §7 of the checklist. Based on Godot's notifications page and the async guidance of the community skills.

## When things run

1. `_init()` when the object is created (a script with `.new()` runs only this until it's added to the tree).
2. Exported values are set (their setters run again, after `_init`).
3. `_enter_tree()` when added to the tree.
4. Children's `_ready()`, then the parent's `_ready()`: a parent can rely on its children being ready, not the other way round.
5. `_process(delta)` every frame; `_physics_process(delta)` every physics tick.
6. `_exit_tree()` when removed; `NOTIFICATION_PREDELETE` just before it's freed.

`@onready` variables are set just before `_ready()`; using one earlier (in `_init` or a setter called by the inspector) gives `null`.

## Freeing

- `queue_free()` frees at the end of the frame, after signals and callbacks finish. `free()` frees now and errors if the node is busy (inside a signal); don't use it on nodes.
- `remove_child()` takes a node out without freeing it (it can be re-added later, which can be cheaper than hiding it).
- `RefCounted` and `Resource` free themselves when nothing references them.

## Await

`await` pauses a function until a signal fires and returns control to the caller at once. Three traps:

1. **Everything can change while you wait.** The node or its targets may be freed, the state may have moved on. Check after every `await`:
   ```gdscript
   await get_tree().create_timer(0.4).timeout
   if not is_instance_valid(_level) or not _is_holed:
       return
   ```
   A freed node's own coroutines never resume, so work that must happen (saving the result) runs before the `await`.
2. **`await` in `_ready()` returns early.** The node looks ready to others before its setup finishes. Do everything others read first; if setup truly must wait, expose an `initialized` signal.
3. **A signal that never fires hangs forever.** Check the condition first (`if _is_settled: return`), or race the signal against a timer. One wait at a time per node.

`is_instance_valid()` is a lookup; don't call it per frame over many targets.

## Signals and lambdas

- Connections made in code to a method of a freed node disconnect themselves. A lambda doesn't belong to the node if it doesn't use `self`, so it outlives it: disconnect it in `_exit_tree()` or use a bound method (`_on_hit.bind(hole)`).
- A lambda captures local variables by value at creation; reassigning the local later doesn't reach the lambda. Keep shared state in a member.
- `CONNECT_ONE_SHOT` for a connection that runs once.

## Tweens

A number that can be sent elsewhere halfway is not a tween of your own but a `ParameterAnimation` ([animation.md](animation.md)). For the rest:

- `create_tween()` on the node being animated binds the tween to it: freeing the node kills the tween. `get_tree().create_tween()` outlives scenes; avoid it for scene effects.
- Keep the running tween in a variable and `kill()` it before starting another on the same property; two tweens on one property fight.
- Chain steps in one tween (`tween_property().set_trans()`, `tween_interval()`, `tween_callback()`) rather than several awaits.

## Deferred calls

`call_deferred()` and `set_deferred()` run at the end of the frame. Use them to change physics state from a physics callback (`set_deferred("monitoring", false)` in `body_entered`), to cross into the next frame, or to break a call cycle, with a one-line reason. Deferring everything hides ordering bugs.

## Tool scripts

`@tool` scripts run in the editor. Guard game behaviour with `if Engine.is_editor_hint(): return`, and check `is_inside_tree()` before touching the tree from a setter: exported values are set before the node enters the tree.
