class_name MenuTransition
extends Node
## Takes the level from behind the menu to its place, and back: its picture slides, the fog goes
## to the biome's own, and the HUD comes in. The menu moves by itself meanwhile. Everything goes
## on from where it is, so it can turn round half-way, and nothing in the world moves, so the
## player can already aim. With reduced motion the level is in its place at once.
## FLOW-08, ARC-34.

@export var config: MenuTransitionConfig
## What takes the picture of a biome that gives way to another.
@export var pictures: LevelPictures
## Shows the level as it was, while it fades out over the level as it is.
@export var before: TextureRect

## The level it moves. The Game sets it, once a level is there.
var level_loop: LevelGameLoop

## Whether nothing moves by itself. The device says so until someone else does.
var is_motion_reduced: bool = DeviceMotion.is_reduced()

## How much of the slide, of the way back and of the menu's fog there is, and how much of the HUD
## shows: 0 to 1.
var _slide := PlannedMove.new(1.0)
var _far := PlannedMove.new(1.0)
var _fog := PlannedMove.new(1.0)
var _hud := PlannedMove.new(0.0)
var _moves: Array[PlannedMove] = [_slide, _far, _fog, _hud]
var _sunk: float = 0.0
var _dressing: Tween


func _ready() -> void:
	set_process(false)


func _process(delta: float) -> void:
	var is_moving: bool = false
	for move: PlannedMove in _moves:
		move.step(delta)
		is_moving = is_moving or move.is_moving()
	set_process(is_moving)
	_show()


## Puts the level behind the menu at once.
func hold_menu() -> void:
	_slide.hold(1.0)
	_far.hold(1.0)
	_fog.hold(1.0)
	_hud.hold(0.0)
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
	level_loop.hole.camera_rig.turn_back(not is_motion_reduced)
	_go(_slide, 1.0, config.slide_out)
	_go(_far, 1.0, config.shrink_out)
	_go(_fog, 1.0, config.fog_out)
	_go(_hud, 0.0, config.hud_out)
	_set_off()


## Shows the biome of [param id] around the level: the one before fades out over it.
func change_biome(id: StringName) -> void:
	before.texture = pictures.hold_screen(level_loop.hole)
	level_loop.show_biome(id)
	if _dressing:
		_dressing.kill()
	before.modulate.a = 1.0
	before.visible = true
	_dressing = create_tween()
	_dressing.tween_property(before, ^"modulate:a", 0.0, config.biome_time)
	_dressing.tween_callback(_forget_before)


func _forget_before() -> void:
	before.hide()
	before.texture = null
	pictures.let_go_of_screen()


## Shows the level [param metres] down in the fog: it rises out of it as the game opens.
func sink_level(metres: float) -> void:
	_sunk = metres
	_show()


func _go(move: PlannedMove, to: float, plan: Vector2) -> void:
	move.clear()
	move.send(to, plan.x, plan.y)


func _set_off() -> void:
	if is_motion_reduced:
		_slide.hold(_slide.target)
		_far.hold(_far.target)
		_fog.hold(_fog.target)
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
