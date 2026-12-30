class_name BallReadyPulseFeedbackChannel
extends FeedbackChannel
## The pulse that shows the ball can be hit again: the ball swells and settles back with a
## small bounce, and an echo of it grows out of the ball and fades, clear at the ball and
## white at its edge. A channel of the ball being ready: played, it runs the pulse once from
## its start; stopped, it ends at once with the ball as it was. Its echo is a quad its shader
## draws flat to the screen; the channel counts how far through the pulse it is and shows the
## pop and the echo for that moment, as its config says. BALL-09, ART-03, ARC-09, ARC-18.

const _COLOR: StringName = &"color"
const _OPACITY: StringName = &"opacity"
const _RADIUS: StringName = &"radius"
const _CLEAR_RADIUS: StringName = &"clear_radius"
const _GRADIENT: StringName = &"gradient"
## What the ball's shader reads to swell the ball: its size and how far it is lifted.
const _POP_SIZE: StringName = &"pop_size"
const _POP_LIFT: StringName = &"pop_lift"

## The look and timing of the pulse, read as it plays (DBG-01).
@export var config: BallReadyPulseConfig
## The ball's mesh: what the pop swells, through its shader. Set by the ball's feedback.
var ball_mesh: MeshInstance3D

## The ball's radius. Set by the ball's feedback.
var ball_radius: float = 0.0

## Seconds since the pulse started; below zero while none plays.
var _age: float = -1.0

@onready var _echo: MeshInstance3D = %Echo


func _ready() -> void:
	if config == null:
		config = BallReadyPulseConfig.new()
	# The echo follows the ball's centre, which does not move during the pulse; the ball's turns
	# mean nothing to a disc flat to the screen.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_stop()


func _process(delta: float) -> void:
	_age += delta
	if _age >= config.duration:
		_stop()
		return
	_show_pulse_at(_age / config.duration)


## Plays the pulse once, from its start.
func _play(_feedback_cue: FeedbackCue, _strength: float) -> void:
	_age = 0.0
	show()
	set_process(true)
	_show_pulse_at(0.0)


## Ends the pulse at once and puts the ball's mesh back as it was.
func _stop() -> void:
	_age = -1.0
	hide()
	set_process(false)
	_pop_ball_to(1.0)


## Whether the pulse is playing.
func is_playing() -> bool:
	return _age >= 0.0


func _show_pulse_at(progress: float) -> void:
	_pop_ball_to(config.pop_scale_at(progress))
	var radius: float = config.echo_radius_at(progress, ball_radius)
	_echo.set_instance_shader_parameter(_COLOR, config.color)
	_echo.set_instance_shader_parameter(_OPACITY, config.echo_opacity_at(progress))
	_echo.set_instance_shader_parameter(_RADIUS, radius)
	_echo.set_instance_shader_parameter(_CLEAR_RADIUS, ball_radius)
	_echo.set_instance_shader_parameter(_GRADIENT, config.echo_gradient)
	# The shader draws the disc wider than the quad's own box: it must not be culled for it.
	_echo.custom_aabb = AABB(Vector3.ONE * -radius * 2.0, Vector3.ONE * radius * 4.0)


## Sizes the ball to `size`, as a share of its own, growing from the ground up so it never
## sinks into the floor. The ball's shader does it: the mesh rolls with the body, in physics
## steps, and moving it from here would fight that.
func _pop_ball_to(size: float) -> void:
	if ball_mesh == null:
		return
	ball_mesh.set_instance_shader_parameter(_POP_SIZE, size)
	ball_mesh.set_instance_shader_parameter(_POP_LIFT, (size - 1.0) * ball_radius)
