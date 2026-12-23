@abstract class_name LevelChecks
## Says what is wrong with a level built from tiles, for the level editor's list of issues
## and for agents that write levels: a missing or extra tee or cup, tiles the tileset does
## not have, tiles on top of each other, a ramp that joins nothing, a cup the ball cannot get
## to and tiles cut off from the tee. It only reads the level and the tileset; it needs no scene.
##
## [codeblock]
## for issue: LevelIssue in LevelChecks.run(level, tileset):
##     print(issue.message, " ", issue.cells)
## [/codeblock]
##
## The ball gets from one tile to the next over the edge they share when both edges are at
## the same height, neither carries a wall and neither is closed by the tile's own blocks. A
## ramp tile is crossed only at its low and its high end. A flexible ramp takes the ball from
## the tiles at one of its ends to those at the other, wall or no wall: it opens the wall.

const _MESSAGES: Dictionary[StringName, String] = {
	LevelIssue.NO_TEE: "The level has no tee.",
	LevelIssue.SEVERAL_TEES: "The level has more than one tee.",
	LevelIssue.NO_CUP: "The level has no cup.",
	LevelIssue.SEVERAL_CUPS: "The level has more than one cup.",
	LevelIssue.UNKNOWN_TILE: "Some tiles are not in the tileset.",
	LevelIssue.OVERLAP: "Some tiles lie on top of each other.",
	LevelIssue.LOOSE_RAMP: "A ramp does not join a free side of tiles at both ends.",
	LevelIssue.CUP_UNREACHABLE: "The ball cannot get from the tee to the cup.",
	LevelIssue.CUT_OFF: "Some tiles cannot be reached from the tee.",
}


## Returns what is wrong with [param level], whose tiles come from [param tileset]: at most
## one issue of each kind, in the order LevelIssue lists the kinds. An empty list means the
## level can be played. A tile the tileset does not have is reported and then left out of
## the other checks. The cup and the tiles are only checked against the tee when the level
## has exactly one tee.
static func run(level: LevelData, tileset: CourseTileset) -> Array[LevelIssue]:
	var survey := _Survey.new(level, tileset)
	var tees: PackedInt32Array = survey.marked(CourseTile.Marker.TEE)
	var cups: PackedInt32Array = survey.marked(CourseTile.Marker.CUP)
	var issues: Array[LevelIssue] = []
	if tees.is_empty():
		issues.append(_issue(LevelIssue.NO_TEE, []))
	if tees.size() > 1:
		issues.append(_issue(LevelIssue.SEVERAL_TEES, survey.cells(tees)))
	if cups.is_empty():
		issues.append(_issue(LevelIssue.NO_CUP, []))
	if cups.size() > 1:
		issues.append(_issue(LevelIssue.SEVERAL_CUPS, survey.cells(cups)))
	if not survey.unknown.is_empty():
		issues.append(_issue(LevelIssue.UNKNOWN_TILE, survey.unknown))
	var overlapping: PackedInt32Array = survey.overlapping()
	if not overlapping.is_empty():
		issues.append(_issue(LevelIssue.OVERLAP, survey.cells(overlapping)))
	var loose: Array[Vector3i] = survey.loose_ramp_cells()
	if not loose.is_empty():
		issues.append(_issue(LevelIssue.LOOSE_RAMP, loose))
	if tees.size() != 1:
		return issues
	var cut_off: PackedInt32Array = survey.cut_off_from(tees[0])
	if cups.size() == 1 and cut_off.has(cups[0]):
		issues.append(_issue(LevelIssue.CUP_UNREACHABLE, survey.cells(cups)))
	if not cut_off.is_empty():
		issues.append(_issue(LevelIssue.CUT_OFF, survey.cells(cut_off)))
	return issues


## Returns the sides of [param cells] of [param layer] a flexible ramp can join, as GridSide
## flags: every cell holds a tile, the tiles along the side have a level edge there that
## nothing closes or buries, and nothing lies just across it.
static func ramp_sides(level: LevelData, tileset: CourseTileset, layer: int, cells: Rect2i) -> int:
	if not cells.has_area():
		return 0
	var survey := _Survey.new(level, tileset)
	var sides: int = 0
	for side: int in GridSide.SIDES:
		if survey.is_joined(LevelRampEnd.new(layer, cells, side)):
			sides |= side
	return sides


## Returns the smallest rectangle round the cells of [param area] that hold a tile on
## [param layer], or one with no area when none does.
static func tiles_within(
	level: LevelData, tileset: CourseTileset, layer: int, area: Rect2i
) -> Rect2i:
	var survey := _Survey.new(level, tileset)
	var found := Rect2i()
	for spot: Vector3i in survey.spots(area, layer):
		if not survey.is_covered(spot):
			continue
		var cell := Rect2i(spot.x, spot.y, 1, 1)
		found = found.merge(cell) if found.has_area() else cell
	return found


static func _issue(kind: StringName, cells: Array[Vector3i]) -> LevelIssue:
	return LevelIssue.new(kind, _MESSAGES[kind], cells)


## A level read once: the tiles the tileset knows, in order (by layer, then row, then
## column), and which of them cover each cell. The checks name a tile by its place in that
## order, so any list of tiles they give is already sorted.
class _Survey:
	extends RefCounted
	## The tiles the tileset does not have, in order: x and y are the cell, z the layer.
	var unknown: Array[Vector3i] = []

	var _tiles: Array[_PlacedTile] = []
	## The tiles that cover each cell, on any layer.
	var _columns: Dictionary[Vector2i, PackedInt32Array] = {}
	## The first tile to cover each cell of each layer (x, y, layer).
	var _covered: Dictionary[Vector3i, int] = {}
	var _overlapping: Dictionary[int, bool] = {}
	## The tiles a flexible ramp takes the ball to, by the tile it leaves.
	var _ramp_links: Dictionary[int, PackedInt32Array] = {}
	var _has_ramp_links: bool = false
	var _level: LevelData

	func _init(level: LevelData, tileset: CourseTileset) -> void:
		_level = level
		# How a tile is crossed is worked out once for each tile and turn.
		var outlines: Dictionary[String, _Outline] = {}
		for layer: int in level.layers.size():
			var cells: Array[Vector2i] = level.layers[layer].tiles.keys()
			cells.sort_custom(_is_before)
			for cell: Vector2i in cells:
				var placed: LevelTile = level.layers[layer].tiles[cell]
				var at := Vector3i(cell.x, cell.y, layer)
				var tile: CourseTile = tileset.find(placed.tile)
				if tile == null:
					unknown.append(at)
					continue
				var turns: int = posmod(placed.turns, GridSide.TURNS)
				var key: String = "%s:%d" % [tile.id, turns]
				if not outlines.has(key):
					outlines[key] = _Outline.new(tile, turns, tileset.grid.tile_size)
				# As the course builder does, a wall counts only on an edge that can carry one.
				var walls: int = placed.walls & tile.wall_sides_at(turns)
				_add(_PlacedTile.new(tile, at, walls, outlines[key]))

	## Returns the tiles that carry [param marker], in order.
	func marked(marker: CourseTile.Marker) -> PackedInt32Array:
		var found := PackedInt32Array()
		for index: int in _tiles.size():
			if _tiles[index].tile.marker == marker:
				found.append(index)
		return found

	## Returns the tiles that share a cell of a layer with another tile, in order.
	func overlapping() -> PackedInt32Array:
		var found := PackedInt32Array(_overlapping.keys())
		found.sort()
		return found

	## Returns the tiles the ball cannot get to from the tile [param start], in order.
	func cut_off_from(start: int) -> PackedInt32Array:
		var is_reached: Array[bool] = []
		is_reached.resize(_tiles.size())
		is_reached[start] = true
		var reached := PackedInt32Array([start])
		var next: int = 0
		while next < reached.size():
			for index: int in _joined_to(reached[next]):
				if not is_reached[index]:
					is_reached[index] = true
					reached.append(index)
			next += 1
		var cut_off := PackedInt32Array()
		for index: int in _tiles.size():
			if not is_reached[index]:
				cut_off.append(index)
		return cut_off

	## Returns where [param tiles] are placed: x and y are a tile's cell, z its layer.
	func cells(tiles: PackedInt32Array) -> Array[Vector3i]:
		var places: Array[Vector3i] = []
		for index: int in tiles:
			places.append(_tiles[index].at)
		return places

	## Returns the tiles' cells at the ends of the ramps that do not join a free side of
	## tiles at both ends: x and y are a cell, z its layer.
	func loose_ramp_cells() -> Array[Vector3i]:
		var cells: Array[Vector3i] = []
		for ramp: LevelRamp in _level.ramps:
			if is_joined(ramp.from) and is_joined(ramp.to):
				continue
			for end: LevelRampEnd in [ramp.from, ramp.to]:
				for spot: Vector3i in spots(end.cells, end.layer):
					if not cells.has(spot):
						cells.append(spot)
		cells.sort_custom(
			func(first: Vector3i, second: Vector3i) -> bool:
				if first.z != second.z:
					return first.z < second.z
				return _is_before(Vector2i(first.x, first.y), Vector2i(second.x, second.y))
		)
		return cells

	## Whether [param end] is a side a ramp can join: its cells all hold tiles, the tiles
	## along the side have a level edge there that their own blocks leave open and that
	## nothing buries, and nothing lies just beyond: no tile of the layer, and no higher
	## tile whose ground would fill the ramp's start. A border wall does not count: the
	## ramp opens it.
	func is_joined(end: LevelRampEnd) -> bool:
		for spot: Vector3i in spots(end.cells, end.layer):
			if not _covered.has(spot):
				return false
		for spot: Vector3i in spots(end.side_cells(), end.layer):
			var tile: _PlacedTile = _tiles[_covered[spot]]
			var cell := Vector2i(spot.x, spot.y)
			var edge := Vector3i(cell.x - tile.at.x, cell.y - tile.at.y, end.side)
			if tile.outline.edges.get(edge, _PlacedTile.NO_WAY) != 0 or _is_buried(tile, cell):
				return false
		for spot: Vector3i in spots(end.cells_beyond(), end.layer):
			if _covered.has(spot) or _is_under_ground(Vector2i(spot.x, spot.y), end.layer):
				return false
		return true

	## Whether a tile covers [param spot]: x and y are a cell, z its layer.
	func is_covered(spot: Vector3i) -> bool:
		return _covered.has(spot)

	## The cells of [param area] on [param layer]: x and y are a cell, z the layer.
	func spots(area: Rect2i, layer: int) -> Array[Vector3i]:
		var spots: Array[Vector3i] = []
		for y: int in range(area.position.y, area.end.y):
			for x: int in range(area.position.x, area.end.x):
				spots.append(Vector3i(x, y, layer))
		return spots

	## The tiles a flexible ramp takes the ball to from the tile [param index].
	func _ramped_to(index: int) -> PackedInt32Array:
		# Worked out once for the whole level: the search asks for every tile it visits.
		if not _has_ramp_links:
			_has_ramp_links = true
			for ramp: LevelRamp in _level.ramps:
				if is_joined(ramp.from) and is_joined(ramp.to):
					_link(ramp.from, ramp.to)
					_link(ramp.to, ramp.from)
		return _ramp_links.get(index, PackedInt32Array())

	## Takes the ball from the tiles along the side of [param from] to those along the
	## side of [param to].
	func _link(from: LevelRampEnd, to: LevelRampEnd) -> void:
		var there := PackedInt32Array()
		for spot: Vector3i in spots(to.side_cells(), to.layer):
			if not there.has(_covered[spot]):
				there.append(_covered[spot])
		for spot: Vector3i in spots(from.side_cells(), from.layer):
			var links: PackedInt32Array = _ramp_links.get(_covered[spot], PackedInt32Array())
			links.append_array(there)
			_ramp_links[_covered[spot]] = links

	func _add(tile: _PlacedTile) -> void:
		var index: int = _tiles.size()
		_tiles.append(tile)
		for step: Vector2i in tile.outline.cells:
			var cell: Vector2i = tile.cell() + step
			var spot := Vector3i(cell.x, cell.y, tile.at.z)
			if _covered.has(spot):
				_overlapping[_covered[spot]] = true
				_overlapping[index] = true
			else:
				_covered[spot] = index
			var column: PackedInt32Array = _columns.get(cell, PackedInt32Array())
			column.append(index)
			_columns[cell] = column

	## The tiles the ball can roll onto from the tile [param index]. A tile may be listed
	## more than once.
	func _joined_to(index: int) -> PackedInt32Array:
		var from: _PlacedTile = _tiles[index]
		var joined: PackedInt32Array = _ramped_to(index)
		for edge: Vector3i in from.outline.edges:
			var side: int = edge.z
			var cell: Vector2i = from.cell() + Vector2i(edge.x, edge.y)
			var height: int = from.edge_height(cell, side)
			if height == _PlacedTile.NO_WAY or _is_buried(from, cell):
				continue
			var beyond: Vector2i = cell + GridSide.offset(side)
			var neighbours: PackedInt32Array = _columns.get(beyond, PackedInt32Array())
			for other: int in neighbours:
				var is_joined: bool = (
					_tiles[other].edge_height(beyond, GridSide.opposite(side)) == height
					and not _is_buried(_tiles[other], beyond)
				)
				if is_joined:
					joined.append(other)
		return joined

	## Whether [param tile] lies under a tile of a higher layer at [param cell], where the
	## ground is solid: the course is filled from the higher tile down, so no ball rolls
	## there.
	func _is_buried(tile: _PlacedTile, cell: Vector2i) -> bool:
		return _is_under_ground(cell, tile.at.z)

	## Whether [param cell] holds a tile above [param layer] with solid ground under it.
	func _is_under_ground(cell: Vector2i, layer: int) -> bool:
		if not _level.has_ground(cell):
			return false
		var column: PackedInt32Array = _columns.get(cell, PackedInt32Array())
		for other: int in column:
			if _tiles[other].at.z > layer:
				return true
		return false

	## Row by row, then column by column.
	func _is_before(first: Vector2i, second: Vector2i) -> bool:
		return first.y < second.y or (first.y == second.y and first.x < second.x)


## One tile of the tileset where the level puts it.
class _PlacedTile:
	extends RefCounted
	## What edge_height answers for an edge the ball cannot cross.
	const NO_WAY: int = -1

	var tile: CourseTile
	## Where it is placed: x and y are its cell, z its layer.
	var at: Vector3i
	## The sides of the world whose edge carries a wall.
	var walls: int
	var outline: _Outline

	func _init(
		course_tile: CourseTile, place: Vector3i, walled_sides: int, tile_outline: _Outline
	) -> void:
		tile = course_tile
		at = place
		walls = walled_sides
		outline = tile_outline

	## Returns the cell the tile is placed on.
	func cell() -> Vector2i:
		return Vector2i(at.x, at.y)

	## Returns the height, in height steps, of the edge of [param covered_cell] on [param side]
	## of the world, or [constant NO_WAY] when the ball cannot cross it: it carries a wall,
	## the tile closes it, or the tile has no such edge.
	func edge_height(covered_cell: Vector2i, side: int) -> int:
		var edge := Vector3i(covered_cell.x - at.x, covered_cell.y - at.y, side)
		if walls & side != 0 or not outline.edges.has(edge):
			return NO_WAY
		return at.z + outline.edges[edge]


## How a tile turned one way can be crossed: the cells it covers and the edges it leaves
## open. The same for every place the level puts that tile with that turn.
class _Outline:
	extends RefCounted
	## How far inside an edge it is tested against the tile's blocks, in metres.
	const _EDGE_INSET: float = 0.004
	## How many points along an edge are tested.
	const _EDGE_SAMPLES: int = 9
	const _CLOSED: int = -1

	## The cells the tile covers, as steps on the grid from the cell it is placed on.
	var cells: Array[Vector2i] = []
	## The edges the ball can cross, and how many height steps each is above the tile's
	## layer. An edge is x and y for a covered cell, as a step from the cell the tile is
	## placed on, and z for a side of the world.
	var edges: Dictionary[Vector3i, int] = {}

	func _init(tile: CourseTile, turns: int, tile_size: float) -> void:
		for along: int in tile.size.x:
			for across: int in tile.size.y:
				var own_cell := Vector2i(along, across)
				var cell: Vector2i = GridSide.rotated_cell(own_cell, turns)
				cells.append(cell)
				for own_side: int in GridSide.SIDES:
					var rise: int = _edge_rise(tile, own_cell, own_side)
					if rise == _CLOSED or _is_blocked(tile, own_cell, own_side, tile_size):
						continue
					edges[Vector3i(cell.x, cell.y, GridSide.rotated(own_side, turns))] = rise

	## How far above the tile's layer the edge of [param own_cell] on [param own_side] is,
	## before the tile is turned, or [constant _CLOSED]. A ramp is open only at its two ends:
	## low at the west, high at the east.
	func _edge_rise(tile: CourseTile, own_cell: Vector2i, own_side: int) -> int:
		if tile.rise == 0:
			return 0
		if own_side == GridSide.WEST and own_cell.x == 0:
			return 0
		if own_side == GridSide.EAST and own_cell.x == tile.size.x - 1:
			return tile.rise
		return _CLOSED

	## Whether the tile's own blocks cover the whole edge of [param own_cell] on
	## [param own_side], before the tile is turned: every point tested just inside the edge
	## lies in a block.
	func _is_blocked(tile: CourseTile, own_cell: Vector2i, own_side: int, tile_size: float) -> bool:
		if tile.blocks.is_empty():
			return false
		var reach: float = tile_size * 0.5 - _EDGE_INSET
		var outward := Vector2(GridSide.offset(own_side))
		var along := Vector2(-outward.y, outward.x)
		var middle: Vector2 = Vector2(own_cell) * tile_size + outward * reach
		for sample: int in _EDGE_SAMPLES:
			var place: float = lerpf(-reach, reach, float(sample) / (_EDGE_SAMPLES - 1))
			if not _is_in_a_block(tile, middle + along * place):
				return false
		return true

	func _is_in_a_block(tile: CourseTile, point: Vector2) -> bool:
		for block: PackedVector2Array in tile.blocks:
			if Geometry2D.is_point_in_polygon(point, block):
				return true
		return false
