class_name OcclusionCutoutParameters
extends RefCounted
## The occlusion cutout as the shaders see it: where its circle is, how wide, and from what
## height surfaces are cut. Set the fields, then [method write]. It owns the cutout's global
## shader parameters and is the only one to write them. ARC-07, ARC-16.
##
## The fields are the record of what the shaders were told: the RenderingServer cannot be
## asked for it without a screen.

## The centre of the circle in the world (xyz) and its radius (w).
const CUTOUT: StringName = &"cutout"
## The height in the world above which surfaces are cut.
const MIN_HEIGHT: StringName = &"cutout_min_height"
## Every global shader parameter the cutout owns.
const NAMES: Array[StringName] = [CUTOUT, MIN_HEIGHT]

# What the shaders hold now, whoever wrote it.
static var _written_cutout: Vector4 = Vector4.ZERO
static var _written_min_height: float = 0.0

## The centre of the circle, in the world.
var position: Vector3 = Vector3.ZERO
## The radius of the circle. 0 cuts nothing.
var radius: float = 0.0
## Only what is higher than this, in the world, is cut.
var min_height: float = 0.0


## Gives the fields to the shaders. What did not change is not sent again.
func write() -> void:
	var cutout := Vector4(position.x, position.y, position.z, radius)
	if cutout != _written_cutout:
		_written_cutout = cutout
		RenderingServer.global_shader_parameter_set(CUTOUT, cutout)
	if min_height != _written_min_height:
		_written_min_height = min_height
		RenderingServer.global_shader_parameter_set(MIN_HEIGHT, min_height)


## Closes the circle in the shaders.
func clear() -> void:
	radius = 0.0
	write()
