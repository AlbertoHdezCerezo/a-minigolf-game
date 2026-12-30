extends GdUnitTestSuite
## HoleRampBaker, through the hole TileHoleBuilder bakes: a flexible ramp is a floor from one
## side of tiles to another with ground under it and a wall along each edge, and the tiles are
## opened and given corners where it joins them. TILE-14.

const LIBRARY: CourseTileLibrary = preload("res://resources/core/tile_libraries/course_tiles.tres")
const TILE: float = 0.25
const STEP: float = 0.0625
const WALL: float = 0.034
const TOLERANCE: float = 0.001
## Where the ramp of these tests starts: the east side of the tile (1, 0).
const START: float = 1.5 * TILE
## How long it is: to the west side of the tile (6, 0).
const LENGTH: float = 4.0 * TILE


func test_a_ramp_is_floor_from_one_side_to_the_other_climbing_evenly() -> void:
	var build: HoleBuild = await _in_tree(_bake(_hole()))

	for share: float in [0.05, 0.25, 0.5, 0.75, 0.95]:
		var floor_point: Vector3 = _floor_below(build, Vector3(START + LENGTH * share, 1.0, 0.0))
		assert_float(floor_point.y).is_equal_approx(4.0 * STEP * share, TOLERANCE)
	# It is one tile wide: there is floor near its edge and none past it.
	var middle: float = START + LENGTH * 0.5
	assert_bool(_has_floor_below(build, Vector3(middle, 1.0, TILE * 0.3))).is_true()
	assert_bool(_has_floor_below(build, Vector3(middle, 1.0, TILE * 0.6))).is_false()


func test_a_narrow_ramp_is_narrow() -> void:
	var hole: HoleData = _hole()
	hole.ramps[0] = HoleRamp.new(hole.ramps[0].from, hole.ramps[0].to, 0.0, 0.0, 0.5)

	var build: HoleBuild = await _in_tree(_bake(hole))

	var middle: float = START + LENGTH * 0.5
	assert_bool(_has_floor_below(build, Vector3(middle, 1.0, TILE * 0.2))).is_true()
	assert_bool(_has_floor_below(build, Vector3(middle, 1.0, TILE * 0.3))).is_false()


func test_a_wall_runs_along_each_edge_of_a_ramp() -> void:
	var build: HoleBuild = await _in_tree(_bake(_hole()))

	# Half way up, a ball's height over the floor: a wall on each side, none across.
	var from := Vector3(START + LENGTH * 0.5, 2.0 * STEP + WALL * 0.5, 0.0)
	assert_bool(_hits_wall(build, from, Vector3.FORWARD * TILE)).is_true()
	assert_bool(_hits_wall(build, from, Vector3.BACK * TILE)).is_true()
	assert_bool(_hits_wall(build, from, Vector3.RIGHT * 0.1)).is_false()
	var hit: Dictionary = _ray(build, from, Vector3.BACK * TILE, HoleBuild.WALLS_LAYER)
	var at: Vector3 = hit["position"]
	assert_float(at.z).is_equal_approx(TILE * 0.5 - WALL, TOLERANCE)


func test_the_wall_of_the_tiles_is_opened_where_a_ramp_joins_them(
	side: int,
	turns: int,
	_test_parameters := [
		[GridSide.NORTH, 0],
		[GridSide.EAST, 1],
		[GridSide.SOUTH, 2],
		[GridSide.WEST, 3],
		[GridSide.EAST, 0],
	]
) -> void:
	# From a walled tile, however it is turned, to the one five cells away and a step up.
	var hole := HoleData.new()
	hole.layers.append(HoleLayer.new())
	var out: Vector2i = GridSide.offset(side)
	hole.set_tile(0, Vector2i.ZERO, HoleTile.new(&"floor", turns, GridSide.EVERY_SIDE))
	hole.set_tile(1, out * 5, HoleTile.new(&"floor", turns, GridSide.EVERY_SIDE))
	hole.ramps.append(
		HoleRamp.new(
			HoleRampEnd.new(0, Rect2i(Vector2i.ZERO, Vector2i.ONE), side),
			HoleRampEnd.new(1, Rect2i(out * 5, Vector2i.ONE), GridSide.opposite(side))
		)
	)
	var opened: HoleBuild = await _in_tree(_bake(hole))
	var way := Vector3(out.x, 0.0, out.y) * TILE

	# Out of each tile along the ramp's middle line, at half a wall's height.
	var low: Vector3 = Vector3.UP * WALL * 0.5
	var high: Vector3 = way * 5.0 + Vector3.UP * (STEP + WALL * 0.5)
	assert_bool(_hits_wall(opened, low, way)).is_false()
	assert_bool(_hits_wall(opened, high, -way)).is_false()
	# The other walls are whole, and so is this one without the ramp.
	assert_bool(_hits_wall(opened, low, -way)).is_true()
	opened.queue_free()
	hole.ramps.clear()
	var closed: HoleBuild = await _in_tree(_bake(hole))
	assert_bool(_hits_wall(closed, low, way)).is_true()


func test_the_walls_of_a_tight_bend_stand_on_its_floor(
	layer: int, corner: Vector2i, _test_parameters := [[4, Vector2i(1, 1)], [1, Vector2i(1, 1)]]
) -> void:
	var hole := HoleData.new()
	for index: int in layer:
		hole.layers.append(HoleLayer.new())
	hole.set_tile(0, Vector2i.ZERO, HoleTile.new(&"floor"))
	hole.set_tile(layer, corner, HoleTile.new(&"floor"))
	var low := HoleRampEnd.new(0, Rect2i(Vector2i.ZERO, Vector2i.ONE), GridSide.EAST)
	var high := HoleRampEnd.new(layer, Rect2i(corner, Vector2i.ONE), GridSide.NORTH)
	# Up it and down it: the inner edge is held too low one way, too high the other.
	for ramp: HoleRamp in [HoleRamp.new(low, high), HoleRamp.new(high, low)]:
		hole.ramps = [ramp]
		var build: HoleBuild = await _in_tree(_bake(hole))
		var shape := HoleRampShape.new(ramp, LIBRARY.grid)
		for section: int in range(1, HoleRampShape.SEGMENTS):
			for edge: PackedVector3Array in [shape.lefts, shape.rights]:
				# Out over an edge, just above the floor.
				var from: Vector3 = shape.centres[section].lerp(edge[section], 0.5)
				var motion: Vector3 = edge[section] - from
				var lift: Vector3 = Vector3.UP * WALL * 0.1
				assert_bool(_hits_wall(build, from + lift, motion)).is_true()
		build.free()


func test_a_ramp_narrower_than_its_side_leaves_the_wall_beside_it() -> void:
	var hole: HoleData = _hole()
	hole.ramps[0] = HoleRamp.new(hole.ramps[0].from, hole.ramps[0].to, 0.0, 0.0, 0.5)

	var build: HoleBuild = await _in_tree(_bake(hole))

	var middle := Vector3(TILE, WALL * 0.5, 0.0)
	var beside := Vector3(TILE, WALL * 0.5, TILE * 0.3)
	assert_bool(_hits_wall(build, middle, Vector3.RIGHT * TILE * 0.6)).is_false()
	assert_bool(_hits_wall(build, beside, Vector3.RIGHT * TILE * 0.6)).is_true()


func test_the_ground_under_a_ramp_goes_down_as_under_a_tile_or_is_a_slab() -> void:
	var hole: HoleData = _hole()
	var middle: float = START + LENGTH * 0.5
	var deep: float = _lowest_near(_bake(hole), middle)
	assert_float(deep).is_equal_approx(-hole.ground_depth * STEP, TOLERANCE)

	for x: int in range(2, 6):
		hole.set_ground(Vector2i(x, 0), false)

	# One step thick, half way up a climb of four.
	assert_float(_lowest_near(_bake(hole), middle)).is_equal_approx(STEP, STEP * 0.2)


func test_a_cutout_that_opens_a_ramp_finds_an_underside_all_along_it() -> void:
	var build: HoleBuild = _bake(_hole())

	# The ground's and the two walls', from one deck to the other.
	var underside: MeshInstance3D = build.get_node(^"Underside")
	for surface: int in 2:
		var arrays: Array = underside.mesh.surface_get_arrays(surface)
		var corners: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for section: int in HoleRampShape.SEGMENTS + 1:
			var x: float = START + LENGTH * section / HoleRampShape.SEGMENTS
			var is_there: Callable = func(corner: Vector3) -> bool:
				return absf(corner.x - x) < TOLERANCE
			assert_bool(Array(corners).any(is_there)).is_true()


func test_a_ramp_is_in_the_bounds() -> void:
	var hole: HoleData = _hole()
	# Out to the north and back: the bend is the furthest north of the hole.
	hole.ramps[0] = HoleRamp.new(
		HoleRampEnd.new(0, Rect2i(1, 0, 1, 1), GridSide.NORTH),
		HoleRampEnd.new(4, Rect2i(6, 0, 1, 1), GridSide.NORTH)
	)

	assert_float(_bake(hole).playing_bounds.position.z).is_less(-2.0 * TILE)


func test_a_bent_ramp_puts_floor_along_its_bend() -> void:
	var hole: HoleData = _hole()
	# Onto the north side of a deck to the south-east.
	hole.layers[4].tiles.clear()
	hole.set_tile(4, Vector2i(5, 4), HoleTile.new(&"floor"))
	hole.ramps[0] = HoleRamp.new(
		HoleRampEnd.new(0, Rect2i(1, 0, 1, 1), GridSide.EAST),
		HoleRampEnd.new(4, Rect2i(5, 4, 1, 1), GridSide.NORTH)
	)
	var shape := HoleRampShape.new(hole.ramps[0], LIBRARY.grid)

	var build: HoleBuild = await _in_tree(_bake(hole))

	for section: int in range(1, HoleRampShape.SEGMENTS):
		var centre: Vector3 = shape.centres[section]
		var floor_point: Vector3 = _floor_below(build, centre + Vector3.UP)
		assert_float(floor_point.y).is_equal_approx(centre.y, 0.004)


func test_the_floors_of_a_ramp_and_its_tiles_share_whole_edges_where_they_meet(
	side: int,
	width: float,
	tile: StringName,
	_test_parameters := [
		[1, 1.0, &"floor"],
		[1, 0.5, &"floor"],
		[3, 2.0, &"floor"],
		[3, 3.0, &"floor"],
		[1, 0.5, &"cup"]
	]
) -> void:
	# A ramp narrower than its side lands inside the edge of a tile, and a wide one crosses
	# the corners of several: on both sides of the join every stretch has the same two ends,
	# or the ball catches on it.
	var hole := HoleData.new()
	hole.layers.append(HoleLayer.new())
	for z: int in side:
		hole.set_tile(0, Vector2i(0, z), HoleTile.new(tile))
		hole.set_tile(1, Vector2i(4, z), HoleTile.new(&"floor"))
	var ramp := HoleRamp.new(
		HoleRampEnd.new(0, Rect2i(0, 0, 1, side), GridSide.EAST),
		HoleRampEnd.new(1, Rect2i(4, 0, 1, side), GridSide.WEST),
		0.5,
		0.0,
		width
	)
	hole.ramps.append(ramp)

	var build: HoleBuild = _bake(hole)

	for join: Vector2 in [Vector2(0.5 * TILE, 0.0), Vector2(3.5 * TILE, STEP)]:
		var corners: Array[float] = []
		var stretches: Array[Vector2] = []
		_floor_edges_on(build, join.x, join.y, corners, stretches)
		assert_int(stretches.size()).is_greater(1)
		for stretch: Vector2 in stretches:
			for corner: float in corners:
				assert_bool(corner > stretch.x + 0.0005 and corner < stretch.y - 0.0005).is_false()


## Two tiles walled all round on layer 0, a walled deck four steps up four tiles to the
## east, and a ramp straight from one to the other.
func _hole() -> HoleData:
	var hole := HoleData.new()
	for layer: int in 4:
		hole.layers.append(HoleLayer.new())
	hole.set_tile(0, Vector2i(0, 0), HoleTile.new(&"floor", 0, GridSide.EVERY_SIDE))
	hole.set_tile(0, Vector2i(1, 0), HoleTile.new(&"floor", 0, GridSide.EVERY_SIDE))
	hole.set_tile(4, Vector2i(6, 0), HoleTile.new(&"floor", 0, GridSide.EVERY_SIDE))
	hole.set_tile(4, Vector2i(7, 0), HoleTile.new(&"floor", 0, GridSide.EVERY_SIDE))
	var ramp := HoleRamp.new(
		HoleRampEnd.new(0, Rect2i(1, 0, 1, 1), GridSide.EAST),
		HoleRampEnd.new(4, Rect2i(6, 0, 1, 1), GridSide.WEST),
		0.0
	)
	hole.ramps.append(ramp)
	return hole


func _bake(hole: HoleData) -> HoleBuild:
	var build: HoleBuild = TileHoleBuilder.new(LIBRARY).bake(hole)
	auto_free(build)
	return build


## Shapes added to the tree answer queries after a physics frame.
func _in_tree(build: HoleBuild) -> HoleBuild:
	add_child(build)
	await get_tree().physics_frame
	await get_tree().physics_frame
	return build


func _has_floor_below(build: HoleBuild, from: Vector3) -> bool:
	return not _ray(build, from, Vector3.DOWN * 4.0, HoleBuild.GROUND_LAYER).is_empty()


func _floor_below(build: HoleBuild, from: Vector3) -> Vector3:
	var hit: Dictionary = _ray(build, from, Vector3.DOWN * 4.0, HoleBuild.GROUND_LAYER)
	if hit.is_empty():
		return Vector3(from.x, -INF, from.z)
	var position: Vector3 = hit["position"]
	return position


func _hits_wall(build: HoleBuild, start: Vector3, motion: Vector3) -> bool:
	return not _ray(build, start, motion, HoleBuild.WALLS_LAYER).is_empty()


func _ray(build: HoleBuild, from: Vector3, motion: Vector3, mask: int) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, from + motion, mask)
	return build.get_world_3d().direct_space_state.intersect_ray(query)


## The lowest corner of the floor and its ground within a tile of [param x].
func _lowest_near(build: HoleBuild, x: float) -> float:
	var ground: MeshInstance3D = build.get_node(^"Floor")
	var lowest: float = INF
	for corner: Vector3 in ground.mesh.get_faces():
		if absf(corner.x - x) < TILE * 0.1:
			lowest = minf(lowest, corner.y)
	return lowest


## Gathers the edges of the floor's triangles that lie on the line x = [param x] at the
## height [param height]: where each starts and ends along z, into [param stretches], and
## every corner on the line into [param corners].
func _floor_edges_on(
	build: HoleBuild, x: float, height: float, corners: Array[float], stretches: Array[Vector2]
) -> void:
	var floor_mesh: MeshInstance3D = build.get_node("Floor")
	var faces: PackedVector3Array = floor_mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for face: int in range(0, faces.size(), 3):
		for corner: int in 3:
			var from: Vector3 = faces[face + corner]
			var to: Vector3 = faces[face + (corner + 1) % 3]
			var is_from_on: bool = absf(from.x - x) < 0.0005 and absf(from.y - height) < 0.0005
			var is_to_on: bool = absf(to.x - x) < 0.0005 and absf(to.y - height) < 0.0005
			if is_from_on:
				corners.append(from.z)
			if is_from_on and is_to_on:
				stretches.append(Vector2(minf(from.z, to.z), maxf(from.z, to.z)))
