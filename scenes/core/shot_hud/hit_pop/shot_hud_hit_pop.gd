class_name ShotHudHitPop
extends MeshInstance3D
## The pop on the ball when the drag dot hits it: sharp particles all round the ball, thin
## towards it and wide outside, long and short ones in turn. They pop up, fly out fast, slow
## to a drift, shorten and fade. One quad, flat to the screen and over everything, whose
## shader draws them all; this node counts the pop's age and says how big and how far they
## are at that moment. What is tuned is in ShotHudConfig; the constants here are the shape of
## the move, fixed on purpose. SHOT-08, ART-04, ARC-13.

## The pop played to its end.
signal finished

## Time a particle takes to grow to its length.
const POP_IN_TIME: float = 0.05
## Length, width and flight of the long and the short particles, as shares of the set ones.
const LONG_SHARE: float = 1.15
const SHORT_SHARE: float = 0.8
## How much thinner a particle is while it flies fastest.
const THINNING: float = 0.35
## What is left of a particle's length and width when it has faded away.
const LENGTH_AT_END: float = 0.45
const WIDTH_AT_END: float = 0.6
## Speed the particles keep once their flight is over.
const DRIFT_SPEED: float = 0.019

## The look and timing of the pop, read as it plays (DBG-01). Set by the ShotHud.
var config: ShotHudConfig

## Seconds since the pop started; below zero while none plays.
var _age: float = -1.0
## 0 for the softest shot, 1 for a full-power one.
var _power: float = 1.0

@onready var _material: ShaderMaterial = material_override


func _ready() -> void:
	if config == null:
		config = ShotHudConfig.new()
	_material.set_shader_parameter(&"long_share", LONG_SHARE)
	_material.set_shader_parameter(&"short_share", SHORT_SHARE)
	stop()


func _process(delta: float) -> void:
	_age += delta
	if _age >= config.get_pop_lifetime():
		stop()
		finished.emit()
		return
	_show_at(_age)


## Plays the pop once, for a shot along [param direction] at [param power], 0 to 1.
func play(direction: Vector3, power: float) -> void:
	_age = 0.0
	_power = clampf(power, 0.0, 1.0)
	_material.set_shader_parameter(&"shot_direction", direction)
	show()
	set_process(true)
	_show_at(0.0)


## Ends the pop at once.
func stop() -> void:
	_age = -1.0
	hide()
	set_process(false)


## Whether the pop is playing.
func is_playing() -> bool:
	return _age >= 0.0


func _show_at(age: float) -> void:
	var strength: float = lerpf(config.pop_soft_share, 1.0, _power)
	var flight: float = clampf(age / config.pop_flight_time, 0.0, 1.0)
	var faded: float = clampf(
		(age - config.pop_flight_time - config.pop_hold_time) / config.pop_fade_time, 0.0, 1.0
	)
	var speed_left: float = (1.0 - flight) * (1.0 - flight) * strength
	var length_at_rest: float = config.pop_length * strength
	var length_now: float = (
		length_at_rest
		* clampf(age / POP_IN_TIME, 0.0, 1.0)
		* (1.0 + config.pop_stretch * speed_left)
		* lerpf(1.0, LENGTH_AT_END, faded)
	)
	var width_now: float = (
		config.pop_width
		* strength
		* (1.0 - THINNING * speed_left)
		* lerpf(1.0, WIDTH_AT_END, faded)
	)
	var flown: float = config.pop_travel * strength * (1.0 - pow(1.0 - flight, 4.0))
	_material.set_shader_parameter(&"color", config.color)
	_material.set_shader_parameter(&"opacity", 1.0 - faded * faded)
	_material.set_shader_parameter(&"count", config.pop_count)
	_material.set_shader_parameter(&"inner_share", config.pop_inner_share)
	_material.set_shader_parameter(&"start_distance", config.pop_start_distance)
	_material.set_shader_parameter(&"length_at_rest", length_at_rest)
	_material.set_shader_parameter(&"length_now", length_now)
	_material.set_shader_parameter(&"width_now", width_now)
	_material.set_shader_parameter(&"flown", flown + DRIFT_SPEED * age)
	_fit_quad_to(_get_reach())


## How far from the ball's centre the pop gets, at most.
func _get_reach() -> float:
	var furthest: float = config.pop_length + config.pop_travel
	furthest += DRIFT_SPEED * config.get_pop_lifetime()
	return config.pop_start_distance + furthest * LONG_SHARE


## The shader draws the pop on a quad this far to each side of the ball: it must not be
## culled for being wider than the mesh's own box.
func _fit_quad_to(reach: float) -> void:
	_material.set_shader_parameter(&"reach", reach)
	custom_aabb = AABB(Vector3.ONE * -reach, Vector3.ONE * reach * 2.0)
