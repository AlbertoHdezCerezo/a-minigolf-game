class_name HoleRampBaker
extends RefCounted
## Makes the flexible ramps of a hole for TileHoleBuilder: each is a strip swept along its
## HoleRampShape, a floor with ground under it and a wall along each edge, made in stretches,
## one HoleRampPiece each. It also says what changes in the tiles a ramp joins: where their
## border wall opens, as wide as the ramp is between its own walls, and where their floor needs
## a corner. TILE-14.
##
## [codeblock]
## var ramps := HoleRampBaker.new(hole, grid, bottom)
## ramps.add_ground(ramps.pieces[0], mesher, &"floor", &"ground", &"underside")
## [/codeblock]
##
## Where a ramp meets tiles, both floors have the same corners, so the ball rolls over the
## join as over any other. A ramp's ground goes down as that of a tile would on the cell under
## its middle line.
##
## A ramp is expected to join free, level sides, and to be no wider than either: this is not
## checked here. Tiles beside those it joins keep their walls, and a step stays a step.

## Two places on the ground closer than this are one, in metres.
const _SNAP: float = 0.0001

## The stretches of every ramp, each ramp's in order from its start.
var pieces: Array[HoleRampPiece] = []

var _hole: HoleData
var _grid: CourseGridData
var _bottom: float
var _grounds: Dictionary[HoleRampShape, _Strip] = {}
## The left wall and the right wall of each ramp.
var _walls: Dictionary[HoleRampShape, Array] = {}
## Where the ramps join tiles.
var _mouths: Array[_Mouth] = []


## Takes the ramps of [param hole], whose solid ground goes down to the height
## [param bottom].
func _init(hole: HoleData, grid: CourseGridData, bottom: float) -> void:
	_hole = hole
	_grid = grid
	_bottom = bottom
	for ramp: HoleRamp in hole.ramps:
		var shape := HoleRampShape.new(ramp, grid)
		for section: int in HoleRampShape.SEGMENTS:
			pieces.append(HoleRampPiece.new(ramp, shape, section, grid.tile_size))
		_grounds[shape] = _ground(shape)
		_walls[shape] = [
			_wall(shape.lefts, _inside(shape.lefts, shape.rights)),
			_wall(_inside(shape.rights, shape.lefts), shape.rights),
		]
		_mouths.append(_Mouth.new(ramp.from, grid, shape.lefts[0], shape.rights[0]))
		_mouths.append(_Mouth.new(ramp.to, grid, shape.rights[-1], shape.lefts[-1]))


## Returns the places strictly between [param from] and [param to], two corners of
## [param cell] on [param layer] (x, z), where the edge of a ramp's floor lands: in the order
## they come.
func landings(layer: int, cell: Vector2i, from: Vector2, to: Vector2) -> Array[Vector2]:
	var places: Array[Vector2] = []
	for mouth: _Mouth in _mouths:
		if mouth.layer != layer or not mouth.cells.has_point(cell):
			continue
		for landing: Vector2 in mouth.landings:
			var nearest: Vector2 = Geometry2D.get_closest_point_to_segment(landing, from, to)
			var is_known: bool = ([from, to] + places).any(
				func(place: Vector2) -> bool: return place.distance_to(landing) < _SNAP
			)
			if nearest.distance_to(landing) < _SNAP and not is_known:
				places.append(landing)
	places.sort_custom(
		func(first: Vector2, second: Vector2) -> bool:
			return first.distance_squared_to(from) < second.distance_squared_to(from)
	)
	return places


## Returns what ramps cut out of the border walls of a tile that covers [param cells] on
## [param layer], as outlines on the ground of the world (x, z).
func openings(layer: int, cells: Array[Vector2i]) -> Array[PackedVector2Array]:
	var result: Array[PackedVector2Array] = []
	for mouth: _Mouth in _mouths:
		if mouth.layer == layer and cells.any(mouth.cells.has_point):
			result.append(mouth.opening)
	return result


## Adds the floor of [param piece] and the ground under it to [param mesher], tagged as
## PrismMesher.add_prism does.
func add_ground(
	piece: HoleRampPiece,
	mesher: PrismMesher,
	top_tag: StringName,
	side_tag: StringName,
	bottom_tag: StringName
) -> void:
	_grounds[piece.shape].add_to(mesher, piece.section, top_tag, side_tag, bottom_tag)


## Adds the two walls of [param piece] to [param mesher]. They stand on its floor, inside its
## edges.
func add_walls(
	piece: HoleRampPiece, mesher: PrismMesher, tag: StringName, bottom_tag: StringName
) -> void:
	for strip: _Strip in _walls[piece.shape]:
		strip.add_to(mesher, piece.section, tag, tag, bottom_tag)
		piece.walls.append(strip.outline(piece.section))


## The floor of a ramp, down to the bottom of its ground.
func _ground(shape: HoleRampShape) -> _Strip:
	var last: int = shape.centres.size() - 1
	var bottoms: PackedFloat64Array = _lowest(shape.lefts, shape.rights)
	for section: int in last + 1:
		var centre: Vector3 = shape.centres[section]
		# The two ends lie on the line between two cells: the ground is that of the cell
		# the ramp is over, not of the tile it joins.
		var inside: Vector3 = shape.centres[clampi(section, 1, last - 1)]
		var over: Vector3 = centre.move_toward(inside, _SNAP * 10.0)
		var cell := Vector2i((Vector2(over.x, over.z) / _grid.tile_size).round())
		if _hole.has_ground(cell):
			bottoms[section] = _bottom
		else:
			bottoms[section] -= _grid.height_step
	var strip := _Strip.new(shape.lefts, shape.rights, bottoms)
	strip.first_corners = _cell_corners_between(shape.lefts[0], shape.rights[0])
	strip.last_corners = _cell_corners_between(shape.lefts[last], shape.rights[last])
	return strip


## The points of the floor a wall's thickness in from [param edge], towards [param other].
func _inside(edge: PackedVector3Array, other: PackedVector3Array) -> PackedVector3Array:
	var inside := PackedVector3Array()
	for section: int in edge.size():
		inside.append(edge[section].move_toward(other[section], _grid.wall_thickness))
	return inside


## The wall that stands on the floor between [param lefts] and [param rights].
func _wall(lefts: PackedVector3Array, rights: PackedVector3Array) -> _Strip:
	var up := Transform3D(Basis.IDENTITY, Vector3.UP * _grid.wall_height)
	return _Strip.new(up * lefts, up * rights, _lowest(lefts, rights))


## The height of the lower end of each section between two edges: on the inside of a tight bend
## the floor leans.
func _lowest(lefts: PackedVector3Array, rights: PackedVector3Array) -> PackedFloat64Array:
	var heights := PackedFloat64Array()
	for section: int in lefts.size():
		heights.append(minf(lefts[section].y, rights[section].y))
	return heights


## The corners of the grid's cells strictly between [param from] and [param to], the two
## ends of a line along one side of some tiles, in the order they come.
func _cell_corners_between(from: Vector3, to: Vector3) -> PackedVector3Array:
	var is_along_x: bool = absf(to.x - from.x) > absf(to.z - from.z)
	# In cells, counted from the corner of cell 0.
	var first: float = (from.x if is_along_x else from.z) / _grid.tile_size + 0.5
	var last: float = (to.x if is_along_x else to.z) / _grid.tile_size + 0.5
	var snap: float = _SNAP / _grid.tile_size
	var corners := PackedVector3Array()
	for corner: int in range(ceili(minf(first, last) + snap), floori(maxf(first, last) - snap) + 1):
		corners.append(from.lerp(to, (corner - first) / (last - first)))
	if last < first:
		corners.reverse()
	return corners


## Where a ramp joins a side of tiles.
class _Mouth:
	extends RefCounted
	## How far past the wall the opening reaches, so no sliver of it is left.
	const SLACK: float = 0.001

	var layer: int
	## The tiles.
	var cells: Rect2i
	## What is cut out of their walls, on the ground of the world (x, z): as wide as the
	## ramp is between its own walls, and as deep as a wall.
	var opening: PackedVector2Array
	## Where the two edges of the ramp's floor land on the side, on the ground of the world.
	var landings: PackedVector2Array

	## The ramp's edges leave the side at [param left] and [param right], as seen from the
	## tiles.
	func _init(end: HoleRampEnd, grid: CourseGridData, left: Vector3, right: Vector3) -> void:
		layer = end.layer
		cells = end.cells
		var first := Vector2(left.x, left.z)
		var second := Vector2(right.x, right.z)
		landings = PackedVector2Array([first, second])
		first = first.move_toward(second, grid.wall_thickness)
		second = second.move_toward(landings[0], grid.wall_thickness)
		var inward: Vector2 = -end.outward() * (grid.wall_thickness + SLACK)
		var outward: Vector2 = end.outward() * SLACK
		opening = PackedVector2Array(
			[first + inward, second + inward, second + outward, first + outward]
		)


## A band that bends, section by section: a top between two edges, a standing face down from
## each edge and across each end, and a bottom.
class _Strip:
	extends RefCounted
	## More corners of the first section, between its two ends, from left to right.
	var first_corners := PackedVector3Array()
	## The same for the last section.
	var last_corners := PackedVector3Array()
	var _lefts: PackedVector3Array
	var _rights: PackedVector3Array
	var _bottoms: PackedFloat64Array

	## Each section goes down to the height [param bottoms] says.
	func _init(
		lefts: PackedVector3Array, rights: PackedVector3Array, bottoms: PackedFloat64Array
	) -> void:
		_lefts = lefts
		_rights = rights
		_bottoms = bottoms

	## Adds the piece from [param section] to the next one.
	func add_to(
		mesher: PrismMesher,
		section: int,
		top_tag: StringName,
		side_tag: StringName,
		bottom_tag: StringName
	) -> void:
		var last: int = _lefts.size() - 1
		var next: int = section + 1
		var row := PackedVector3Array([_lefts[section]])
		var next_row := PackedVector3Array([_lefts[next]])
		if section == 0:
			row.append_array(first_corners)
			_add_face(mesher, side_tag, _rights, 0, _lefts, 0)
		if next == last:
			next_row.append_array(last_corners)
			_add_face(mesher, side_tag, _lefts, last, _rights, last)
		row.append(_rights[section])
		next_row.append(_rights[next])
		_add_piece(mesher, top_tag, row, next_row, Vector3.UP)
		_add_piece(
			mesher,
			bottom_tag,
			[_low(_lefts, section), _low(_rights, section)],
			[_low(_lefts, next), _low(_rights, next)],
			Vector3.DOWN
		)
		_add_face(mesher, side_tag, _lefts, section, _lefts, next)
		_add_face(mesher, side_tag, _rights, next, _rights, section)

	## The outline of that piece on the ground (x, z).
	func outline(section: int) -> PackedVector2Array:
		var corners := PackedVector2Array()
		for edge: PackedVector3Array in [_lefts, _rights]:
			for index: int in [section, section + 1]:
				corners.append(Vector2(edge[index].x, edge[index].z))
		return HolePiece.outline_round(corners)

	## A flat piece between two rows of points, both from left to right: every stretch of a
	## row is the edge of one triangle.
	func _add_piece(
		mesher: PrismMesher,
		tag: StringName,
		row: PackedVector3Array,
		next_row: PackedVector3Array,
		outward: Vector3
	) -> void:
		for index: int in row.size() - 1:
			mesher.add_triangle(tag, row[index], row[index + 1], next_row[0], outward)
		for index: int in next_row.size() - 1:
			mesher.add_triangle(tag, next_row[index], next_row[index + 1], row[-1], outward)

	## A standing face from a section of one edge to a section of another, seen from the left
	## of the way it runs.
	func _add_face(
		mesher: PrismMesher,
		tag: StringName,
		from_edge: PackedVector3Array,
		from: int,
		to_edge: PackedVector3Array,
		to: int
	) -> void:
		var start: Vector3 = from_edge[from]
		var end: Vector3 = to_edge[to]
		mesher.add_side(
			Vector2(start.x, start.z),
			Vector2(end.x, end.z),
			Vector2(_bottoms[from], start.y),
			Vector2(_bottoms[to], end.y),
			tag
		)

	func _low(edge: PackedVector3Array, section: int) -> Vector3:
		return Vector3(edge[section].x, _bottoms[section], edge[section].z)
