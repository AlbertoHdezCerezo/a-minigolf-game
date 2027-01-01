class_name MenuTransition
extends Node
## Takes the level from behind the menu to its place, and back: its picture slides, the fog goes
## to the biome's own, and the HUD comes in. The menu moves by itself meanwhile. Everything goes
## on from where it is, so it can turn round half-way, and nothing in the world moves, so the
## player can already aim. With reduced motion the level is in its place at once.
## FLOW-08, ARC-34.

@export var config: MenuTransitionConfig

## The level it moves. The Game sets it, once a level is there.
var level_loop: LevelGameLoop

## How much of the slide, of the way back and of the menu's fog there is, and how much of the HUD
## shows: 0 to 1.
var _slide := ParameterSequence.new(1.0)
var _far := ParameterSequence.new(1.0)
var _fog := ParameterSequence.new(1.0)
var _hud := ParameterSequence.new(0.0)
## How far up the level still is from its pause or its result, in design pixels. It goes along with
## the slide, so the level moves one way only.
var _lift := ParameterSequence.new(0.0)
var _sequences: Array[ParameterSequence] = [_slide, _far, _fog, _hud]
var _sunk: float = 0.0


func _ready() -> void:
	set_process(false)


func _process(delta: float) -> void:
	var is_moving: bool = false
	for sequence: ParameterSequence in _sequences:
		sequence.step(delta)
		is_moving = is_moving or sequence.is_moving()
	if _lift.is_moving():
		_lift.step(delta)
		level_loop.hole.lift_picture(_lift.value)
		is_moving = true
	set_process(is_moving)
	_show()


## Puts the level behind the menu at once.
func hold_menu() -> void:
	_slide.animate_value(1.0)
	_far.animate_value(1.0)
	_fog.animate_value(1.0)
	_hud.animate_value(0.0)
	_show()


## Brings the level to its place.
func go_to_level() -> void:
	_go(_slide, 0.0, config.slide_in)
	_go(_far, 0.0, config.grow_in)
	_go(_fog, 0.0, config.fog_in)
	_go(_hud, 1.0, config.hud_in)
	_set_off()


## Takes the level back behind the menu, turned as it is first seen.
func go_to_menu() -> void:
	level_loop.hole.camera_rig.turn_back(not Settings.reduces_motion())
	_go(_slide, 1.0, config.slide_out)
	_lift.animate_value(level_loop.hole.picture_lift)
	_go(_lift, 0.0, config.slide_out)
	_go(_far, 1.0, config.shrink_out)
	_go(_fog, 1.0, config.fog_out)
	_hud.animate_value(level_loop.hud_presence)
	_go(_hud, 0.0, config.hud_out)
	_set_off()


## Shows the level [param metres] down in the fog: it rises out of it as the game opens.
func sink_level(metres: float) -> void:
	_sunk = metres
	_show()


func _go(sequence: ParameterSequence, to: float, plan: Vector2) -> void:
	sequence.cancel_waiting()
	sequence.animate_value(to, plan.y, plan.x)


func _set_off() -> void:
	if Settings.reduces_motion():
		_slide.animate_value(_slide.target)
		_far.animate_value(_far.target)
		_fog.animate_value(_fog.target)
		_go(_hud, _hud.target, Vector2(0.0, config.fade_time))
	set_process(true)


func _show() -> void:
	level_loop.hole.show_behind_menu(
		-_slide.value * config.raised,
		config.fog_heights,
		_fog.value,
		_sunk,
		lerpf(1.0, config.size, _far.value)
	)
	level_loop.show_hud(clampf(_hud.value, 0.0, 1.0))
