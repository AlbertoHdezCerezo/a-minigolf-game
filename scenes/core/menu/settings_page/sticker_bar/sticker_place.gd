class_name StickerPlace
extends Node3D
## One place for a sticker on the page of the settings: a picture printed on the paper, and the
## sticker that is stuck on it or not. The sticker comes down on its place, and peels off the same
## way back. Who holds it moves it. FRONT-06, FRONT-09.

## How its sticker moves.
@export var config: StickerBarConfig
## What is printed on the paper, and on the sticker. The places of a bar share them.
@export var place_print: PaperPrint
@export var sticker_print: PaperPrint
## How its sticker lies, in degrees: none is stuck quite straight.
@export_range(-20.0, 20.0, 0.5) var turn: float = 0.0

## How much the sticker is on its place: 0 is off it and out of sight, 1 stuck.
var _stuck := ParameterSequence.new(0.0)
var _height: float = 0.0

@onready var _sticker: PaperSticker = %Sticker


## They take their prints before they enter, as they are made from them there.
func _enter_tree() -> void:
	if is_node_ready():
		return
	var place: PaperSheet = %Place
	place.printed = place_print
	place.size = Vector2(place_print.design_size)
	var sticker: PaperSticker = %Sticker
	sticker.printed = sticker_print
	_look().shape(sticker)
	# Who holds the places takes the finger for all of them.
	sticker.is_enabled = false


func _ready() -> void:
	_height = _sticker.position.z
	_show()


## Sticks its sticker, or peels it when [param is_to_stick] is false, [param wait] seconds from now.
func move(is_to_stick: bool, wait: float) -> void:
	if is_to_stick == _is_stuck():
		return
	_stuck.cancel_waiting()
	_stuck.animate_value(
		1.0 if is_to_stick else 0.0, config.stick_time if is_to_stick else config.peel_time, wait
	)


## Has its sticker stuck or not at once.
func put(is_to_be_stuck: bool) -> void:
	_stuck.animate_value(1.0 if is_to_be_stuck else 0.0)
	_show()


## Moves it by [param delta] seconds.
func step(delta: float) -> void:
	if _stuck.is_moving():
		_stuck.step(delta)
		_show()


func is_moving() -> bool:
	return _stuck.is_moving()


## Whether [param at] on the screen is on it.
func has_point(at: Vector2) -> bool:
	var size: Vector2 = (%Place as PaperSheet).size
	return Rect2(-size / 2.0, size).has_point(PaperStage.point_on(self, at))


## Returns the look of its sticker.
func _look() -> StickerLookConfig:
	return IconSticker.CONFIG.stuck_icon


func _show() -> void:
	var off: float = 1.0 - _stuck.value
	_sticker.visible = _stuck.value > 0.0
	_sticker.shown = clampf(_stuck.value, 0.0, 1.0)
	_sticker.position = Vector3(config.held_off.x * off, config.held_off.y * off, _height)
	_sticker.rotation.z = deg_to_rad(turn + config.held_turn * off)
	_sticker.scale = Vector3.ONE * lerpf(1.0, config.held_scale, off)


## Whether its sticker is stuck, or on its way there.
func _is_stuck() -> bool:
	return _stuck.target > 0.5
