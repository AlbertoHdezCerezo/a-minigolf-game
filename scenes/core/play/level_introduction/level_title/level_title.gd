class_name LevelTitle
extends Control
## The name of a level and, under it, its limits: a dot grows into a line, the name slides up out of
## it, and the limits show under it; then they go back into it, and the line shrinks to a dot. How
## it opens and closes are animations of the scene, and whoever shows it says how far along it is.
## It knows no kind of limit. It is drawn in white, so its ink tints it. RULE-07, PLAT-11.

const _OPEN: StringName = &"open"
const _CLOSE: StringName = &"close"
const _FADE_IN: StringName = &"fade_in"
const _FADE_OUT: StringName = &"fade_out"
const _READOUT: PackedScene = preload(
	"res://scenes/core/play/level_game_hud/limit_readout/limit_readout.tscn"
)

## The widest a name gets: a longer one is written smaller.
@export_range(50.0, 400.0, 1.0, "suffix:px") var widest_name: float = 340.0
## The side of the icon of a limit.
@export_range(4.0, 64.0, 0.5, "suffix:px") var icon_size: float = 19.0

## What it is written in.
var ink: Color:
	set(value):
		ink = value
		modulate = value
## Whether it only fades, in its place.
var is_motion_reduced: bool = false
## How long it takes to open, in seconds.
var open_time: float:
	get:
		return _motion.get_animation(_opening()).length
## How long it takes to close, in seconds.
var close_time: float:
	get:
		return _motion.get_animation(_closing()).length
## Where the middle of its line shows, in the pixels of the viewport.
var line_position: Vector2:
	get:
		return get_global_transform_with_canvas().origin

@onready var _name: Label = %Name
@onready var _name_scale: float = _name.scale.x
@onready var _limits: Control = %Limits
@onready var _motion: AnimationPlayer = %Motion


func _ready() -> void:
	hide()


## Writes [param level_name] and [param constraints], as they stand in [param state].
func write(level_name: String, constraints: Array[GameConstraint], state: LevelGameState) -> void:
	_name.text = level_name
	var width: float = _name.get_minimum_size().x * _name_scale
	_name.scale = Vector2.ONE * _name_scale * minf(1.0, widest_name / maxf(width, 1.0))
	for readout: Node in _limits.get_children():
		_limits.remove_child(readout)
		readout.queue_free()
	for constraint: GameConstraint in constraints:
		var readout: LimitReadout = _READOUT.instantiate()
		readout.icon_size = icon_size
		# It is read, not played: nothing in it warms or pulses.
		readout.is_motion_reduced = true
		_limits.add_child(readout)
		readout.show_limit(constraint, state)
		readout.show_ink(Color.WHITE, Color.WHITE)


## Shows it [param seconds] after it began to open, if it begins to close at [param close_at].
func show_at(seconds: float, close_at: float) -> void:
	visible = seconds > 0.0 and seconds < close_at + close_time
	if not visible:
		return
	var is_closing: bool = seconds >= close_at
	_motion.assigned_animation = _closing() if is_closing else _opening()
	var length: float = _motion.current_animation_length
	_motion.seek(minf(seconds - close_at if is_closing else seconds, length), true)


func _opening() -> StringName:
	return _FADE_IN if is_motion_reduced else _OPEN


func _closing() -> StringName:
	return _FADE_OUT if is_motion_reduced else _CLOSE
