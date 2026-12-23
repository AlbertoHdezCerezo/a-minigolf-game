class_name OcclusionGrid
extends RefCounted
## What stands on each cell of a square grid, and whether any of it is in the way of a
## straight line of sight. It answers what rays against physics shapes answer, from what
## the grid knows: a line is walked cell by cell, and on each cell it is checked against
## the blocks standing there.
##
## A block is one cell of a piece (a tile, say): the height of its top at each corner of
## the cell, so a slope is a slope, and the height of its underside at each corner. A cell
## can hold several blocks, one above another. A rim is a part of the ground where a piece
## stands higher than its top: a wall on it.
##
## [codeblock]
## var grid := OcclusionGrid.new(0.25)
## grid.add(Vector2i(1, 0), tops, bottoms, 7)   # a deck, piece 7
## grid.add_rim(Rect2(0.375, -0.125, 0.03, 0.25), 0.03, 7)   # a wall along its west side
## grid.hides(ball, towards_camera, ball_top)  # true when the deck is in the way
## [/codeblock]
##
## A rim is a kerb where the floor it stands on is no higher than the height asked about:
## it is the low wall beside what is looked at, and never in the way, whichever piece
## carries it.
##
## The grid is flat on the ground (x, z) with heights along y. Cell (0, 0) is centred on
## the origin.

## The piece of no block.
const NO_PIECE: int = -1
## How far over its block a point may be and still stand on it: a rolling ball sinks into
## nothing, but numbers are not exact.
const STANDING_SLACK: float = 0.005
# The corners of a cell, in the order the heights of a block are given: x and z from low
# to high, going round.
const _CORNERS: Array[Vector2] = [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
# A line that crosses this many cells past the grid has left it.
const _MARGIN: int = 4
# The whole of a cell, as a part of it.
const _WHOLE: Rect2 = Rect2(0.0, 0.0, 1.0, 1.0)

## The side of a cell.
var cell_size: float

var _blocks: Dictionary[Vector2i, Array] = {}
var _highest: float = -INF
var _tallest_rim: float = 0.0
var _reach: Rect2i


func _init(size: float) -> void:
	cell_size = size


## Puts a block on [param cell]: [param tops] and [param bottoms] are its heights at the
## cell's four corners, (low x, low z), (high x, low z), (high x, high z), (low x, high z).
## [param piece] names what it is part of.
func add(cell: Vector2i, tops: PackedFloat32Array, bottoms: PackedFloat32Array, piece: int) -> void:
	var block := _Block.new()
	block.tops = tops
	block.bottoms = bottoms
	block.piece = piece
	if not _blocks.has(cell):
		_blocks[cell] = []
	_blocks[cell].append(block)
	for top: float in tops:
		_highest = maxf(_highest, top)
	if _blocks.size() == 1:
		_reach = Rect2i(cell, Vector2i.ONE)
	else:
		_reach = _reach.expand(cell).expand(cell + Vector2i.ONE)


## Puts a rim on the blocks of [param piece]: over [param area] of the ground (x, z), they
## stand [param height] higher than their tops. Add the blocks first. The rims of one block
## are all as high: the highest given.
func add_rim(area: Rect2, height: float, piece: int) -> void:
	var first: Vector2i = cell_at(Vector3(area.position.x, 0.0, area.position.y))
	var last: Vector2i = cell_at(Vector3(area.end.x, 0.0, area.end.y))
	for x: int in range(first.x, last.x + 1):
		for z: int in range(first.y, last.y + 1):
			var cell := Vector2i(x, z)
			var corner: Vector2 = (Vector2(cell) - Vector2.ONE * 0.5) * cell_size
			var part: Rect2 = (
				Rect2((area.position - corner) / cell_size, area.size / cell_size)
				. intersection(_WHOLE)
			)
			if not part.has_area():
				continue
			for block: _Block in _blocks.get(cell, []):
				if block.piece == piece:
					block.rims.append(part)
					block.rim = maxf(block.rim, height)
					_tallest_rim = maxf(_tallest_rim, height)


## The cell [param point] is over.
func cell_at(point: Vector3) -> Vector2i:
	return Vector2i(roundi(point.x / cell_size), roundi(point.z / cell_size))


## The piece [param point] stands on: the one with the highest top under it on its cell,
## or [constant NO_PIECE].
func piece_under(point: Vector3) -> int:
	var block: _Block = _block_under(point)
	return block.piece if block != null else NO_PIECE


## Whether a block is in the way of the straight line from [param from] in the direction
## [param towards], where the line is higher than [param above]. Blocks of [param own_piece]
## are left out: what something stands on is not in its way.
func hides(from: Vector3, towards: Vector3, above: float, own_piece: int = NO_PIECE) -> bool:
	if _blocks.is_empty():
		return false
	var along := Vector2(towards.x, towards.z)
	var run: float = along.length()
	var cell: Vector2i = cell_at(from)
	if run < 0.0001:
		# Straight up, or down: the line never leaves its cell.
		var reach: float = absf(_highest + _tallest_rim - from.y) + 1.0
		var end: Vector3 = from + Vector3.UP * signf(towards.y) * reach
		return _is_cut(cell, from, end, above, own_piece)
	along /= run
	var climb: float = towards.y / run
	var step := Vector2i(roundi(signf(along.x)), roundi(signf(along.y)))
	# How far along the ground the line is when it crosses into the next cell, each way.
	var next := Vector2(INF, INF)
	var stride := Vector2(INF, INF)
	if not is_zero_approx(along.x):
		next.x = ((cell.x + 0.5 * step.x) * cell_size - from.x) / along.x
		stride.x = cell_size / absf(along.x)
	if not is_zero_approx(along.y):
		next.y = ((cell.y + 0.5 * step.y) * cell_size - from.z) / along.y
		stride.y = cell_size / absf(along.y)
	var gone: float = 0.0
	for crossed: int in _cells_to_cross(cell):
		var leaving: float = minf(next.x, next.y)
		var enters: Vector3 = _along(from, along, climb, gone)
		var leaves: Vector3 = _along(from, along, climb, leaving)
		if _is_cut(cell, enters, leaves, above, own_piece):
			return true
		if climb > 0.0 and leaves.y > _highest + _tallest_rim:
			return false  # nothing stands this high
		if next.x < next.y:
			cell.x += step.x
			next.x += stride.x
		else:
			cell.y += step.y
			next.y += stride.y
		gone = leaving
	return false


# The most cells a line from [param cell] crosses before it has left the grid behind: the
# way to the grid, and across it.
func _cells_to_cross(cell: Vector2i) -> int:
	var nearest: Vector2i = cell.clamp(_reach.position, _reach.end)
	var away: Vector2i = (cell - nearest).abs()
	return away.x + away.y + _reach.size.x + _reach.size.y + _MARGIN


# The point of the line [param distance] along the ground from where it starts.
func _along(from: Vector3, along: Vector2, climb: float, distance: float) -> Vector3:
	return Vector3(
		from.x + along.x * distance, from.y + climb * distance, from.z + along.y * distance
	)


# Whether a block on [param cell] cuts the line between [param enters] and [param leaves],
# the two points where it crosses the cell, at a height over [param above].
func _is_cut(
	cell: Vector2i, enters: Vector3, leaves: Vector3, above: float, own_piece: int
) -> bool:
	if not _blocks.has(cell):
		return false
	var first: Vector2 = _in_cell(enters, cell)
	var last: Vector2 = _in_cell(leaves, cell)
	var heights := Vector2(enters.y, leaves.y)
	for block: _Block in _blocks[cell]:
		if block.piece == own_piece and own_piece != NO_PIECE:
			continue
		if _cuts(block, _WHOLE, 0.0, first, last, heights, above):
			return true
		for rim: Rect2 in block.rims:
			if _cuts(block, rim, block.rim, first, last, heights, above):
				return true
	return false


# Whether [param block], [param raised] over [param part] of its cell, cuts a line at a
# height over [param above]. The line crosses the cell from [param first] to [param last],
# and [param heights] are its heights there.
func _cuts(
	block: _Block,
	part: Rect2,
	raised: float,
	first: Vector2,
	last: Vector2,
	heights: Vector2,
	above: float
) -> bool:
	# The stretch of the line over the part, as shares of its way across the cell.
	var from: float = 0.0
	var to: float = 1.0
	for axis: int in 2:
		var way: float = last[axis] - first[axis]
		if is_zero_approx(way):
			if first[axis] < part.position[axis] or first[axis] > part.end[axis]:
				return false
			continue
		var low: float = (part.position[axis] - first[axis]) / way
		var high: float = (part.end[axis] - first[axis]) / way
		from = maxf(from, minf(low, high))
		to = minf(to, maxf(low, high))
	if from > to:
		return false
	var enters: Vector2 = first.lerp(last, from)
	var leaves: Vector2 = first.lerp(last, to)
	var top_first: float = block.top_at(enters)
	var top_last: float = block.top_at(leaves)
	if raised > 0.0 and minf(top_first, top_last) <= above:
		return false  # a kerb of the floor that is looked at
	var enters_at: float = lerpf(heights.x, heights.y, from)
	var leaves_at: float = lerpf(heights.x, heights.y, to)
	# The stretch of the line inside the block: under its top and over its underside. Both
	# are taken as straight between the two ends, which they are but for a twisted floor.
	var inside := Vector2(0.0, 1.0)
	inside = _where_not_over(inside, enters_at - top_first - raised, leaves_at - top_last - raised)
	inside = _where_not_over(
		inside, block.bottom_at(enters) - enters_at, block.bottom_at(leaves) - leaves_at
	)
	if inside.x > inside.y:
		return false
	var highest: float = maxf(
		lerpf(enters_at, leaves_at, inside.x), lerpf(enters_at, leaves_at, inside.y)
	)
	return highest > above


# The part of [param stretch], two shares of a way, where a number that goes evenly from
# [param first] at share 0 to [param last] at share 1 is not over zero. Its x is over its y
# when there is none.
func _where_not_over(stretch: Vector2, first: float, last: float) -> Vector2:
	if first <= 0.0 and last <= 0.0:
		return stretch
	if first > 0.0 and last > 0.0:
		return Vector2(1.0, 0.0)
	var crossing: float = first / (first - last)
	if first > 0.0:
		return Vector2(maxf(stretch.x, crossing), stretch.y)
	return Vector2(stretch.x, minf(stretch.y, crossing))


# Where [param point] is in [param cell], from 0 to 1 along x and along z.
func _in_cell(point: Vector3, cell: Vector2i) -> Vector2:
	var place: Vector2 = Vector2(point.x, point.z) / cell_size - Vector2(cell) + Vector2.ONE * 0.5
	return place.clamp(Vector2.ZERO, Vector2.ONE)


func _block_under(point: Vector3) -> _Block:
	var cell: Vector2i = cell_at(point)
	if not _blocks.has(cell):
		return null
	var place: Vector2 = _in_cell(point, cell)
	var found: _Block = null
	var found_top: float = -INF
	for block: _Block in _blocks[cell]:
		var top: float = block.top_at(place)
		if top <= point.y + STANDING_SLACK and top > found_top:
			found = block
			found_top = top
	return found


## One cell of a piece.
class _Block:
	extends RefCounted
	var tops: PackedFloat32Array
	var bottoms: PackedFloat32Array
	var piece: int
	## The parts of the cell where the block stands higher, each from (0, 0) to (1, 1), and
	## how much higher.
	var rims: Array[Rect2] = []
	var rim: float = 0.0

	func top_at(place: Vector2) -> float:
		return _between(tops, place)

	func bottom_at(place: Vector2) -> float:
		return _between(bottoms, place)

	# The height at [param place] of a surface given by its heights at the four corners.
	func _between(heights: PackedFloat32Array, place: Vector2) -> float:
		return lerpf(
			lerpf(heights[0], heights[1], place.x), lerpf(heights[3], heights[2], place.x), place.y
		)
