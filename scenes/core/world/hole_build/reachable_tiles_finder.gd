class_name ReachableTilesFinder
extends RefCounted
## Finds the tiles the ball can go on to from the one it is on, and the stretches of flexible
## ramps, which are pieces of the hole as tiles are. SCN-07.
##
## [codeblock]
## var finder := ReachableTilesFinder.new(build.tiles, build.ramps, grid)
## var near: Array[HolePiece] = finder.find_from(tile, is_near)
## [/codeblock]
##
## The ball goes from a tile to the one beside it when the floor there is level with its own at
## both ends of their shared edge, or lower: it can drop, not climb a step. A border wall on the
## edge stops it, and so do blocks that close the whole edge; those of a tile it drops on to are
## below it, and do not. It never goes on to water. A ramp takes the ball along its stretches and
## on to the tiles at its ends, whose walls it opens. A drop on to the middle of a ramp is not
## looked for. Which pieces are beside which is worked out once, for the whole hole.

## Heights closer than this are the same, and a block this close to an edge stands on it.
const _TOLERANCE: float = 0.001

var _grid: CourseGridData
## The tiles that cover each cell, on every layer.
var _covering: Dictionary[Vector2i, Array] = {}
## The stretches of ramps that lie over each cell, even in part.
var _ramps_over: Dictionary[Vector2i, Array] = {}
## The pieces the ball can go on to straight from each piece.
var _next: Dictionary[HolePiece, Array] = {}


## Takes the tiles the hole shows, not those buried in the ground of a higher one, and the
## stretches of its ramps, each ramp's in order from its start.
func _init(tiles: Array[PlacedTile], ramps: Array[HoleRampPiece], grid: CourseGridData) -> void:
	_grid = grid
	for tile: PlacedTile in tiles:
		for cell: Vector2i in tile.cells:
			if not _covering.has(cell):
				_covering[cell] = []
			_covering[cell].append(tile)
	for tile: PlacedTile in tiles:
		_next[tile] = _find_next(tile)
	for index: int in ramps.size():
		var ramp: HoleRampPiece = ramps[index]
		_next[ramp] = []
		_note_cells(ramp)
		if ramp.section > 0:
			_next[ramp].append(ramps[index - 1])
			_next[ramps[index - 1]].append(ramp)
		if ramp.end != null:
			_join_tiles(ramp)


## Returns [param start] and every piece the ball can go on to from it through pieces that
## [param can_enter] says yes to: it takes a HolePiece and returns whether to go on to it.
func find_from(start: HolePiece, can_enter: Callable) -> Array[HolePiece]:
	var found: Array[HolePiece] = [start]
	var index: int = 0
	while index < found.size():
		for next: HolePiece in _next[found[index]]:
			if not found.has(next) and can_enter.call(next):
				found.append(next)
		index += 1
	return found


## Returns the piece whose floor is under [param place], the highest of them, or null.
func find_under(place: Vector3) -> HolePiece:
	var on_ground := Vector2(place.x, place.z)
	var cell: Vector2i = _cell_at(on_ground)
	var tiles: Array = _covering.get(cell, [])
	var here: Array[HolePiece] = []
	here.assign(tiles)
	for ramp: HoleRampPiece in _ramps_over.get(cell, []):
		if ramp.covers(on_ground):
			here.append(ramp)
	var under: HolePiece = null
	for piece: HolePiece in here:
		var height: float = piece.floor_at(on_ground)
		if height <= place.y and (under == null or height > under.floor_at(on_ground)):
			under = piece
	return under


func _cell_at(place: Vector2) -> Vector2i:
	return Vector2i((place / _grid.tile_size).round())


func _note_cells(ramp: HoleRampPiece) -> void:
	var outline: PackedVector2Array = ramp.floor_over(ramp.cells[0])
	var reach := Rect2(outline[0], Vector2.ZERO)
	for corner: Vector2 in outline:
		reach = reach.expand(corner)
	var first: Vector2i = _cell_at(reach.position)
	var last: Vector2i = _cell_at(reach.end)
	for x: int in range(first.x, last.x + 1):
		for z: int in range(first.y, last.y + 1):
			var cell := Vector2i(x, z)
			if not _ramps_over.has(cell):
				_ramps_over[cell] = []
			_ramps_over[cell].append(ramp)


## Lets the ball go between [param ramp], the first or the last stretch of its ramp, and the
## tiles it meets there: from the higher of the two, or both ways when they are level.
func _join_tiles(ramp: HoleRampPiece) -> void:
	var join: PackedVector3Array = ramp.join()
	var from := Vector2(join[0].x, join[0].z)
	var to := Vector2(join[1].x, join[1].z)
	for x: int in range(ramp.end.cells.position.x, ramp.end.cells.end.x):
		for z: int in range(ramp.end.cells.position.y, ramp.end.cells.end.y):
			var edge: PackedVector2Array = _edge(Vector2i(x, z), ramp.end.side)
			# What the ramp covers of the edge, which is on the same line or far from it.
			var start: Vector2 = Geometry2D.get_closest_point_to_segment(edge[0], from, to)
			var end: Vector2 = Geometry2D.get_closest_point_to_segment(edge[1], from, to)
			var middle: Vector2 = (start + end) * 0.5
			var nearest: Vector2 = Geometry2D.get_closest_point_to_segment(middle, edge[0], edge[1])
			if start.distance_to(end) < _TOLERANCE or nearest.distance_to(middle) > _TOLERANCE:
				continue
			for tile: PlacedTile in _covering.get(Vector2i(x, z), []):
				if tile.layer != ramp.end.layer or tile.tile.kind == CourseTile.Kind.WATER:
					continue
				var rise: float = join[0].y - tile.floor_at(middle)
				if rise < _TOLERANCE:
					_next[tile].append(ramp)
				if rise > -_TOLERANCE:
					_next[ramp].append(tile)


func _find_next(tile: PlacedTile) -> Array[HolePiece]:
	var next: Array[HolePiece] = []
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
