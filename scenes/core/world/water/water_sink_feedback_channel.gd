class_name WaterSinkFeedbackChannel
extends FeedbackChannel
## What fell into the water, seen under it: a ball in the water's mirror that dives on the
## way the thing was moving, slowed by the water, then sinks out of sight. A channel of the
## water's falls: it puts the ball where the cue says, as big as the thing that fell, and
## moves it until it is too deep to be seen.

const _MOVED: StringName = &"moved"
const _SIZE: StringName = &"size"
const _CLEAR_DEPTH: StringName = &"clear_depth"

## How fast the water slows what dives into it on its way down: the higher, the shorter
## the dive.
@export_range(0.0, 60.0, 0.1) var drag: float = 30.0
## How fast the water slows it on its way over the hole: the lower, the further it slides
## on the way it was rolling.
@export_range(0.0, 60.0, 0.1) var slide_drag: float = 6.0
## How fast a thing goes on sinking once the water has slowed it.
@export_range(0.0, 1.0, 0.005, "suffix:m/s") var sink_speed: float = 0.25

## The ball the mirror shows under the water. Set by the water's feedback.
var sunk: MeshInstance3D
## The height of the water, in the hole. Set by the water's feedback.
var water_height: float = 0.0

## Where it is and how it moves, in the water's own space.
var _place: Vector3
var _velocity: Vector3
var _radius: float = 0.0
## How far under the surface it is lost from sight: what its material says.
var _clear_depth: float = 0.0


func _ready() -> void:
	set_process(false)


func _process(delta: float) -> void:
	var slide: float = exp(-slide_drag * delta)
	_velocity.x *= slide
	_velocity.z *= slide
	_velocity.y = -sink_speed + (_velocity.y + sink_speed) * exp(-drag * delta)
	_place += _velocity * delta
	sunk.set_instance_shader_parameter(_MOVED, _place)
	if water_height - _place.y - _radius > _clear_depth:
		_stop()


## Shows the ball that fell in, the cue's other, under the water at the cue's point, diving
## on the way it moved.
func _play(feedback_cue: FeedbackCue, _strength: float) -> void:
	var water: Node3D = feedback_cue.subject
	var fallen: Ball = feedback_cue.other as Ball
	if fallen == null:
		push_error("What fell into the water is no ball: %s" % get_path())
		return
	var material: ShaderMaterial = sunk.material_override
	_clear_depth = material.get_shader_parameter(_CLEAR_DEPTH)
	_radius = fallen.config.radius
	_place = water.to_local(feedback_cue.point)
	_velocity = water.global_basis.inverse() * (feedback_cue.direction * feedback_cue.speed)
	sunk.set_instance_shader_parameter(_SIZE, _radius)
	sunk.set_instance_shader_parameter(_MOVED, _place)
	sunk.visible = true
	set_process(true)


## It is out of sight at once.
func _stop() -> void:
	set_process(false)
	sunk.visible = false
