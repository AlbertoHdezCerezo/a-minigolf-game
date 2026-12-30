class_name OcclusionCutoutRing
extends MeshInstance3D
## The edge of an occlusion cutout's circle and the glow just inside it: the Ring of
## occlusion_cutout.tscn, a flat square with occlusion_cutout_ring.gdshader. SCN-07, ARC-07.
##
## It is drawn over everything, so the ring is always whole. It lies flat on the ground
## wherever it is shown, whichever way its parent turns, and takes no part in physics
## interpolation: its cutout places it every frame.

var _ring_width: float = 0.0
var _glow_width: float = 0.0

# Each ring has its own: the scene's material is local to it.
@onready var _material: ShaderMaterial = material_override


## Takes the widths, colours and opacities of the ring and the glow from [param config].
func apply(config: OcclusionCutoutConfig) -> void:
	_ring_width = config.ring_width
	_glow_width = config.glow_width
	_material.set_shader_parameter(&"ring_color", Color(config.ring_color, config.ring_opacity))
	_material.set_shader_parameter(&"glow_color", Color(config.glow_color, config.glow_opacity))


## Draws the ring flat on the ground at [param at], round a circle of [param radius]. A
## radius of 0 hides it.
func show_at(at: Vector3, radius: float) -> void:
	visible = radius > 0.0
	if not visible:
		return
	var outer: float = radius + _ring_width
	global_transform = Transform3D(Basis.from_scale(Vector3(outer, 1.0, outer)), at)
	# The shader measures from the centre (0) to the ring's outer edge (1).
	_material.set_shader_parameter(&"ring_start", radius / outer)
	_material.set_shader_parameter(&"glow_start", maxf(radius - _glow_width, 0.0) / outer)
