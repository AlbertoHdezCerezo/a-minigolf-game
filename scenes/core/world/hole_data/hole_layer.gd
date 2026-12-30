class_name HoleLayer
extends RefCounted
## One layer of a hole: the tiles that stand at one height, by the grid cell (x, z) each is
## placed on. A tile longer than one cell is stored once, on its first cell.

## The tiles of the layer, by cell.
var tiles: Dictionary[Vector2i, HoleTile] = {}
## What tells the layer from the others while its hole is open, wherever it goes: its copies
## share it, and it is not saved.
var identity: RefCounted = RefCounted.new()


## Returns a layer of its own with the same tiles, known as the same layer.
func copy() -> HoleLayer:
	var other := HoleLayer.new()
	other.tiles = tiles.duplicate()
	other.identity = identity
	return other


## Whether [param other] has the same tiles on the same cells.
func equals(other: HoleLayer) -> bool:
	if tiles.size() != other.tiles.size():
		return false
	for cell: Vector2i in tiles:
		var tile: HoleTile = other.tiles.get(cell)
		if not tiles[cell].equals(tile):
			return false
	return true
