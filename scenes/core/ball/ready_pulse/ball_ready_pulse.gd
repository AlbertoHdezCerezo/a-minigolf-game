class_name BallReadyPulse
extends MeshInstance3D
## The cue that the ball can be hit again: the ball swells and settles back with a small
## bounce, and an echo of it grows out of the ball and fades, clear at the ball and white at
## its edge. This node is the echo, a quad its shader draws flat to the screen; it counts how
## far through the cue it is and shows the pop and the echo for that moment, as its config
## says. BALL-09, ART-03, ARC-09.

const _COLOR: StringName = &"color"
const _OPACITY: StringName = &"opacity"
const _RADIUS: StringName = &"radius"
const _CLEAR_RADIUS: StringName = &"clear_radius"
const _GRADIENT: StringName = &"gradient"
## What the ball's shader reads to swell the ball: its size and how far it is lifted.
const _POP_SIZE: StringName = &"pop_size"
const _POP_LIFT: StringName = &"pop_lift"

## The look and timing of the cue, read as it plays (DBG-01).
@export var config: BallReadyPulseConfig
## The ball's mesh: what the pop swells, through its shader. Set by the ball's scene.
@export var ball_mesh: MeshInstance3D

## The ball's radius, set by the ball.
var ball_radius: float = 0.0

## Seconds since the cue started; below zero while none plays.
var _age: float = -1.0


func _ready() -> void:
	if config == null:
		config = BallReadyPulseConfig.new()
	# The echo follows the ball's centre, which does not move during the cue; the ball's turns
	# mean nothing to a disc flat to the screen.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	stop()


func _process(delta: float) -> void:
	_age += delta
	if _age >= config.duration:
		stop()
		return
	_show_cue_at(_age / config.duration)


## Plays the cue once, from its start.
func play() -> void:
	_age = 0.0
	show()
	set_process(true)
	_show_cue_at(0.0)


## Ends the cue at once and puts the ball's mesh back as it was.
func stop() -> void:
	_age = -1.0
	hide()
	set_process(false)
	_pop_ball_to(1.0)


## Whether the cue is playing.
func is_playing() -> bool:
	return _age >= 0.0


func _show_cue_at(progress: float) -> void:
	_pop_ball_to(config.pop_scale_at(progress))
	var radius: float = config.echo_radius_at(progress, ball_radius)
	set_instance_shader_parameter(_COLOR, config.color)
	set_instance_shader_parameter(_OPACITY, config.echo_opacity_at(progress))
	set_instance_shader_parameter(_RADIUS, radius)
	set_instance_shader_parameter(_CLEAR_RADIUS, ball_radius)
	set_instance_shader_parameter(_GRADIENT, config.echo_gradient)
	# The shader draws the disc wider than the quad's own box: it must not be culled for it.
	custom_aabb = AABB(Vector3.ONE * -radius * 2.0, Vector3.ONE * radius * 4.0)


## Sizes the ball to `size`, as a share of its own, growing from the ground up so it never
## sinks into the floor. The ball's shader does it: the mesh rolls with the body, in physics
## steps, and moving it from here would fight that.
func _pop_ball_to(size: float) -> void:
	if ball_mesh == null:
		return
	ball_mesh.set_instance_shader_parameter(_POP_SIZE, size)
	ball_mesh.set_instance_shader_parameter(_POP_LIFT, (size - 1.0) * ball_radius)
