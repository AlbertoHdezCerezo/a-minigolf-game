class_name LevelData
extends RefCounted
## A level as data: layers of tiles on the grid, the flexible ramps between them, where the
## ground under them is left out, how deep the ground goes, and the level's name and biome.
## One layer is one height step: a tile on layer 3 has its floor three steps up. LevelFile
## saves it; the course builder turns it into a course.

## The name people read.
var name: String = ""
## The id of the biome the level is shown in.
var biome: StringName = &""
## How far the ground goes down below the lowest tile, in height steps.
var ground_depth: int = 16
## The layers, from the lowest up. A layer's index is its height in steps.
var layers: Array[LevelLayer] = [LevelLayer.new()]
## The cells (x, z) with no ground under their tiles: they float, as bridges do. Every other
## cell stands on solid ground.
var open_ground: Dictionary[Vector2i, bool] = {}
## The flexible ramps, in the order they were made.
var ramps: Array[LevelRamp] = []


## Returns the tile placed on [param cell] of [param layer], or null.
func tile_at(layer: int, cell: Vector2i) -> LevelTile:
	if layer < 0 or layer >= layers.size():
		return null
	return layers[layer].tiles.get(cell)


## Places [param tile] on [param cell] of [param layer], in place of what was there. A null
## tile clears the cell. A layer the level does not have is an error.
func set_tile(layer: int, cell: Vector2i, tile: LevelTile) -> void:
	if layer < 0 or layer >= layers.size():
		push_error("LevelData: there is no layer %d." % layer)
		return
	if tile == null:
		layers[layer].tiles.erase(cell)
	else:
		layers[layer].tiles[cell] = tile


## Whether the tiles on [param cell] stand on solid ground.
func has_ground(cell: Vector2i) -> bool:
	return not open_ground.has(cell)


## Puts solid ground under [param cell], or leaves it out.
func set_ground(cell: Vector2i, is_solid: bool) -> void:
	if is_solid:
		open_ground.erase(cell)
	else:
		open_ground[cell] = true
