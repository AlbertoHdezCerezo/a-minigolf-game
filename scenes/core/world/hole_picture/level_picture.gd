class_name LevelPicture
extends HolePicture
## Draws the picture of a level: its hole as the player first sees it, from the camera a level
## opens with, under the level's sun and with the ball on the tee. The sun and the wind are the same
## for the whole game too, so the game has to show its own again after a picture. FRONT-07, ARC-35.

## The size of a picture, in pixels: the shape of the screen the game is designed for, so a
## level has the same picture on every device, and as fine as the photos are shown.
const SIZE: Vector2i = Vector2i(360, 782)
const CAMERA_RIG: PackedScene = preload("res://scenes/core/world/camera_rig/camera_rig.tscn")
const ENVIRONMENT: PackedScene = preload(
	"res://scenes/core/world/level_environment/level_environment.tscn"
)
## What the ball's ready pulse does to it: here it has none.
const _POP_SIZE: StringName = &"pop_size"
const _POP_LIFT: StringName = &"pop_lift"
## The most texels along a side of its image of the shadows: several for each pixel of a picture.
const _SHADOW_SIDE: int = 1024

## The sun and the wind of the next picture. A part it leaves out is the game's usual one, and
## null leaves out all.
var environment: LevelEnvironmentConfig
## The ball of the game, to show one like it on the tee. Without one the tee is empty.
var ball: Ball

var _camera_rig: CameraRig = CAMERA_RIG.instantiate()
## It stays between two pictures: as one leaves, it switches the shadows of the whole game off.
var _environment: LevelEnvironment = ENVIRONMENT.instantiate()
## Its scene comes with the game's usual one.
var _usual_environment: LevelEnvironmentConfig = _environment.config
var _shown_ball: MeshInstance3D


func _init() -> void:
	super()
	size = SIZE
	add_child(_camera_rig)
	add_child(_environment)


func _ready() -> void:
	_environment.sun_shadow.max_side = _SHADOW_SIDE


func draw_under(biome: BiomeConfig, picture_size: Vector2i = Vector2i.ZERO) -> Image:
	_put_ball_on_the_tee()
	_show_environment()
	_environment.sun_shadow.ball_mesh = _shown_ball
	_environment.sun_shadow.show_hole(_build)
	return super(biome, picture_size)


func _frame() -> void:
	if _build == null:
		return
	# All of the picture is free: it has no notch, whatever the device.
	_camera_rig.screen = DeviceScreen.new(size, Rect2(Vector2.ZERO, size))
	_camera_rig.frame(_build.playing_bounds)


func _show_environment() -> void:
	var shown: LevelEnvironmentConfig = _usual_environment
	if environment != null:
		shown = environment.completed_with(_usual_environment)
	_environment.apply(shown)


func _put_ball_on_the_tee() -> void:
	if _shown_ball != null:
		_shown_ball.hide()
		_shown_ball.queue_free()
		_shown_ball = null
	if ball == null or _build == null or _build.tee == null:
		return
	_shown_ball = ball.shown.duplicate()
	add_child(_shown_ball)
	_shown_ball.show()
	_shown_ball.set_instance_shader_parameter(_POP_SIZE, 1.0)
	_shown_ball.set_instance_shader_parameter(_POP_LIFT, 0.0)
	_shown_ball.global_position = _build.tee.ball_position(ball.config.radius)
	for water: Water in _build.waters:
		water.reflect(_shown_ball)
