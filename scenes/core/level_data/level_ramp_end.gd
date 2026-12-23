class_name LevelRampEnd
extends RefCounted
## One end of a flexible ramp: the side of a rectangle of tiles of one layer that the ramp
## joins. The ramp meets the middle of that side, at the height of the layer.

## The layer the tiles are on: the height of this end, in steps.
var layer: int = 0
## The tiles, as cells of the grid.
var cells: Rect2i = Rect2i(0, 0, 1, 1)
## The side of the rectangle the ramp joins, as one GridSide flag.
var side: int = GridSide.NORTH


func _init(
	on_layer: int = 0, tiles: Rect2i = Rect2i(0, 0, 1, 1), joined_side: int = GridSide.NORTH
) -> void:
	layer = on_layer
	cells = tiles
	side = joined_side


## Returns an end at the same place.
func duplicate() -> LevelRampEnd:
	return LevelRampEnd.new(layer, cells, side)


## Whether [param other] is the same side of the same tiles.
func equals(other: LevelRampEnd) -> bool:
	return other != null and layer == other.layer and cells == other.cells and side == other.side


## Returns how many tiles long the joined side is.
func length() -> int:
	return cells.size.x if side & (GridSide.NORTH | GridSide.SOUTH) != 0 else cells.size.y


## Returns the middle of the joined side, in tiles: a cell's centre is at its coordinates.
func middle() -> Vector2:
	var centre: Vector2 = Vector2(cells.position) + Vector2(cells.size - Vector2i.ONE) * 0.5
	return centre + outward() * Vector2(cells.size) * 0.5


## Returns the way out of the tiles across the joined side, as a step on the grid.
func outward() -> Vector2:
	return Vector2(GridSide.offset(side))


## Returns the tiles along the joined side: those the ball leaves for the ramp.
func side_cells() -> Rect2i:
	var along: Rect2i = cells_beyond()
	along.position -= GridSide.offset(side)
	return along


## Returns the cells just across the joined side: where the ramp starts.
func cells_beyond() -> Rect2i:
	var step: Vector2i = GridSide.offset(side)
	var beyond: Rect2i = cells
	if step.x != 0:
		beyond.position.x = cells.end.x if step.x > 0 else cells.position.x - 1
		beyond.size.x = 1
	else:
		beyond.position.y = cells.end.y if step.y > 0 else cells.position.y - 1
		beyond.size.y = 1
	return beyond
