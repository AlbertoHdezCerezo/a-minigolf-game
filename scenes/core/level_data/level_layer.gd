class_name LevelLayer
extends RefCounted
## One layer of a level: the tiles that stand at one height, by the grid cell (x, z) each is
## placed on. A tile longer than one cell is stored once, on its first cell.

## The tiles of the layer, by cell.
var tiles: Dictionary[Vector2i, LevelTile] = {}
## What tells the layer from the others while its level is open, wherever it goes: its copies
## share it, and it is not saved.
var identity: RefCounted = RefCounted.new()


## Returns a layer of its own with the same tiles, known as the same layer.
func copy() -> LevelLayer:
	var other := LevelLayer.new()
	other.tiles = tiles.duplicate()
	other.identity = identity
	return other


## Whether [param other] has the same tiles on the same cells.
func equals(other: LevelLayer) -> bool:
	if tiles.size() != other.tiles.size():
		return false
	for cell: Vector2i in tiles:
		var tile: LevelTile = other.tiles.get(cell)
		if not tiles[cell].equals(tile):
			return false
	return true
