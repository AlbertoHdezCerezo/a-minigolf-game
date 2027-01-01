@tool
class_name SunShadow
extends Node
## The shadows a level's sun casts. Those of the hole are drawn once, as a SunShadowMap, and again
## only when the hole or the sun changes. The ball's is worked out in the shader, from where the
## ball is drawn. LevelSun turns it, and whoever shows a hole gives it the hole and the ball.
##
## What it gives the shaders is global, and a LevelPicture has one too. So it follows a ball from
## frame to frame only for the game, which asks for it ([method follow_ball]); a picture writes
## its ball once, and the game's environment is applied again after it. SCN-05, BALL-09, ARC-10,
## ARC-16, PLAT-08.

const Parameters = preload("res://scenes/core/world/biome/biome_shader_parameters.gd")
## Only the hole the shadows were drawn for shows them, not the others drawn beside the game.
const _CATCHES: StringName = &"catches_sun_shadow"
## What the ball's ready pulse does to the ball: its size, and how far it is lifted.
const _POP_SIZE: StringName = &"pop_size"
const _POP_LIFT: StringName = &"pop_lift"

## The ball that casts a shadow: a sphere, or null for none. Its shadow moves to where the ball is
## each time the shadows are written.
var ball_mesh: MeshInstance3D
## The most texels along a side of the image.
var max_side: int = SunShadowMap.MAX_SIDE
## What the hole shades, or null before there is a hole.
var map: SunShadowMap:
	get:
		return _map

var _map: SunShadowMap
var _build: HoleBuild
var _to_sun: Vector3 = Vector3.UP


func _init() -> void:
	# The ball has moved by then.
	process_priority = 100


## Not in _init: a node that has a _process is switched on as it gets ready.
func _ready() -> void:
	set_process(false)


## What it gives the shaders is global and would outlive it, and the image goes with it.
func _exit_tree() -> void:
	Parameters.write(Parameters.SUN_SHADOW_AREA, Vector4.ZERO)
	Parameters.write(Parameters.SUN_SHADOW_BALL, Vector4.ZERO)


func _process(_delta: float) -> void:
	_write_ball()


## Casts the shadows of [param build], which is in the tree, in place of the hole before.
func show_hole(build: HoleBuild) -> void:
	if build == _build and _map != null:
		write()
		return
	_build = build
	for node: Node in _build.find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).set_instance_shader_parameter(_CATCHES, 1.0)
	_draw()
	write()


## Casts the shadows of a sun that stands towards [param to_sun], a vector of length 1.
func turn_to(to_sun: Vector3) -> void:
	if not to_sun.is_equal_approx(_to_sun):
		_to_sun = to_sun
		_draw()
	write()


## Casts the shadow of [param mesh], a ball, and keeps it under the ball as it moves. For the one
## ball of the game.
func follow_ball(mesh: MeshInstance3D) -> void:
	ball_mesh = mesh
	set_process(true)


## Gives the shaders all it has: another one may have written since.
func write() -> void:
	_write_ball()
	if _map == null or _map.texture == null:
		Parameters.write(Parameters.SUN_SHADOW_AREA, Vector4.ZERO)
		return
	Parameters.write(Parameters.SUN_SHADOW_MAP, _map.texture.get_rid())
	Parameters.write(Parameters.SUN_SHADOW_AREA, _map.area)
	Parameters.write(Parameters.SUN_SHADOW_HEIGHTS, _map.heights)


## A hole that is on its way out is not drawn again: the next one is coming.
func _draw() -> void:
	if not is_instance_valid(_build) or _build.is_queued_for_deletion():
		return
	if _build.is_inside_tree():
		_map = SunShadowMap.new(_build, _to_sun, max_side)


func _write_ball() -> void:
	Parameters.write(Parameters.SUN_SHADOW_BALL, _ball_sphere())


## The ball as it is drawn in this frame: its centre and its radius, which is 0 without a ball.
func _ball_sphere() -> Vector4:
	if not is_instance_valid(ball_mesh) or not ball_mesh.is_visible_in_tree():
		return Vector4.ZERO
	var drawn: Transform3D = ball_mesh.global_transform
	if ball_mesh.is_physics_interpolated():
		drawn = ball_mesh.get_global_transform_interpolated()
	var centre: Vector3 = drawn.origin + Vector3.UP * _pop(_POP_LIFT, 0.0)
	var sphere: SphereMesh = ball_mesh.mesh
	var radius: float = sphere.radius * drawn.basis.x.length() * _pop(_POP_SIZE, 1.0)
	return Vector4(centre.x, centre.y, centre.z, radius)


## What the ready pulse gives the ball's shader, or [param unset] before the first pulse.
func _pop(parameter: StringName, unset: float) -> float:
	var value: Variant = ball_mesh.get_instance_shader_parameter(parameter)
	return value if value is float else unset
