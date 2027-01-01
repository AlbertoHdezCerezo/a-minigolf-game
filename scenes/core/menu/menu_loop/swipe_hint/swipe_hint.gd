class_name SwipeHint
extends Control
## The hint of the landing page: a hand that shows how to swipe, a line that says so, and under it
## that a game mode can be picked instead. It is drawn in white, so whoever shows it tints it.
## How it opens and how the hand moves are animations of the scene. FRONT-01, PLAT-11.

const _OPEN: StringName = &"open"
const _SWIPE: StringName = &"swipe"
const _STILL: StringName = &"still"

## How much of its opening has gone by: 0 nothing shows, 1 all of it.
@export_range(0.0, 1.0, 0.01) var opening: float = 1.0:
	set(value):
		if value == opening:
			return
		opening = value
		if is_node_ready():
			_show_opening()

@onready var _opening: AnimationPlayer = %Opening
@onready var _hand_motion: AnimationPlayer = %HandMotion


func _ready() -> void:
	_opening.assigned_animation = _OPEN
	# Once over, it asks again whether to move.
	_hand_motion.animation_finished.connect(swipe.unbind(1))
	_show_opening()


## Makes the hand swipe, over and over, from the start. With reduced motion it only shows it
## half-way.
func swipe() -> void:
	_hand_motion.stop()
	_hand_motion.play(_STILL if Settings.reduces_motion() else _SWIPE)


func _show_opening() -> void:
	_opening.seek(opening * _opening.current_animation_length, true)
