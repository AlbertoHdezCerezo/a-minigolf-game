# Animated numbers

`lib/parameter_animation/` animates one number: how open a window is, how far a sheet leans. Every kind is a `ParameterAnimation`, which can be sent elsewhere halfway and goes on from where it is.

## Which one

| You need | Use |
|---|---|
| To get there in a set time: a fade, a press, a slide | `Glide` |
| To follow something that moves, or to swing: a lean, a peel | `Spring` |
| To wait first, to make several moves in a row, or to take over the speed it has when it is sent elsewhere | `ParameterSequence` |
| Something that always plays the same way, or several properties together | `AnimationPlayer`, or a plain `Tween` ([lifetime.md](lifetime.md) §Tweens) |
| To move the ball | none of them: physics moves it |

A new call replaces the move of a `Glide`. In a `ParameterSequence` the moves already planned stay, and each takes over when its wait, counted from the call, is over. `cancel_waiting()` forgets them:

```gdscript
_slide.cancel_waiting()
_slide.animate_value(0.0, 0.6, 0.2)  # to, duration, wait
```

The wait comes last, while the `Vector2`s of the configs hold the wait and then the time: `animate_value(to, plan.y, plan.x)`.

## How to use them

```gdscript
var _grip := Glide.new(self, _show_grip, Tween.TRANS_SINE, Tween.EASE_OUT)


func _on_held(is_held: bool) -> void:
	_grip.animate_value(
		1.0 if is_held else 0.0, UiThemeConfig.duration_in(self, UiThemeConfig.MOTION_FAST)
	)


func _show_grip(_value: float) -> void:
	queue_redraw()
```

- **One per number,** made where the variable is declared and named after what it animates. What shows a `Glide` has the same name: `_grip` and `_show_grip`.
- **Read `value`, never write it,** and keep no copy of it. `animate_value()` changes it: over a duration, or at once without one.
- **What shows it only shows it.** It starts no other animation and decides nothing, as it runs on every frame. The one thing it may do is tidy up as the number arrives (`value == target`), as `UiIconButton` does.
- **Times come from the theme or a config,** never from the script. The curve is given where the glide is made, or comes from a config when it is tuned, as the cutout's does. With less motion a time is 0, and the number is there at once: that needs no branch.
- **A `Glide` moves by itself. A `Spring` and a `ParameterSequence` are moved by their owner,** which calls `step(delta)` in its own order, draws once, and stops processing when `is_moving()` is false.

## How to add to it

1. **Check that you need to.** Another curve, time or start is an argument, not a new kind.
2. **Add a kind only for a new way of moving,** and only when something in the game uses it.
3. It extends `ParameterAnimation`, in a file and with a spec of its own, and knows nothing about the game or the UI.
4. It uses the words there are: `value`, `target`, `animate_value()`, `is_moving()`, and `step()` if its owner moves it.
5. What only one kind needs stays in that kind, out of the base.
6. Its class comment says what it does, with a short example, and it gets a row in the table above in the same PR.
