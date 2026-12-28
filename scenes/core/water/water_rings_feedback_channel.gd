class_name WaterRingsFeedbackChannel
extends FeedbackChannel
## The splash on the water where something fell in: rings and a swell on the surface, which
## the surface's shader draws and throws back from the shore. A channel of the water's
## falls: it tells the shader where the splash is, how old, how strong and which way it
## leans, and ages it until its rings are gone. How fast a fall must be for the strongest
## splash is its `speeds`.

const _SPLASH: StringName = &"splash"
const _SPLASH_HEADING: StringName = &"splash_heading"
const _RING_DELAY: StringName = &"ring_delay"
const _RING_LIFE: StringName = &"ring_life"
## The rings of a splash, as many as the surface's shader draws.
const _RINGS: int = 3
## The splash the surface shows when there is none.
const _NO_SPLASH: Vector4 = Vector4(0.0, 0.0, -1.0, 1.0)

## The weakest splash: what slips into the water still stirs it. A faster fall splashes in
## proportion to its speed, up to the strongest.
@export_range(0.0, 1.0, 0.01) var min_strength: float = 0.35
## The strongest splash, however fast the thing: 1 is the splash the surface's material
## describes.
@export_range(1.0, 5.0, 0.01) var max_strength: float = 2.2
## How fast something must move over the water as it falls in for its splash to lean all
## the way: slower, the splash leans in proportion.
@export_range(0.1, 10.0, 0.01, "suffix:m/s") var full_lean_speed: float = 1.5

## The surface of the water: what the splash shows on. Set by the water's feedback.
var surface: MeshInstance3D

var _age: float = 0.0
var _place: Vector2
var _strength: float = 1.0
## How long the rings of a splash show, in seconds: what the surface's material says.
var _rings_time: float = 0.0


func _ready() -> void:
	set_process(false)


func _process(delta: float) -> void:
	_age += delta
	if _age > _rings_time:
		_stop()
		return
	_show(_age)


## Splashes on the cue's point, leaning the way the cue's thing moved over the water.
func _play(feedback_cue: FeedbackCue, strength: float) -> void:
	var water: Node3D = feedback_cue.subject
	var point: Vector3 = water.to_local(feedback_cue.point)
	var velocity: Vector3 = (
		water.global_basis.inverse() * (feedback_cue.direction * feedback_cue.speed)
	)
	var heading: Vector2 = (Vector2(velocity.x, velocity.z) / full_lean_speed).limit_length(1.0)
	var material: ShaderMaterial = surface.material_override
	var ring_delay: float = material.get_shader_parameter(_RING_DELAY)
	var ring_life: float = material.get_shader_parameter(_RING_LIFE)
	_rings_time = ring_life + ring_delay * (_RINGS - 1)
	_place = Vector2(point.x, point.z)
	_strength = maxf(min_strength, max_strength * strength)
	_age = 0.0
	surface.set_instance_shader_parameter(_SPLASH_HEADING, heading)
	_show(0.0)
	set_process(true)


## The water is still at once.
func _stop() -> void:
	set_process(false)
	surface.set_instance_shader_parameter(_SPLASH, _NO_SPLASH)


func _show(age: float) -> void:
	surface.set_instance_shader_parameter(_SPLASH, Vector4(_place.x, _place.y, age, _strength))
