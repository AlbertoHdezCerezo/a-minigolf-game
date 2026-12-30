extends BiomePart
## A biome part for the BiomePart spec: it takes the biome's depth settings and counts what the
## base class asks of it.

var refresh_count: int = 0
var leave_out_count: int = 0


func _leave_out() -> void:
	leave_out_count += 1


func _pick(biome: BiomeConfig) -> EditableConfig:
	return biome.depth


func _refresh() -> void:
	refresh_count += 1
