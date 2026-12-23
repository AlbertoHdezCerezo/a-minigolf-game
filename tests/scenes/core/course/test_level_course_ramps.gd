extends GdUnitTestSuite
## LevelCourseBuilder, its flexible ramps: a ramp is a floor from one side of tiles to
## another with ground under it and a wall along each edge; the border wall of the tiles is
## opened where it joins them; and the occlusion grid knows it stands there.

const TILESET: CourseTileset = preload("res://resources/core/tilesets/course_tiles.tres")
const TILE: float = 0.25
const STEP: float = 0.0625
const WALL: float = 0.034
const TOLERANCE: float = 0.001
## Where the ramp of these tests starts: the east side of the tile (1, 0).
const START: float = 1.5 * TILE
## How long it is: to the west side of the tile (6, 0).
const LENGTH: float = 4.0 * TILE


func test_a_ramp_is_floor_from_one_side_to_the_other_climbing_evenly() -> void:
	var course: Course = await _in_tree(_build(_hole()))

	for share: float in [0.05, 0.25, 0.5, 0.75, 0.95]:
		var floor_point: Vector3 = _floor_below(course, Vector3(START + LENGTH * share, 1.0, 0.0))
		assert_float(floor_point.y).is_equal_approx(4.0 * STEP * share, TOLERANCE)
	# It is one tile wide: there is floor near its edge and none past it.
	var middle: float = START + LENGTH * 0.5
	assert_bool(_has_floor_below(course, Vector3(middle, 1.0, TILE * 0.3))).is_true()
	assert_bool(_has_floor_below(course, Vector3(middle, 1.0, TILE * 0.6))).is_false()


func test_a_narrow_ramp_is_narrow() -> void:
	var level: LevelData = _hole()
	level.ramps[0].width = 0.5

	var course: Course = await _in_tree(_build(level))

	var middle: float = START + LENGTH * 0.5
	assert_bool(_has_floor_below(course, Vector3(middle, 1.0, TILE * 0.2))).is_true()
	assert_bool(_has_floor_below(course, Vector3(middle, 1.0, TILE * 0.3))).is_false()


func test_a_wall_runs_along_each_edge_of_a_ramp() -> void:
	var course: Course = await _in_tree(_build(_hole()))

	# Half way up, a ball's height over the floor: a wall on each side, none across.
	var from := Vector3(START + LENGTH * 0.5, 2.0 * STEP + WALL * 0.5, 0.0)
	assert_bool(_hits_wall(course, from, Vector3.FORWARD * TILE)).is_true()
	assert_bool(_hits_wall(course, from, Vector3.BACK * TILE)).is_true()
	assert_bool(_hits_wall(course, from, Vector3.RIGHT * 0.1)).is_false()
	var hit: Dictionary = _ray(course, from, Vector3.BACK * TILE, Course.WALLS_LAYER)
	var at: Vector3 = hit["position"]
	assert_float(at.z).is_equal_approx(TILE * 0.5 - WALL, TOLERANCE)


func test_the_wall_of_the_tiles_is_opened_where_a_ramp_joins_them() -> void:
	var level: LevelData = _hole()
	var walled: Course = await _in_tree(_build(level))
	level.ramps.clear()
	var closed: Course = _build(level)

	# Along the ramp's middle line, at half a wall's height, from one deck to the other.
	var low := Vector3(TILE, WALL * 0.5, 0.0)
	assert_bool(_hits_wall(walled, low, Vector3.RIGHT * TILE)).is_false()
	var high := Vector3(6.0 * TILE, 4.0 * STEP + WALL * 0.5, 0.0)
	assert_bool(_hits_wall(walled, high, Vector3.LEFT * TILE)).is_false()
	# Without the ramp the wall is whole.
	walled.queue_free()
	await _in_tree(closed)
	assert_bool(_hits_wall(closed, low, Vector3.RIGHT * TILE)).is_true()


func test_a_ramp_narrower_than_its_side_leaves_the_wall_beside_it() -> void:
	var level: LevelData = _hole()
	level.ramps[0].width = 0.5

	var course: Course = await _in_tree(_build(level))

	var middle := Vector3(TILE, WALL * 0.5, 0.0)
	var beside := Vector3(TILE, WALL * 0.5, TILE * 0.3)
	assert_bool(_hits_wall(course, middle, Vector3.RIGHT * TILE * 0.6)).is_false()
	assert_bool(_hits_wall(course, beside, Vector3.RIGHT * TILE * 0.6)).is_true()


func test_the_ground_under_a_ramp_goes_down_as_under_a_tile_or_is_a_slab() -> void:
	var level: LevelData = _hole()
	var solid: Course = _build(level)
	var block: MeshInstance3D = solid.get_node(^"Floor")
	assert_float(block.get_aabb().position.y).is_equal_approx(-level.ground_depth * STEP, TOLERANCE)
	# A level line across the ramp half way, at the height of the lower deck, meets its ground.
	var across := Vector3(START + LENGTH * 0.5, 0.0, -TILE)
	assert_bool(solid.occlusion_grid.hides(across, Vector3.BACK, -1.0)).is_true()

	# With no ground anywhere, the lowest thing is the slab of the lower deck, and the line
	# passes under the ramp, which is one step thick.
	for x: int in range(0, 8):
		level.set_ground(Vector2i(x, 0), false)
	var open: Course = _build(level)
	var slab: MeshInstance3D = open.get_node(^"Floor")
	assert_float(slab.get_aabb().position.y).is_equal_approx(-STEP, TOLERANCE)
	assert_bool(open.occlusion_grid.hides(across, Vector3.BACK, -1.0)).is_false()


func test_a_ramp_is_in_the_bounds_and_in_the_occlusion_grid() -> void:
	var level: LevelData = _hole()
	var course: Course = _build(level)

	var grid: OcclusionGrid = course.occlusion_grid
	var half_way := Vector3(START + LENGTH * 0.5, 2.0 * STEP, 0.0)
	# Its floor is in the grid at its height there: a line straight up is cut from just
	# under it and not from just over it.
	assert_bool(grid.hides(half_way + Vector3.DOWN * 0.005, Vector3.UP, -1.0)).is_true()
	assert_bool(grid.hides(half_way + Vector3.UP * 0.005, Vector3.UP, -1.0)).is_false()
	# A ball on the ramp stands on the ramp, not on a tile: it is not what hides it.
	var ball: Vector3 = half_way + Vector3.UP * 0.021
	assert_int(grid.piece_under(ball)).is_not_equal(OcclusionGrid.NO_PIECE)
	assert_int(grid.piece_under(ball)).is_not_equal(grid.piece_under(Vector3(0.0, 0.021, 0.0)))
	# A ball on the ground beside the ramp, behind it from the camera, is hidden by it.
	var behind := Vector3(half_way.x, -1.0, -TILE)
	assert_bool(grid.hides(behind, Vector3(0.0, 0.7, 0.7), -0.9)).is_true()
	assert_bool(course.playing_bounds.has_point(Vector3(half_way.x, 2.0 * STEP, 0.0))).is_true()


func test_a_bent_ramp_puts_floor_along_its_bend() -> void:
	var level: LevelData = _hole()
	# Onto the north side of a deck to the south-east.
	level.layers[4].tiles.clear()
	level.set_tile(4, Vector2i(5, 4), LevelTile.new(&"floor"))
	level.ramps[0] = LevelRamp.new(
		LevelRampEnd.new(0, Rect2i(1, 0, 1, 1), GridSide.EAST),
		LevelRampEnd.new(4, Rect2i(5, 4, 1, 1), GridSide.NORTH)
	)
	var shape := RampShape.new(level.ramps[0], TILESET.grid)

	var course: Course = await _in_tree(_build(level))

	for section: int in range(1, RampShape.SEGMENTS):
		var centre: Vector3 = shape.centres[section]
		var floor_point: Vector3 = _floor_below(course, centre + Vector3.UP)
		assert_float(floor_point.y).is_equal_approx(centre.y, 0.004)


@warning_ignore("unused_parameter")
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
	var level := LevelData.new()
	level.layers.append(LevelLayer.new())
	for z: int in side:
		level.set_tile(0, Vector2i(0, z), LevelTile.new(tile))
		level.set_tile(1, Vector2i(4, z), LevelTile.new(&"floor"))
	var ramp := LevelRamp.new(
		LevelRampEnd.new(0, Rect2i(0, 0, 1, side), GridSide.EAST),
		LevelRampEnd.new(1, Rect2i(4, 0, 1, side), GridSide.WEST)
	)
	ramp.width = width
	level.ramps.append(ramp)

	var course: Course = _build(level)

	for join: Vector2 in [Vector2(0.5 * TILE, 0.0), Vector2(3.5 * TILE, STEP)]:
		var corners: Array[float] = []
		var stretches: Array[Vector2] = []
		_floor_edges_on(course, join.x, join.y, corners, stretches)
		assert_int(stretches.size()).is_greater(1)
		for stretch: Vector2 in stretches:
			for corner: float in corners:
				assert_bool(corner > stretch.x + 0.0005 and corner < stretch.y - 0.0005).is_false()


## Two tiles walled all round on layer 0, a walled deck four steps up four tiles to the
## east, and a ramp straight from one to the other.
func _hole() -> LevelData:
	var level := LevelData.new()
	for layer: int in 4:
		level.layers.append(LevelLayer.new())
	level.set_tile(0, Vector2i(0, 0), LevelTile.new(&"floor", 0, GridSide.EVERY_SIDE))
	level.set_tile(0, Vector2i(1, 0), LevelTile.new(&"floor", 0, GridSide.EVERY_SIDE))
	level.set_tile(4, Vector2i(6, 0), LevelTile.new(&"floor", 0, GridSide.EVERY_SIDE))
	level.set_tile(4, Vector2i(7, 0), LevelTile.new(&"floor", 0, GridSide.EVERY_SIDE))
	var ramp := LevelRamp.new(
		LevelRampEnd.new(0, Rect2i(1, 0, 1, 1), GridSide.EAST),
		LevelRampEnd.new(4, Rect2i(6, 0, 1, 1), GridSide.WEST)
	)
	ramp.curve = 0.0
	level.ramps.append(ramp)
	return level


func _build(level: LevelData) -> Course:
	var course: Course = LevelCourseBuilder.new(TILESET).build(level)
	auto_free(course)
	return course


## Shapes added to the tree answer queries after a physics frame.
func _in_tree(course: Course) -> Course:
	add_child(course)
	await get_tree().physics_frame
	await get_tree().physics_frame
	return course


func _has_floor_below(course: Course, from: Vector3) -> bool:
	return not _ray(course, from, Vector3.DOWN * 4.0, Course.GROUND_LAYER).is_empty()


func _floor_below(course: Course, from: Vector3) -> Vector3:
	var hit: Dictionary = _ray(course, from, Vector3.DOWN * 4.0, Course.GROUND_LAYER)
	if hit.is_empty():
		return Vector3(from.x, -INF, from.z)
	var position: Vector3 = hit["position"]
	return position


func _hits_wall(course: Course, start: Vector3, motion: Vector3) -> bool:
	return not _ray(course, start, motion, Course.WALLS_LAYER).is_empty()


func _ray(course: Course, from: Vector3, motion: Vector3, mask: int) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, from + motion, mask)
	return course.get_world_3d().direct_space_state.intersect_ray(query)


## Gathers the edges of the floor's triangles that lie on the line x = [param x] at the
## height [param height]: where each starts and ends along z, into [param stretches], and
## every corner on the line into [param corners].
func _floor_edges_on(
	course: Course, x: float, height: float, corners: Array[float], stretches: Array[Vector2]
) -> void:
	var floor_mesh: MeshInstance3D = course.get_node("Floor")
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
