@tool
class_name BiomeFog
extends BiomePart
## The fog of a biome: the heights between which the blocks under the hole fade into the sky,
## shared with every world shader (see BiomeShaderParameters and painted_light.gdshaderinc).
## A biome without it has no fog, and neither has a biome without a sky: there would be
## nothing to fade into. Behind the menu it lies elsewhere for a while. SCN-06, ARC-16, FLOW-08.

const Parameters = preload("res://scenes/core/world/biome/biome_shader_parameters.gd")

## The top and the bottom it is on its way to from the biome's own, and how far it has got.
var _other_heights := Vector2.ZERO
var _share: float = 0.0
var _raised: float = 0.0


## Lies [param share] of the way from the biome's own heights to [param heights], a top and a
## bottom, and [param raised] metres over that.
func shift(heights: Vector2, share: float, raised: float) -> void:
	_other_heights = heights
	_share = share
	_raised = raised
	if _settings:
		_write_heights()


func _leave_out() -> void:
	Parameters.write(Parameters.FOG_STRENGTH, 0.0)


func _pick(biome: BiomeConfig) -> EditableConfig:
	return biome.fog if biome.sky else null


func _refresh() -> void:
	var fog := _settings as FogConfig
	Parameters.write(Parameters.FOG_STRENGTH, fog.strength)
	_write_heights()


func _write_heights() -> void:
	var fog := _settings as FogConfig
	Parameters.write(Parameters.FOG_TOP, lerpf(fog.top, _other_heights.x, _share) + _raised)
	Parameters.write(Parameters.FOG_BOTTOM, lerpf(fog.bottom, _other_heights.y, _share) + _raised)
