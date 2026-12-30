class_name OcclusionCutoutParameters
extends RefCounted
## The occlusion cutout as the shaders see it: where its circle is, how wide, from what height
## surfaces are cut, which parts stay whole, and the tone of what shows through it. Set the
## fields, then [method write]. It owns the cutout's global shader parameters and is the only
## one to write them. ARC-07, ARC-16.
##
## The fields are the record of what the shaders were told: the RenderingServer cannot be
## asked for it without a screen.

## The centre of the circle in the world (xyz) and its radius (w).
const CUTOUT: StringName = &"cutout"
## The height in the world above which surfaces are cut.
const MIN_HEIGHT: StringName = &"cutout_min_height"
## How whole each numbered part of a mesh stays in the circle: a texture, one texel each.
const KEPT: StringName = &"cutout_kept"
## The tone laid over what shows through the circle, with how much of it as alpha.
const SHADE: StringName = &"cutout_shade"
## Every global shader parameter the cutout owns.
const NAMES: Array[StringName] = [CUTOUT, MIN_HEIGHT, KEPT, SHADE]
## The numbers the parts of a mesh can have are below this one.
const PARTS: int = _KEPT_SIDE * _KEPT_SIDE

# The side of the texture of the parts.
const _KEPT_SIDE: int = 128

# What the shaders hold now, whoever wrote it.
static var _written_cutout: Vector4 = Vector4.ZERO
static var _written_min_height: float = 0.0
static var _written_kept := PackedByteArray()
static var _kept_texture: ImageTexture = null
static var _written_shade := Color(0.0, 0.0, 0.0, 0.0)

## The centre of the circle, in the world.
var position: Vector3 = Vector3.ZERO
## The radius of the circle. 0 cuts nothing.
var radius: float = 0.0
## Only what is higher than this, in the world, is cut.
var min_height: float = 0.0
## How whole each part stays in the circle, by its number: 0 cut as any other, 255 whole.
var kept := PackedByteArray()
## The tone of what shows through the circle, with how much of it as alpha.
var shade := Color(0.0, 0.0, 0.0, 0.0)


func _init() -> void:
	kept.resize(PARTS)


## Cuts nothing until [method resume], whoever cuts: for a picture drawn between two frames.
static func pause() -> void:
	RenderingServer.global_shader_parameter_set(CUTOUT, Vector4.ZERO)


## Cuts again what was cut before [method pause].
static func resume() -> void:
	RenderingServer.global_shader_parameter_set(CUTOUT, _written_cutout)


## Gives the fields to the shaders. What did not change is not sent again.
func write() -> void:
	var cutout := Vector4(position.x, position.y, position.z, radius)
	if cutout != _written_cutout:
		_written_cutout = cutout
		RenderingServer.global_shader_parameter_set(CUTOUT, cutout)
	if min_height != _written_min_height:
		_written_min_height = min_height
		RenderingServer.global_shader_parameter_set(MIN_HEIGHT, min_height)
	if kept != _written_kept:
		_written_kept = kept.duplicate()
		_write_kept()
	if shade != _written_shade:
		_written_shade = shade
		RenderingServer.global_shader_parameter_set(SHADE, shade)


## Closes the circle in the shaders.
func clear() -> void:
	radius = 0.0
	write()


func _write_kept() -> void:
	var image := Image.create_from_data(_KEPT_SIDE, _KEPT_SIDE, false, Image.FORMAT_R8, kept)
	if _kept_texture != null:
		_kept_texture.update(image)
		return
	_kept_texture = ImageTexture.create_from_image(image)
	RenderingServer.global_shader_parameter_set(KEPT, _kept_texture.get_rid())
