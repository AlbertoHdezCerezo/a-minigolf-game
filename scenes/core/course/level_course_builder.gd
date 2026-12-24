class_name LevelCourseBuilder
extends RefCounted
## Bakes a level built from tiles into the course the game plays: the floors of its tiles,
## the ground generated under them, its border walls, its flexible ramps, the cup's pocket,
## its water, the tee and the cup.
## One mesh and one collision shape per kind of surface, whatever the size of the level, so a
## surface has no seam for the ball to catch on and the hole is a handful of draw calls.
##
## [codeblock]
## var course: Course = LevelCourseBuilder.new(tileset).build(level)
## [/codeblock]
##
## The ground is not part of a tile: every covered cell gets a block from its floor down to
## the level's ground depth, or a slab one step thick where the level leaves the ground out,
## and nothing is drawn between two blocks that touch. Walls are built the same way, from
## pieces that never overlap: a strip along each walled edge, a square in each corner a
## walled edge reaches, a post in each corner where the walls of two neighbours would meet
## only at a point, and the tile's own blocks cut clear of them all. So a wall that turns a
## corner has no gap, whichever tiles carry it. A tile the tileset does not know is left out:
## the level's checks report it.
##
## A water tile has no floor: its cell gets the ground alone, up to the height of the water,
## and LevelWaterBuilder makes the water of each layer from its cells.
##
## A flexible ramp is a strip swept along its RampShape: a floor with ground under it and a
## wall along each edge. Where it joins a side of tiles, their border wall is opened as wide
## as the ramp is between its own walls.

## How far below the lowest floor the ball counts as lost.
const OUT_OF_BOUNDS_MARGIN: float = 0.25
## The sides of the cup's rim: a multiple of four, so a point of the rim faces each edge of
## the tile.
const CUP_SEGMENTS: int = _CUP_SEGMENTS_PER_SIDE * GridSide.TURNS
const FLOOR_MATERIAL: Material = preload("res://scenes/core/course/floor.tres")
const GROUND_MATERIAL: Material = preload("res://scenes/core/course/ground.tres")
const WALLS_MATERIAL: Material = preload("res://scenes/core/course/walls.tres")
const CUP_MATERIAL: Material = preload("res://scenes/core/cup/cup.tres")
const WALLS_PHYSICS: PhysicsMaterial = preload("res://scenes/core/course/walls_physics.tres")
const TEE_SCENE: PackedScene = preload("res://scenes/core/tee/tee.tscn")
const CUP_SCENE: PackedScene = preload("res://scenes/core/cup/cup.tscn")

const _CUP_SEGMENTS_PER_SIDE: int = 8
const _FLOOR: StringName = &"floor"
const _GROUND: StringName = &"ground"
const _CUP: StringName = &"cup"
const _WALLS: StringName = &"walls"
## The tops of the cells of water: part of no surface, kept for the bounds.
const _WATER: StringName = &"water"
## Two places on the ground closer than this are one, in metres.
const _JOIN_SNAP: float = 0.0001
## The corners of a cell from its middle, in half cells, in the order the occlusion grid
## takes their heights.
const _CELL_CORNERS: Array[Vector2] = [
	Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)
]

var _tileset: CourseTileset
var _grid: CourseGridData
var _level: LevelData
var _ground: PrismMesher
var _walls: PrismMesher
var _occluders: OcclusionGrid
var _waters: LevelWaterBuilder
## The tiles that cover each cell, on every layer.
var _covering: Dictionary[Vector2i, Array] = {}
## The height the ground goes down to.
var _bottom: float
## Where ramps join tiles: the walls there are opened.
var _mouths: Array[_Mouth] = []


func _init(tileset: CourseTileset) -> void:
	_tileset = tileset
	_grid = tileset.grid


## Returns [param level] as a course, not yet in the tree. A level without a tee or a cup
## gives a course without one: it can be shown, not played.
func build(level: LevelData) -> Course:
	_level = level
	_ground = PrismMesher.new()
	_walls = PrismMesher.new()
	_occluders = OcclusionGrid.new(_grid.tile_size)
	_waters = LevelWaterBuilder.new(_grid)
	_bottom = (_lowest_layer() - level.ground_depth) * _grid.height_step
	var course := Course.new()
	course.name = &"Course"
	course.occlusion_grid = _occluders
	var placements: Array[_Placement] = _placements()
	var shapes: Array[RampShape] = []
	_mouths.clear()
	for ramp: LevelRamp in level.ramps:
		var shape := RampShape.new(ramp, _grid)
		shapes.append(shape)
		_mouths.append(_Mouth.new(ramp.from, ramp.width, _grid, shape.lefts[0], shape.rights[0]))
		_mouths.append(_Mouth.new(ramp.to, ramp.width, _grid, shape.lefts[-1], shape.rights[-1]))
	for placement: _Placement in placements:
		_add_tile(course, placement)
	for index: int in shapes.size():
		_add_ramp(shapes[index], placements.size() + index)
	var floors: PackedVector3Array = _ground.triangles(_FLOOR)
	var walls: PackedVector3Array = _walls.triangles(_WALLS)
	var ground: MeshInstance3D = _add_surface(
		course,
		&"Floor",
		[floors, _ground.triangles(_GROUND), _ground.triangles(_CUP)],
		[FLOOR_MATERIAL, GROUND_MATERIAL, CUP_MATERIAL],
		Course.GROUND_LAYER,
		null
	)
	var border: MeshInstance3D = _add_surface(
		course, &"Walls", [walls], [WALLS_MATERIAL], Course.WALLS_LAYER, WALLS_PHYSICS
	)
	var reflected: Array[Mesh] = []
	if ground != null:
		# Only the ball and the border walls cast a shadow: a raised deck shades nothing.
		ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		reflected.append(ground.mesh)
	if border != null:
		reflected.append(border.mesh)
	for water: Water in _waters.waters(reflected):
		course.waters.append(water)
		course.add_child(water)
	floors.append_array(_ground.triangles(_WATER))
	course.playing_bounds = _bounds(floors, walls)
	course.out_of_bounds_height = course.playing_bounds.position.y - OUT_OF_BOUNDS_MARGIN
	return course


## The tiles of the level where it puts them, from the lowest layer up, and which of them
## cover each cell.
func _placements() -> Array[_Placement]:
	var placements: Array[_Placement] = []
	_covering.clear()
	for layer: int in _level.layers.size():
		var cells: Array[Vector2i] = _level.layers[layer].tiles.keys()
		cells.sort()
		for cell: Vector2i in cells:
			var placed: LevelTile = _level.layers[layer].tiles[cell]
			var tile: CourseTile = _tileset.find(placed.tile)
			if tile == null:
				continue
			var placement := _Placement.new(tile, placed, cell, layer, _grid)
			placement.index = placements.size()
			placements.append(placement)
			for covered: Vector2i in placement.cells:
				if not _covering.has(covered):
					_covering[covered] = []
				_covering[covered].append(placement)
	return placements


## The lowest layer that holds a tile, or 0 in an empty level.
func _lowest_layer() -> int:
	for layer: int in _level.layers.size():
		if not _level.layers[layer].tiles.is_empty():
			return layer
	return 0


func _add_tile(course: Course, placement: _Placement) -> void:
	var tile: CourseTile = placement.tile
	if tile.kind == CourseTile.Kind.WATER:
		_add_water(placement)
		return
	# Only the first cup is a cup: another cup tile is plain floor, as another tee is.
	var is_cup: bool = tile.marker == CourseTile.Marker.CUP and course.cup == null
	for along: int in tile.size.x:
		for across: int in tile.size.y:
			_add_ground(placement, Vector2i(along, across), not is_cup)
	_add_walls(placement)
	match tile.marker:
		CourseTile.Marker.TEE when course.tee == null:
			course.tee = TEE_SCENE.instantiate()
			course.tee.position = placement.in_space(Vector2.ZERO)
			course.add_child(course.tee)
		CourseTile.Marker.CUP when course.cup == null:
			course.cup = CUP_SCENE.instantiate()
			course.cup.position = placement.in_space(Vector2.ZERO)
			course.add_child(course.cup)
			_add_pocket(course.cup, placement)
		_:
			pass


## The block under a water tile: the ground up to the height of the water, with no floor
## on it and nothing for the ball to land on. It goes as far down as a floor's would.
func _add_water(placement: _Placement) -> void:
	var half: float = _grid.tile_size * 0.5
	var middle: Vector2 = Vector2(placement.cell) * _grid.tile_size
	var top: float = _waters.height(placement.layer)
	var bottom: float = _underside(placement.cell, placement.layer * _grid.height_step)
	var outline := PackedVector2Array()
	for corner: Vector2 in _CELL_CORNERS:
		outline.append(middle + corner * half)
	_ground.add_prism(
		outline,
		PackedFloat64Array([top, top, top, top]),
		PackedFloat64Array([bottom, bottom, bottom, bottom]),
		_WATER,
		_GROUND
	)
	_occluders.add(
		placement.cell,
		PackedFloat32Array([top, top, top, top]),
		PackedFloat32Array([bottom, bottom, bottom, bottom]),
		placement.index
	)
	_waters.add(placement.layer, placement.cell, bottom)


## The block under one cell of a tile: the ground, with the tile's floor on top unless the
## cup's pocket is cut there.
func _add_ground(placement: _Placement, tile_cell: Vector2i, has_floor: bool) -> void:
	var half: float = _grid.tile_size * 0.5
	var centre: Vector2 = Vector2(tile_cell) * _grid.tile_size
	var corners := PackedVector2Array(
		[
			centre + Vector2(-half, -half),
			centre + Vector2(half, -half),
			centre + Vector2(half, half),
			centre + Vector2(-half, half),
		]
	)
	var cell: Vector2i = placement.cell + GridSide.rotated_cell(tile_cell, placement.turns)
	var square: PackedVector2Array = placement.outline(corners)
	var heights: PackedFloat64Array = placement.heights(corners)
	# A corner more wherever the edge of a ramp lands on a side of the cell: the two floors
	# then share whole edges, and the ball rolls over the join as over any other.
	var outline := PackedVector2Array()
	var tops := PackedFloat64Array()
	for index: int in square.size():
		outline.append(square[index])
		tops.append(heights[index])
		var next: Vector2 = square[(index + 1) % square.size()]
		for landing: Vector2 in _landings(placement.layer, cell, square[index], next):
			outline.append(landing)
			tops.append(placement.floor_at(landing))
	var bottoms := PackedFloat64Array()
	for top: float in tops:
		bottoms.append(_underside(cell, top))
	_ground.add_prism(outline, tops, bottoms, _FLOOR if has_floor else &"", _GROUND)
	_add_occluder(placement, cell)


## The places strictly between [param from] and [param to], two corners of [param cell] on
## [param layer] (x, z), where the edge of a ramp's floor lands: in the order they come.
func _landings(layer: int, cell: Vector2i, from: Vector2, to: Vector2) -> Array[Vector2]:
	var places: Array[Vector2] = []
	for mouth: _Mouth in _mouths:
		if mouth.layer != layer or not mouth.cells.has_point(cell):
			continue
		for landing: Vector2 in mouth.landings:
			var nearest: Vector2 = Geometry2D.get_closest_point_to_segment(landing, from, to)
			var is_on_edge: bool = nearest.distance_to(landing) < _JOIN_SNAP
			var is_corner: bool = (
				minf(nearest.distance_to(from), nearest.distance_to(to)) < _JOIN_SNAP
			)
			var is_new: bool = places.all(
				func(place: Vector2) -> bool: return place.distance_to(landing) >= _JOIN_SNAP
			)
			if is_on_edge and not is_corner and is_new:
				places.append(landing)
	places.sort_custom(
		func(first: Vector2, second: Vector2) -> bool:
			return first.distance_squared_to(from) < second.distance_squared_to(from)
	)
	return places


## Tells the occlusion grid what [param placement] puts on [param cell]: its floor, down to
## its underside.
func _add_occluder(placement: _Placement, cell: Vector2i) -> void:
	var half: float = _grid.tile_size * 0.5
	var middle: Vector2 = Vector2(cell) * _grid.tile_size
	var tops := PackedFloat32Array()
	var bottoms := PackedFloat32Array()
	for corner: Vector2 in _CELL_CORNERS:
		var top: float = placement.floor_at(middle + corner * half)
		tops.append(top)
		bottoms.append(_underside(cell, top))
	_occluders.add(cell, tops, bottoms, placement.index)


## How far down what stands on [param cell] goes under a floor at the height [param top]:
## to the bottom of the ground, or one step where the level leaves the ground out.
func _underside(cell: Vector2i, top: float) -> float:
	return _bottom if _level.has_ground(cell) else top - _grid.height_step


## The border walls of a tile and its own blocks, as pieces that do not overlap.
func _add_walls(placement: _Placement) -> void:
	var tile: CourseTile = placement.tile
	var sides: int = GridSide.rotated(placement.walled, -placement.turns)
	var posts: Array[int] = _corner_posts(placement)
	var thickness: float = _grid.wall_thickness
	var reach := Rect2(Vector2.ONE * -_grid.tile_size * 0.5, Vector2(tile.size) * _grid.tile_size)
	var inner: Rect2 = reach.grow(-thickness)
	# The tile cut in three along each axis: a walled edge fills its strip, and a corner
	# is filled when a walled edge reaches it or it needs a post.
	var columns: Array[Vector2] = [
		Vector2(reach.position.x, inner.position.x),
		Vector2(inner.position.x, inner.end.x),
		Vector2(inner.end.x, reach.end.x),
	]
	var rows: Array[Vector2] = [
		Vector2(reach.position.y, inner.position.y),
		Vector2(inner.position.y, inner.end.y),
		Vector2(inner.end.y, reach.end.y),
	]
	var column_sides: Array[int] = [GridSide.WEST, 0, GridSide.EAST]
	var row_sides: Array[int] = [GridSide.NORTH, 0, GridSide.SOUTH]
	var pieces: Array[PackedVector2Array] = []
	for column: int in columns.size():
		for row: int in rows.size():
			var here: int = column_sides[column] | row_sides[row]
			if here & sides == 0 and not posts.has(here):
				continue
			var from := Vector2(columns[column].x, rows[row].x)
			var to := Vector2(columns[column].y, rows[row].y)
			pieces.append(
				PackedVector2Array([from, Vector2(to.x, from.y), to, Vector2(from.x, to.y)])
			)
	for block: PackedVector2Array in tile.blocks:
		var parts: Array[PackedVector2Array] = [block]
		for piece: PackedVector2Array in pieces:
			parts = _cut(parts, piece)
		pieces.append_array(parts)
	for mouth: _Mouth in _mouths:
		if mouth.layer == placement.layer and placement.cells.any(mouth.cells.has_point):
			pieces = _cut(pieces, placement.in_tile(mouth.opening))
	for piece: PackedVector2Array in pieces:
		var floors: PackedFloat64Array = placement.heights(piece)
		var tops := PackedFloat64Array()
		for height: float in floors:
			tops.append(height + _grid.wall_height)
		var outline: PackedVector2Array = placement.outline(piece)
		_walls.add_prism(outline, tops, floors, _WALLS, _WALLS)
		# The occlusion grid takes the piece as the box round it.
		var area := Rect2(outline[0], Vector2.ZERO)
		for point: Vector2 in outline:
			area = area.expand(point)
		_occluders.add_rim(area, _grid.wall_height, placement.index)


## What is left of [param parts] outside [param cover]. A hole is dropped (the clipper lists
## it clockwise): it would take a block that wholly surrounds a wall piece, and no tile has one.
func _cut(parts: Array[PackedVector2Array], cover: PackedVector2Array) -> Array[PackedVector2Array]:
	var rest: Array[PackedVector2Array] = []
	for part: PackedVector2Array in parts:
		for piece: PackedVector2Array in Geometry2D.clip_polygons(part, cover):
			if not Geometry2D.is_polygon_clockwise(piece):
				rest.append(piece)
	return rest


## A flexible ramp: its floor with the ground under it, a wall along each edge, and what it
## hides. [param piece] is its number among all that stands in the hole.
func _add_ramp(shape: RampShape, piece: int) -> void:
	var last: int = shape.centres.size() - 1
	var bottoms := PackedFloat64Array()
	for section: int in shape.centres.size():
		var centre: Vector3 = shape.centres[section]
		# The two ends lie on the line between two cells: the ground is that of the cell the
		# ramp is over, not of the tile it joins.
		var over: Vector3 = centre
		if section == 0:
			over = centre.move_toward(shape.centres[1], _JOIN_SNAP * 10.0)
		elif section == last:
			over = centre.move_toward(shape.centres[last - 1], _JOIN_SNAP * 10.0)
		bottoms.append(_underside(_occluders.cell_at(over), centre.y))
	_add_strip(
		_ground,
		shape.lefts,
		shape.rights,
		bottoms,
		_FLOOR,
		_GROUND,
		_cell_corners_between(shape.lefts[0], shape.rights[0]),
		_cell_corners_between(shape.lefts[last], shape.rights[last])
	)
	# The walls stand on the floor, inside the ramp's edges.
	var floors := PackedFloat64Array()
	var left_inner := PackedVector3Array()
	var right_inner := PackedVector3Array()
	var left_top := PackedVector3Array()
	var right_top := PackedVector3Array()
	var up: Vector3 = Vector3.UP * _grid.wall_height
	for section: int in shape.centres.size():
		var inward: Vector3 = (shape.rights[section] - shape.lefts[section]).normalized()
		floors.append(shape.centres[section].y)
		left_top.append(shape.lefts[section] + up)
		left_inner.append(shape.lefts[section] + inward * _grid.wall_thickness + up)
		right_top.append(shape.rights[section] + up)
		right_inner.append(shape.rights[section] - inward * _grid.wall_thickness + up)
	_add_strip(_walls, left_top, left_inner, floors, _WALLS, _WALLS)
	_add_strip(_walls, right_inner, right_top, floors, _WALLS, _WALLS)
	_add_ramp_occluders(shape, piece)


## The corners of the grid's cells strictly between [param from] and [param to], the two
## ends of a line along one side of some tiles, in the order they come. A floor that ends
## on that line takes them as corners of its own, as the tiles on the other side have them.
func _cell_corners_between(from: Vector3, to: Vector3) -> PackedVector3Array:
	var is_along_x: bool = absf(to.x - from.x) > absf(to.z - from.z)
	# In cells, counted from the corner of cell 0.
	var first: float = (from.x if is_along_x else from.z) / _grid.tile_size + 0.5
	var last: float = (to.x if is_along_x else to.z) / _grid.tile_size + 0.5
	var snap: float = _JOIN_SNAP / _grid.tile_size
	var shares: Array[float] = []
	for corner: int in range(ceili(minf(first, last) + snap), floori(maxf(first, last) - snap) + 1):
		shares.append((corner - first) / (last - first))
	shares.sort()
	var corners := PackedVector3Array()
	for share: float in shares:
		corners.append(from.lerp(to, share))
	return corners


## A strip that bends: a top from [param lefts] to [param rights], section by section, with
## a standing face down to [param bottoms] along each edge and across each end. Its first
## and last section take [param first_corners] and [param last_corners] as corners too:
## points between their two ends, from left to right.
func _add_strip(
	mesher: PrismMesher,
	lefts: PackedVector3Array,
	rights: PackedVector3Array,
	bottoms: PackedFloat64Array,
	top_tag: StringName,
	side_tag: StringName,
	first_corners := PackedVector3Array(),
	last_corners := PackedVector3Array(),
) -> void:
	var last: int = lefts.size() - 1
	for section: int in last:
		var next: int = section + 1
		if section == 0 and not first_corners.is_empty():
			var row := PackedVector3Array([lefts[0]]) + first_corners
			row.append(rights[0])
			_add_fan(mesher, top_tag, row, lefts[1], rights[1])
		elif next == last and not last_corners.is_empty():
			var row := PackedVector3Array([lefts[last]]) + last_corners
			row.append(rights[last])
			_add_fan(mesher, top_tag, row, lefts[section], rights[section])
		else:
			mesher.add_triangle(top_tag, lefts[section], rights[section], rights[next], Vector3.UP)
			mesher.add_triangle(top_tag, lefts[section], rights[next], lefts[next], Vector3.UP)
		_add_face(mesher, lefts[section], lefts[next], bottoms[section], bottoms[next], side_tag)
		_add_face(mesher, rights[next], rights[section], bottoms[next], bottoms[section], side_tag)
	_add_face(mesher, rights[0], lefts[0], bottoms[0], bottoms[0], side_tag)
	_add_face(mesher, lefts[last], rights[last], bottoms[last], bottoms[last], side_tag)


## A top between [param row], a line of points, and the two ends of the section beside it,
## [param left] and [param right]: every stretch of the row is the edge of one triangle.
func _add_fan(
	mesher: PrismMesher, tag: StringName, row: PackedVector3Array, left: Vector3, right: Vector3
) -> void:
	# The left half of the row fans from the left end, the right half from the right one.
	var turn: int = floori((row.size() - 1) * 0.5)
	for index: int in row.size() - 1:
		var apex: Vector3 = left if index < turn else right
		mesher.add_triangle(tag, apex, row[index], row[index + 1], Vector3.UP)
	mesher.add_triangle(tag, left, row[turn], right, Vector3.UP)


## A standing face from [param from] down to [param from_bottom] to [param to] down to
## [param to_bottom], seen from the right of the way it runs.
func _add_face(
	mesher: PrismMesher,
	from: Vector3,
	to: Vector3,
	from_bottom: float,
	to_bottom: float,
	tag: StringName
) -> void:
	mesher.add_side(
		Vector2(from.x, from.z),
		Vector2(to.x, to.z),
		Vector2(from_bottom, from.y),
		Vector2(to_bottom, to.y),
		tag
	)


## Tells the occlusion grid what a ramp puts on each cell it lies over: its floor there,
## down to its underside.
func _add_ramp_occluders(shape: RampShape, piece: int) -> void:
	var half: float = _grid.tile_size * 0.5
	var done: Dictionary[Vector2i, bool] = {}
	for segment: int in RampShape.SEGMENTS:
		var outline: PackedVector2Array = shape.outline(segment)
		var reach := Rect2(outline[0], Vector2.ZERO)
		for corner: Vector2 in outline:
			reach = reach.expand(corner)
		var first: Vector2i = _occluders.cell_at(Vector3(reach.position.x, 0.0, reach.position.y))
		var last: Vector2i = _occluders.cell_at(Vector3(reach.end.x, 0.0, reach.end.y))
		for x: int in range(first.x, last.x + 1):
			for z: int in range(first.y, last.y + 1):
				var cell := Vector2i(x, z)
				var middle: Vector2 = Vector2(cell) * _grid.tile_size
				var square := PackedVector2Array()
				for corner: Vector2 in _CELL_CORNERS:
					square.append(middle + corner * half)
				if done.has(cell) or Geometry2D.intersect_polygons(outline, square).is_empty():
					continue
				done[cell] = true
				var tops := PackedFloat32Array()
				var bottoms := PackedFloat32Array()
				for corner: Vector2 in square:
					var top: float = shape.height_at(corner)
					tops.append(top)
					bottoms.append(_underside(cell, top))
				_occluders.add(cell, tops, bottoms, piece)


## The floor of the cup's tile with the pocket cut into it: the rim from the tile's edge to
## the cup, the pocket's wall and its bottom. The rim's triangles reach the tile's edge only at
## its four corners, and where the edge of a ramp lands on it, so the edge it shares with a
## neighbour is one whole edge on both sides and the ball rolls over it as over any other
## join.
func _add_pocket(cup: Cup, placement: _Placement) -> void:
	var centre: Vector3 = cup.position
	var half: float = _grid.tile_size * 0.5
	var down: Vector3 = Vector3.DOWN * cup.depth
	var corners: Array[Vector3] = []
	for turn: int in GridSide.TURNS:
		var diagonal: float = TAU * (turn + 0.5) / GridSide.TURNS
		corners.append(centre + Vector3(signf(cos(diagonal)), 0.0, signf(sin(diagonal))) * half)
	for segment: int in CUP_SEGMENTS:
		var from: Vector3 = centre + _around(segment) * cup.radius
		var to: Vector3 = centre + _around(segment + 1) * cup.radius
		# Each corner holds the quarter of the rim that faces it.
		@warning_ignore("integer_division")
		var corner: Vector3 = corners[segment / _CUP_SEGMENTS_PER_SIDE]
		_ground.add_triangle(_FLOOR, corner, from, to, Vector3.UP)
		var inward: Vector3 = centre - (from + to) * 0.5
		_ground.add_triangle(_CUP, from, to, to + down, inward)
		_ground.add_triangle(_CUP, from, to + down, from + down, inward)
		_ground.add_triangle(_CUP, centre + down, from + down, to + down, Vector3.UP)
	for turn: int in GridSide.TURNS:
		# What is left between two corners: the triangle to the rim's point facing that edge.
		var facing: Vector3 = centre + _around(turn * _CUP_SEGMENTS_PER_SIDE) * cup.radius
		var before: Vector3 = corners[(turn + GridSide.TURNS - 1) % GridSide.TURNS]
		# Where the edge of a ramp lands on that edge, it is a corner here too.
		var row := PackedVector3Array([before])
		for landing: Vector2 in _landings(
			placement.layer,
			placement.cell,
			Vector2(before.x, before.z),
			Vector2(corners[turn].x, corners[turn].z)
		):
			row.append(Vector3(landing.x, centre.y, landing.y))
		row.append(corners[turn])
		for index: int in row.size() - 1:
			_ground.add_triangle(_FLOOR, row[index], row[index + 1], facing, Vector3.UP)


## The direction of the start of [param segment] round the cup.
func _around(segment: int) -> Vector3:
	var angle: float = TAU * segment / CUP_SEGMENTS
	return Vector3(cos(angle), 0.0, sin(angle))


## Adds a mesh with one surface per list of triangles, and a body with one collision shape
## of them all. Returns the mesh, or null when there are no triangles: nothing is added.
func _add_surface(
	course: Course,
	surface_name: StringName,
	surfaces: Array[PackedVector3Array],
	materials: Array[Material],
	layer: int,
	physics: PhysicsMaterial,
) -> MeshInstance3D:
	var mesh := ArrayMesh.new()
	var faces := PackedVector3Array()
	for index: int in surfaces.size():
		if surfaces[index].is_empty():
			continue
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = surfaces[index]
		arrays[Mesh.ARRAY_NORMAL] = PrismMesher.normals(surfaces[index])
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(mesh.get_surface_count() - 1, materials[index])
		faces.append_array(surfaces[index])
	if faces.is_empty():
		return null
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = surface_name
	mesh_instance.mesh = mesh
	course.add_child(mesh_instance)
	var body := StaticBody3D.new()
	body.name = &"Body"
	body.collision_layer = layer
	body.collision_mask = 0
	body.physics_material_override = physics
	mesh_instance.add_child(body)
	var shape := ConcavePolygonShape3D.new()
	# A thin triangle seen from behind must still stop the ball.
	shape.backface_collision = true
	shape.set_faces(faces)
	var collision := CollisionShape3D.new()
	collision.name = &"Shape"
	collision.shape = shape
	body.add_child(collision)
	return mesh_instance


## The box round the floors, the water and the walls: the playing surfaces, without the
## ground below.
func _bounds(floors: PackedVector3Array, walls: PackedVector3Array) -> AABB:
	if floors.is_empty():
		return AABB()
	var bounds := AABB(floors[0], Vector3.ZERO)
	for corner: Vector3 in floors:
		bounds = bounds.expand(corner)
	for corner: Vector3 in walls:
		bounds = bounds.expand(corner)
	return bounds


## The corners of a tile that need a post, each as its two sides of the tile: where the tile
## has no wall of its own, and the walls of the two neighbours across those sides end at the
## corner and touch only at a point. The post joins them.
func _corner_posts(placement: _Placement) -> Array[int]:
	var posts: Array[int] = []
	var sides: int = GridSide.rotated(placement.walled, -placement.turns)
	for index: int in GridSide.SIDES.size():
		var first: int = GridSide.SIDES[index]
		var second: int = GridSide.SIDES[(index + 1) % GridSide.SIDES.size()]
		if sides & (first | second) != 0:
			continue
		var cell: Vector2i = placement.corner_cell(first | second)
		var corner: Vector2 = placement.corner(first | second, _grid.tile_size)
		var place: Vector2 = placement.outline(PackedVector2Array([corner]))[0]
		var height: float = placement.height(corner)
		var across: int = GridSide.rotated(first, placement.turns)
		var beside: int = GridSide.rotated(second, placement.turns)
		if (
			_has_wall_ending_at(cell + GridSide.offset(across), beside, place, height)
			and _has_wall_ending_at(cell + GridSide.offset(beside), across, place, height)
		):
			posts.append(first | second)
	return posts


## Whether a tile on [param cell] carries a wall on its [param side] of the world, standing
## at [param height] where it ends at [param place] on the ground.
func _has_wall_ending_at(cell: Vector2i, side: int, place: Vector2, height: float) -> bool:
	if not _covering.has(cell):
		return false
	for placement: _Placement in _covering[cell]:
		if (
			placement.walled & side != 0
			and not placement.cells.has(cell + GridSide.offset(side))
			and is_equal_approx(placement.floor_at(place), height)
		):
			return true
	return false


## One tile where the level puts it: turns points of the tile into points of the world.
class _Placement:
	extends RefCounted
	var tile: CourseTile
	var cell: Vector2i
	var layer: int
	var turns: int
	## The sides of the world whose edge carries a wall: those the level switched on that
	## the tile can carry.
	var walled: int
	## The cells of the level the tile covers.
	var cells: Array[Vector2i] = []
	## Which of the level's tiles this is, counted in the order they are built.
	var index: int = 0
	var _origin: Vector3
	var _length: float
	var _climb: float

	func _init(
		course_tile: CourseTile,
		placed: LevelTile,
		at: Vector2i,
		on_layer: int,
		grid: CourseGridData
	) -> void:
		tile = course_tile
		cell = at
		layer = on_layer
		turns = posmod(placed.turns, GridSide.TURNS)
		walled = placed.walls & course_tile.wall_sides_at(turns)
		for step: Vector2i in course_tile.cells_at(turns):
			cells.append(at + step)
		_origin = Vector3(at.x * grid.tile_size, layer * grid.height_step, at.y * grid.tile_size)
		_length = course_tile.size.x * grid.tile_size
		_climb = course_tile.rise * grid.height_step
		# A tile starts half a cell west of the centre of its first cell.
		_origin.y += _climb * 0.5 * grid.tile_size / _length

	## The height of the tile's floor at [param point] of the tile (x, z): it climbs evenly
	## from its west edge to its east edge.
	func height(point: Vector2) -> float:
		return _origin.y + _climb * point.x / _length

	## The heights of the floor at each of [param points].
	func heights(points: PackedVector2Array) -> PackedFloat64Array:
		var result := PackedFloat64Array()
		for point: Vector2 in points:
			result.append(height(point))
		return result

	## [param points] of the tile as places on the ground of the world (x, z).
	func outline(points: PackedVector2Array) -> PackedVector2Array:
		var result := PackedVector2Array()
		for point: Vector2 in points:
			var turned: Vector2 = point
			for turn: int in turns:
				turned = Vector2(-turned.y, turned.x)
			result.append(Vector2(_origin.x, _origin.z) + turned)
		return result

	## The height of the tile's floor at [param place], a place on the ground of the world.
	func floor_at(place: Vector2) -> float:
		return height(in_tile(PackedVector2Array([place]))[0])

	## [param places] on the ground of the world (x, z) as points of the tile.
	func in_tile(places: PackedVector2Array) -> PackedVector2Array:
		var result := PackedVector2Array()
		for place: Vector2 in places:
			var point: Vector2 = place - Vector2(_origin.x, _origin.z)
			for turn: int in turns:
				point = Vector2(point.y, -point.x)
			result.append(point)
		return result

	## The corner of the tile between two of its sides, given together as [param sides]:
	## a point of the tile.
	func corner(sides: int, tile_size: float) -> Vector2:
		var half: float = tile_size * 0.5
		return Vector2(
			-half if sides & GridSide.WEST != 0 else tile.size.x * tile_size - half,
			-half if sides & GridSide.NORTH != 0 else tile.size.y * tile_size - half
		)

	## The cell of the level that holds the corner of the tile between [param sides].
	func corner_cell(sides: int) -> Vector2i:
		var step := Vector2i(
			0 if sides & GridSide.WEST != 0 else tile.size.x - 1,
			0 if sides & GridSide.NORTH != 0 else tile.size.y - 1
		)
		return cell + GridSide.rotated_cell(step, turns)

	## [param point] of the tile, on its floor, as a place in the world.
	func in_space(point: Vector2) -> Vector3:
		var on_ground: Vector2 = outline(PackedVector2Array([point]))[0]
		return Vector3(on_ground.x, height(point), on_ground.y)


## Where a ramp joins a side of tiles: the border wall there is opened.
class _Mouth:
	extends RefCounted
	## How far past the wall the opening reaches, so no sliver of it is left.
	const SLACK: float = 0.001

	## The layer of the tiles.
	var layer: int
	## The tiles.
	var cells: Rect2i
	## What is cut out of their walls, on the ground of the world (x, z): as wide as the
	## ramp is between its own walls, and as deep as a wall.
	var opening: PackedVector2Array
	## Where the two edges of the ramp's floor land on the side, on the ground of the world.
	var landings: PackedVector2Array

	func _init(
		end: LevelRampEnd, width: float, grid: CourseGridData, left: Vector3, right: Vector3
	) -> void:
		layer = end.layer
		cells = end.cells
		landings = PackedVector2Array([Vector2(left.x, left.z), Vector2(right.x, right.z)])
		var middle: Vector2 = end.middle() * grid.tile_size
		var outward: Vector2 = end.outward()
		var along := Vector2(outward.y, -outward.x)
		var half: float = width * grid.tile_size * 0.5 - grid.wall_thickness
		var inside: Vector2 = middle - outward * (grid.wall_thickness + SLACK)
		var outside: Vector2 = middle + outward * SLACK
		opening = PackedVector2Array(
			[
				inside - along * half,
				inside + along * half,
				outside + along * half,
				outside - along * half,
			]
		)
