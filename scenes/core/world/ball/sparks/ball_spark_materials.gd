class_name BallSparkMaterials
extends RefCounted
## What every burst of the ball's sparks is drawn with: the drops' material and the quad they
## are drawn on. It keeps the material on the config's settings, so a changed setting shows on
## sparks already made (DBG-01). BALL-07.

const SPARK_SHADER: Shader = preload("res://scenes/core/world/ball/sparks/ball_spark.gdshader")
## The shader moves the quad well off the hit and towards the camera: it must still be drawn
## when the hit itself is just off screen.
const DRAWN_WITHIN: AABB = AABB(Vector3.ONE * -0.25, Vector3.ONE * 0.5)

## What the drops are drawn with.
var spark: ShaderMaterial = ShaderMaterial.new()
## What the drops are drawn on.
var quad: QuadMesh = QuadMesh.new()

var _config: BallBounceParticlesConfig


func _init(config: BallBounceParticlesConfig) -> void:
	_config = config
	spark.shader = SPARK_SHADER
	quad.custom_aabb = DRAWN_WITHIN
	_config.changed.connect(_apply_config)
	_apply_config()


func _apply_config() -> void:
	_apply_shape()
	_apply_timing()


func _apply_shape() -> void:
	spark.set_shader_parameter(&"color", _config.color)
	spark.set_shader_parameter(&"width", _config.width)
	spark.set_shader_parameter(&"tail_sharpness", _config.tail_sharpness)
	spark.set_shader_parameter(&"stretch", _config.stretch)
	spark.set_shader_parameter(&"size_at_end", _config.size_at_end)


func _apply_timing() -> void:
	spark.set_shader_parameter(&"drift_speed", _config.drift_speed)
	spark.set_shader_parameter(&"pop_time", _config.pop_time)
	spark.set_shader_parameter(&"flight_time", _config.flight_time)
	spark.set_shader_parameter(&"hold_time", _config.hold_time)
	spark.set_shader_parameter(&"fade_time", _config.fade_time)
