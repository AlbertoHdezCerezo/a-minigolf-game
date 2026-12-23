class_name ShaderWarmUp
extends Node3D
## Draws everything under a root once before play, so no shader is compiled the first time
## something appears: the Compatibility renderer compiles a material's shader when it is first
## drawn, which stops the game for a frame (PLAT-06, PLAT-08).
##
## warm_up() takes every piece of geometry under the root that is drawn with a material,
## hidden ones too (DrawnMaterials), and draws a plain copy of each (ShaderWarmUpCopy), one per
## set of shaders, in front of the camera for FRAMES frames: in the real world, so with the
## lights of play. The Cover, in the clear colour, hides them. A shader is warmed once in a
## run: a root with nothing new gets no copies and no cover.
##
## A mesh still without a surface, such as a ribbon built later, and particles or other
## geometry with no override material are not warmed. The cover is the colour the game opens
## on; over a level already showing it would be seen.

## Frames the copies are drawn for. Godot asks for one; the second is for a first frame that
## was not drawn.
const FRAMES: int = 2

## What was drawn already in this run: for each copy made, whether it cast a shadow and the
## shaders it was drawn with.
static var _warmed: Array[Array] = []

var _frames_left: int = 0

@onready var _copies: Node3D = %Copies
@onready var _cover: CanvasLayer = %Cover
@onready var _cover_color: ColorRect = %CoverColor


func _ready() -> void:
	set_process(false)


func _process(_delta: float) -> void:
	if _frames_left == 0:
		_put_away()
		return
	_frames_left -= 1
	_stay_in_view()


## Draws what is under `root` and was not drawn yet in this run, behind the cover, for the
## next FRAMES frames.
func warm_up(root: Node) -> void:
	for geometry: GeometryInstance3D in DrawnMaterials.geometry_under(root):
		if _is_new(geometry):
			_copies.add_child(ShaderWarmUpCopy.of(geometry))
	if _copies.get_child_count() == 0:
		return
	_cover_color.color = RenderingServer.get_default_clear_color()
	_cover.show()
	_frames_left = FRAMES
	_stay_in_view()
	set_process(true)


## Whether drawing `geometry` compiles something not drawn yet in this run, which it then
## counts as drawn: a shadow cast is one more shader than the ones of its materials.
func _is_new(geometry: GeometryInstance3D) -> bool:
	var casts_shadow: bool = geometry.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var drawn_with: Array = [casts_shadow, DrawnMaterials.shaders_of(geometry)]
	if drawn_with in _warmed:
		return false
	_warmed.append(drawn_with)
	return true


## Keeps the copies in the middle of what the camera draws: only what is in view is drawn.
func _stay_in_view() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	var depth: float = (camera.near + camera.far) * 0.5
	global_transform = Transform3D(
		Basis.IDENTITY, camera.global_position - camera.global_basis.z * depth
	)


func _put_away() -> void:
	for copy: Node in _copies.get_children():
		copy.queue_free()
	_cover.hide()
	set_process(false)
