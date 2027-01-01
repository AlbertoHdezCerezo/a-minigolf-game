class_name HoleRampEnd
extends RefCounted
## One end of a flexible ramp: the side of a rectangle of tiles that the ramp joins, on one
## layer of the hole. The ramp meets the middle of that side, at the height of the layer.
##
## An end is never changed: another takes its place. Copies of a hole share them.

## The layer the tiles are on: the height of this end, in steps.
var layer: int
## The tiles, as cells of the grid.
var cells: Rect2i
## The side of the rectangle the ramp joins, as one GridSide flag.
var side: int


func _init(on_layer: int, tiles: Rect2i, joined_side: int) -> void:
	layer = on_layer
	cells = tiles
	side = joined_side


## Returns how many tiles long the joined side is.
func length() -> int:
	return cells.size.x if side & (GridSide.NORTH | GridSide.SOUTH) != 0 else cells.size.y


## Returns the cells of the tiles along the joined side.
func cells_along() -> Array[Vector2i]:
	var step: Vector2i = GridSide.offset(side)
	var found: Array[Vector2i] = []
	for x: int in range(cells.position.x, cells.end.x):
		for z: int in range(cells.position.y, cells.end.y):
			if not cells.has_point(Vector2i(x, z) + step):
				found.append(Vector2i(x, z))
	return found


## Returns the middle of the joined side, in tiles: a cell's centre is at its coordinates.
func middle() -> Vector2:
	var centre: Vector2 = Vector2(cells.position) + Vector2(cells.size - Vector2i.ONE) * 0.5
	return centre + outward() * Vector2(cells.size) * 0.5


## Returns the way out of the tiles across the joined side, as a step on the grid.
func outward() -> Vector2:
	return Vector2(GridSide.offset(side))


## Whether [param other] is the same side of the same tiles.
func equals(other: HoleRampEnd) -> bool:
	return other != null and layer == other.layer and cells == other.cells and side == other.side
