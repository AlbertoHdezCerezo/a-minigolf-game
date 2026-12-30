class_name ReachableTilesFinder
extends RefCounted
## Finds the tiles the ball can go on to from the one it is on. SCN-07.
##
## [codeblock]
## var finder := ReachableTilesFinder.new(tiles, grid)
## var near: Array[PlacedTile] = finder.find_from(tile, is_near)
## [/codeblock]
##
## The ball goes from a tile to the one beside it when the floor there is level with its own at
## both ends of their shared edge, or lower: it can drop, not climb a step. A border wall on the
## edge stops it, and so do blocks that close the whole edge; those of a tile it drops on to are
## below it, and do not. It never goes on to water. Which tiles are beside which is worked out
## once, for the whole hole.

## Heights closer than this are the same, and a block this close to an edge stands on it.
const _TOLERANCE: float = 0.001

var _grid: CourseGridData
## The tiles that cover each cell, on every layer.
var _covering: Dictionary[Vector2i, Array] = {}
## The tiles the ball can go on to straight from each tile.
var _next: Dictionary[PlacedTile, Array] = {}


## Takes the tiles the hole shows: not those buried in the ground of a higher one.
func _init(tiles: Array[PlacedTile], grid: CourseGridData) -> void:
	_grid = grid
	for tile: PlacedTile in tiles:
		for cell: Vector2i in tile.cells:
			if not _covering.has(cell):
				_covering[cell] = []
			_covering[cell].append(tile)
	for tile: PlacedTile in tiles:
		_next[tile] = _find_next(tile)


## Returns [param start] and every tile the ball can go on to from it through tiles that
## [param can_enter] says yes to: it takes a PlacedTile and returns whether to go on to it.
func find_from(start: PlacedTile, can_enter: Callable) -> Array[PlacedTile]:
	var found: Array[PlacedTile] = [start]
	var index: int = 0
	while index < found.size():
		for next: PlacedTile in _next[found[index]]:
			if not found.has(next) and can_enter.call(next):
				found.append(next)
		index += 1
	return found


## Returns the tile whose floor is under [param place], the highest of them, or null.
func find_under(place: Vector3) -> PlacedTile:
	var on_ground := Vector2(place.x, place.z)
	var under: PlacedTile = null
	for tile: PlacedTile in _covering.get(Vector2i((on_ground / _grid.tile_size).round()), []):
		var height: float = tile.floor_at(on_ground)
		if height <= place.y and (under == null or height > under.floor_at(on_ground)):
			under = tile
	return under


func _find_next(tile: PlacedTile) -> Array[PlacedTile]:
	var next: Array[PlacedTile] = []
	for cell: Vector2i in tile.cells:
		for side: int in GridSide.SIDES:
			var beyond: Vector2i = cell + GridSide.offset(side)
			if tile.cells.has(beyond) or tile.walled & side != 0:
				continue
			var edge: PackedVector2Array = _edge(cell, side)
			var landing: PlacedTile = _find_landing(tile, beyond, edge)
			if landing == null or landing.tile.kind == CourseTile.Kind.WATER:
				continue
			var in_the_way: Array[PlacedTile] = [tile]
			if not _is_higher(tile, landing, edge):
				if landing.walled & GridSide.opposite(side) != 0:
					continue
				in_the_way.append(landing)
			if _has_gap(edge, in_the_way):
				next.append(landing)
	return next


## Returns the tile on [param cell] where the ball lands when it leaves [param tile] over
## [param edge]: the highest one that is not higher than the tile, or null.
func _find_landing(tile: PlacedTile, cell: Vector2i, edge: PackedVector2Array) -> PlacedTile:
	var landing: PlacedTile = null
	for other: PlacedTile in _covering.get(cell, []):
		if _is_higher(other, tile, edge):
			continue
		if landing == null or _is_higher(other, landing, edge):
			landing = other
	return landing


## Whether the floor of [param tile] is higher than that of [param other] at an end of
## [param edge].
func _is_higher(tile: PlacedTile, other: PlacedTile, edge: PackedVector2Array) -> bool:
	for end: Vector2 in edge:
		if tile.floor_at(end) > other.floor_at(end) + _TOLERANCE:
			return true
	return false


## Whether the blocks of [param tiles] leave the ball a gap somewhere along [param edge].
func _has_gap(edge: PackedVector2Array, tiles: Array[PlacedTile]) -> bool:
	var gaps: Array[PackedVector2Array] = [edge]
	for tile: PlacedTile in tiles:
		for block: PackedVector2Array in tile.tile.blocks:
			for grown: PackedVector2Array in Geometry2D.offset_polygon(
				tile.outline(block), _TOLERANCE
			):
				var left: Array[PackedVector2Array] = []
				for gap: PackedVector2Array in gaps:
					left.append_array(Geometry2D.clip_polyline_with_polygon(gap, grown))
				gaps = left
	return not gaps.is_empty()


## Returns the two ends of the edge on [param side] of [param cell], on the ground of the world.
func _edge(cell: Vector2i, side: int) -> PackedVector2Array:
	var step: Vector2 = GridSide.offset(side)
	var middle: Vector2 = (Vector2(cell) + step * 0.5) * _grid.tile_size
	var half: Vector2 = step.orthogonal() * _grid.tile_size * 0.5
	return PackedVector2Array([middle - half, middle + half])
