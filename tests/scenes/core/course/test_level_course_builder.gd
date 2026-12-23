extends GdUnitTestSuite
## LevelCourseBuilder: a level of tiles becomes a course with its floors and ground on the
## ground layer and its walls on the walls layer, one shape each, nothing hidden between
## neighbours, walls that do not overlap and follow a ramp, a tile's own blocks cut clear of
## them, the cup's pocket cut and the tee and cup in place. The ball itself is rolled over
## the result in test_level_course_play.gd.

const TILESET: CourseTileset = preload("res://resources/core/tilesets/course_tiles.tres")
const WALLS_PHYSICS: PhysicsMaterial = preload("res://scenes/core/course/walls_physics.tres")
const TILE: float = 0.25
const STEP: float = 0.0625
const WALL: float = 0.034
const OPENING: float = 0.097
const BALL_RADIUS: float = 0.021
const TOLERANCE: float = 0.0005
const FLOOR_SURFACE: int = 0
const GROUND_SURFACE: int = 1


func test_floors_and_ground_are_one_shape_on_the_ground_layer() -> void:
	var course: Course = _build(_row(3))

	var body: StaticBody3D = course.get_node(^"Floor/Body")
	assert_int(body.collision_layer).is_equal(Course.GROUND_LAYER)
	assert_int(body.get_child_count()).is_equal(1)


func test_walls_are_one_lively_shape_on_the_walls_layer() -> void:
	var level: LevelData = _row(3)
	level.tile_at(0, Vector2i.ZERO).walls = GridSide.NORTH

	var body: StaticBody3D = _build(level).get_node(^"Walls/Body")

	assert_int(body.collision_layer).is_equal(Course.WALLS_LAYER)
	assert_int(body.get_child_count()).is_equal(1)
	assert_object(body.physics_material_override).is_same(WALLS_PHYSICS)


func test_only_the_walls_cast_a_shadow() -> void:
	var level: LevelData = _row(1)
	level.tile_at(0, Vector2i.ZERO).walls = GridSide.NORTH

	var course: Course = _build(level)

	var ground: MeshInstance3D = course.get_node(^"Floor")
	var walls: MeshInstance3D = course.get_node(^"Walls")
	assert_int(ground.cast_shadow).is_equal(GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	assert_int(walls.cast_shadow).is_equal(GeometryInstance3D.SHADOW_CASTING_SETTING_ON)


func test_the_floor_and_the_ground_have_a_material_each() -> void:
	var course: Course = _build(_row(1))

	var ground: MeshInstance3D = course.get_node(^"Floor")
	assert_object(ground.mesh.surface_get_material(FLOOR_SURFACE)).is_same(
		LevelCourseBuilder.FLOOR_MATERIAL
	)
	assert_object(ground.mesh.surface_get_material(GROUND_SURFACE)).is_same(
		LevelCourseBuilder.GROUND_MATERIAL
	)


func test_nothing_is_built_where_the_level_has_nothing() -> void:
	var empty: Course = _build(LevelData.new())

	assert_int(empty.get_child_count()).is_equal(0)
	assert_object(empty.tee).is_null()
	# A level without walls has no walls surface.
	assert_object(_build(_row(2)).get_node_or_null(^"Walls")).is_null()


func test_a_tile_stands_on_its_cell_at_the_height_of_its_layer() -> void:
	var level := LevelData.new()
	level.layers.append(LevelLayer.new())
	level.layers.append(LevelLayer.new())
	level.set_tile(2, Vector2i(3, -1), LevelTile.new(&"floor"))

	var course: Course = await _in_tree(_build(level))

	var top: Vector3 = _floor_below(course, Vector3(3 * TILE, 1.0, -TILE))
	assert_float(top.y).is_equal_approx(2 * STEP, TOLERANCE)
	# The occlusion grid knows the same: a line straight up from just under the floor is
	# cut, one from just over it is not, and beside the tile nothing stands.
	var occluders: OcclusionGrid = course.occlusion_grid
	var on_top := Vector3(3 * TILE, 2 * STEP, -TILE)
	assert_bool(occluders.hides(on_top + Vector3.DOWN * 0.005, Vector3.UP, -1.0)).is_true()
	assert_bool(occluders.hides(on_top + Vector3.UP * 0.005, Vector3.UP, -1.0)).is_false()
	assert_bool(occluders.hides(Vector3(4 * TILE, -0.5, -TILE), Vector3.UP, -1.0)).is_false()
	assert_bool(_has_floor_below(course, Vector3(3 * TILE + TILE * 0.6, 1.0, -TILE))).is_false()


func test_the_tee_and_the_cup_stand_in_the_middle_of_their_tiles() -> void:
	var level: LevelData = _row(3)
	level.set_tile(0, Vector2i(0, 0), LevelTile.new(&"tee"))
	level.set_tile(0, Vector2i(2, 0), LevelTile.new(&"cup"))

	var course: Course = _build(level)

	assert_vector(course.tee.position).is_equal_approx(Vector3.ZERO, Vector3.ONE * TOLERANCE)
	assert_vector(course.cup.position).is_equal_approx(
		Vector3(2 * TILE, 0.0, 0.0), Vector3.ONE * TOLERANCE
	)


func test_a_second_cup_tile_is_plain_floor() -> void:
	var level: LevelData = _row(1)
	level.set_tile(0, Vector2i(1, 0), LevelTile.new(&"cup"))
	level.set_tile(0, Vector2i(2, 0), LevelTile.new(&"cup"))

	var course: Course = await _in_tree(_build(level))

	assert_vector(course.cup.position).is_equal_approx(
		Vector3(TILE, 0.0, 0.0), Vector3.ONE * TOLERANCE
	)
	assert_float(_floor_below(course, Vector3(2 * TILE, 1.0, 0.0)).y).is_equal_approx(
		0.0, TOLERANCE
	)


func test_the_cup_is_an_open_pocket_as_deep_as_the_cup() -> void:
	var level: LevelData = _row(1)
	level.set_tile(0, Vector2i.ZERO, LevelTile.new(&"cup"))

	var course: Course = await _in_tree(_build(level))

	var bottom: Vector3 = _floor_below(course, Vector3(0.0, 1.0, 0.0))
	assert_float(bottom.y).is_equal_approx(-course.cup.depth, TOLERANCE)
	var beside: Vector3 = _floor_below(course, Vector3(course.cup.radius + 0.005, 1.0, 0.0))
	assert_float(beside.y).is_equal_approx(0.0, TOLERANCE)


func test_nothing_is_drawn_between_two_tiles_that_touch() -> void:
	var level: LevelData = _row(2)
	level.ground_depth = 4

	var course: Course = _build(level)

	# Six cell sides round the pair, a tile wide and four steps deep.
	assert_float(_area(course, ^"Floor", GROUND_SURFACE)).is_equal_approx(
		6 * TILE * 4 * STEP, TOLERANCE
	)
	assert_float(_area(course, ^"Floor", FLOOR_SURFACE)).is_equal_approx(2 * TILE * TILE, TOLERANCE)


func test_the_ground_goes_down_to_its_depth_below_the_lowest_tile() -> void:
	var level := LevelData.new()
	level.layers.append(LevelLayer.new())
	level.ground_depth = 4
	level.set_tile(1, Vector2i.ZERO, LevelTile.new(&"floor"))

	var mesh: MeshInstance3D = _build(level).get_node(^"Floor")

	assert_float(mesh.get_aabb().position.y).is_equal_approx((1 - 4) * STEP, TOLERANCE)


func test_a_tile_without_ground_is_a_slab_one_step_thick() -> void:
	var level: LevelData = _row(1)
	level.set_ground(Vector2i.ZERO, false)

	var slab: Course = auto_free(_build(level))
	var mesh: MeshInstance3D = slab.get_node(^"Floor")

	assert_float(mesh.get_aabb().position.y).is_equal_approx(-STEP, TOLERANCE)
	# A line of sight passes under the slab, and not through a tile standing on ground.
	var under := Vector3(0.0, -2.0 * STEP, 0.0)
	assert_bool(slab.occlusion_grid.hides(under, Vector3.RIGHT, -1.0)).is_false()
	var block: Course = auto_free(_build(_row(1)))
	assert_bool(block.occlusion_grid.hides(under, Vector3.RIGHT, -1.0)).is_true()


@warning_ignore("unused_parameter")
func test_a_ramp_climbs_along_the_way_it_is_turned(
	tile: StringName,
	turns: int,
	above: Vector2,
	height: float,
	_test_parameters := [
		# Half way up a ramp of one step, and of two; a turned one climbs south (+Z); a long
		# one is half way up at the join of its two cells.
		[&"ramp_1", 0, Vector2(0.0, 0.0), STEP * 0.5],
		[&"ramp_2", 0, Vector2(TILE * 0.45, 0.0), 2 * STEP * 0.95],
		[&"ramp_1", 1, Vector2(0.0, TILE * 0.4), STEP * 0.9],
		[&"ramp_1", -3, Vector2(0.0, TILE * 0.4), STEP * 0.9],
		[&"ramp_long", 0, Vector2(TILE * 0.5, 0.0), STEP * 0.5],
		[&"ramp_long", 0, Vector2(TILE * 1.4, 0.0), STEP * 0.95],
	]
) -> void:
	var level := LevelData.new()
	level.set_tile(0, Vector2i.ZERO, LevelTile.new(tile, turns))

	var course: Course = await _in_tree(_build(level))

	var floor_point: Vector3 = _floor_below(course, Vector3(above.x, 1.0, above.y))
	assert_float(floor_point.y).is_equal_approx(height, TOLERANCE)
	# The occlusion grid follows the slope: a line straight up is cut from just under the
	# floor, and not from just over it.
	var on_floor := Vector3(above.x, height, above.y)
	var occluders: OcclusionGrid = course.occlusion_grid
	assert_bool(occluders.hides(on_floor + Vector3.DOWN * 0.002, Vector3.UP, -1.0)).is_true()
	assert_bool(occluders.hides(on_floor + Vector3.UP * 0.002, Vector3.UP, -1.0)).is_false()


func test_a_walled_edge_stops_the_ball_and_an_open_one_does_not() -> void:
	var level: LevelData = _row(1)
	level.tile_at(0, Vector2i.ZERO).walls = GridSide.NORTH | GridSide.EAST

	var course: Course = await _in_tree(_build(level))

	var start := Vector3(0.0, BALL_RADIUS, 0.0)
	assert_bool(_hits_wall(course, start, Vector3.FORWARD * TILE)).is_true()
	assert_bool(_hits_wall(course, start, Vector3.RIGHT * TILE)).is_true()
	assert_bool(_hits_wall(course, start, Vector3.BACK * TILE)).is_false()
	assert_bool(_hits_wall(course, start, Vector3.LEFT * TILE)).is_false()
	# The occlusion grid has the walls where they stand, and none on the open edges.
	var occluders: OcclusionGrid = course.occlusion_grid
	var low := Vector3(0.0, WALL * 0.5, 0.0)
	assert_bool(occluders.hides(low, Vector3.FORWARD, -0.01)).is_true()
	assert_bool(occluders.hides(low, Vector3.RIGHT, -0.01)).is_true()
	assert_bool(occluders.hides(low, Vector3.BACK, -0.01)).is_false()
	assert_bool(occluders.hides(low, Vector3.LEFT, -0.01)).is_false()
	# An edge that cannot carry a wall has none: a ramp is open at its ends.
	var ramp := LevelData.new()
	ramp.set_tile(0, Vector2i.ZERO, LevelTile.new(&"ramp_1", 0, GridSide.EAST))
	assert_object(_build(ramp).get_node_or_null(^"Walls")).is_null()


func test_walls_that_meet_keep_no_face_between_them() -> void:
	var ring_level: LevelData = _row(1)
	ring_level.tile_at(0, Vector2i.ZERO).walls = GridSide.EVERY_SIDE
	var run_level: LevelData = _row(2)
	run_level.tile_at(0, Vector2i(0, 0)).walls = GridSide.NORTH
	run_level.tile_at(0, Vector2i(1, 0)).walls = GridSide.NORTH

	var ring: Course = _build(ring_level)
	var run: Course = _build(run_level)

	# Round one tile: the tops, and the faces inside and outside the ring. Nothing between
	# the pieces that meet in its corners.
	var inside: float = TILE - 2 * WALL
	var tops: float = TILE * TILE - inside * inside
	assert_float(_area(ring, ^"Walls", 0)).is_equal_approx(
		tops + 4 * TILE * WALL + 4 * inside * WALL, TOLERANCE
	)
	# Along two tiles: one top, two long faces and the two ends. Nothing at the join.
	var length: float = 2 * TILE
	assert_float(_area(run, ^"Walls", 0)).is_equal_approx(
		length * WALL + 2 * length * WALL + 2 * WALL * WALL, TOLERANCE
	)


func test_walls_that_turn_a_corner_join_without_a_gap() -> void:
	# A lane that turns north: the wall along its first tile and the wall up its last tile
	# touch only at a point, on a corner of the tile between them.
	var turn: LevelData = _row(2)
	turn.tile_at(0, Vector2i(0, 0)).walls = GridSide.NORTH
	turn.set_tile(0, Vector2i(1, -1), LevelTile.new(&"floor", 0, GridSide.WEST))
	# The same, with the last tile one step up: its wall does not come down to the other.
	var stepped: LevelData = _row(2)
	stepped.layers.append(LevelLayer.new())
	stepped.tile_at(0, Vector2i(0, 0)).walls = GridSide.NORTH
	stepped.set_tile(1, Vector2i(1, -1), LevelTile.new(&"floor", 0, GridSide.WEST))
	# A ramp that climbs north to a deck: its wall meets the wall along the deck's edge.
	var deck := LevelData.new()
	deck.layers.append(LevelLayer.new())
	deck.set_tile(0, Vector2i(1, 1), LevelTile.new(&"ramp_1", 3, GridSide.WEST))
	deck.set_tile(1, Vector2i(0, 0), LevelTile.new(&"floor", 0, GridSide.SOUTH))
	deck.set_tile(1, Vector2i(1, 0), LevelTile.new(&"floor"))

	var strip: float = TILE * WALL
	var post: float = WALL * WALL
	var slope: float = sqrt(TILE * TILE + STEP * STEP) * WALL
	assert_float(_top_area(_build(turn))).is_equal_approx(2 * strip + post, TOLERANCE * 0.1)
	assert_float(_top_area(_build(stepped))).is_equal_approx(2 * strip, TOLERANCE * 0.1)
	assert_float(_top_area(_build(deck))).is_equal_approx(strip + slope + post, TOLERANCE * 0.1)


func test_the_walls_of_a_ramp_follow_its_slope() -> void:
	var level := LevelData.new()
	level.set_tile(0, Vector2i.ZERO, LevelTile.new(&"ramp_2", 0, GridSide.NORTH))

	var mesh: MeshInstance3D = _build(level).get_node(^"Walls")

	assert_float(mesh.get_aabb().position.y).is_equal_approx(0.0, TOLERANCE)
	assert_float(mesh.get_aabb().end.y).is_equal_approx(2 * STEP + WALL, TOLERANCE)


func test_a_gate_keeps_its_posts_clear_of_its_walls_and_turns_with_its_tile() -> void:
	var walled := LevelData.new()
	walled.set_tile(0, Vector2i.ZERO, LevelTile.new(&"gate", 0, GridSide.NORTH | GridSide.SOUTH))
	var turned := LevelData.new()
	turned.set_tile(0, Vector2i.ZERO, LevelTile.new(&"gate", 1))

	var course: Course = await _in_tree(_build(turned))

	# The tops only: two lane walls, and two posts from them to the opening.
	var post: float = (TILE - OPENING) * 0.5 - WALL
	assert_float(_top_area(_build(walled))).is_equal_approx(
		2 * TILE * WALL + 2 * post * WALL, TOLERANCE
	)
	# Turned, the fairway runs north to south and the posts stand east and west of it.
	var side := Vector3(TILE * 0.4, BALL_RADIUS, -TILE * 0.4)
	assert_bool(_hits_wall(course, side, Vector3.BACK * TILE * 0.8)).is_true()
	var middle := Vector3(0.0, BALL_RADIUS, -TILE * 0.4)
	assert_bool(_hits_wall(course, middle, Vector3.BACK * TILE * 0.8)).is_false()


func test_a_tile_the_tileset_does_not_know_is_left_out() -> void:
	var level: LevelData = _row(1)
	level.set_tile(0, Vector2i(1, 0), LevelTile.new(&"moat"))

	var course: Course = _build(level)

	assert_float(_area(course, ^"Floor", FLOOR_SURFACE)).is_equal_approx(TILE * TILE, TOLERANCE)


func test_the_bounds_hold_the_floors_and_the_walls_and_the_ball_is_lost_below_them() -> void:
	var level: LevelData = _row(3)
	level.tile_at(0, Vector2i.ZERO).walls = GridSide.WEST

	var course: Course = _build(level)
	var bounds: AABB = course.playing_bounds

	assert_float(bounds.position.y).is_equal_approx(0.0, TOLERANCE)
	assert_float(bounds.end.y).is_equal_approx(WALL, TOLERANCE)
	assert_float(bounds.position.x).is_equal_approx(-TILE * 0.5, TOLERANCE)
	assert_float(bounds.end.x).is_equal_approx(TILE * 2.5, TOLERANCE)
	# The ball is lost a margin below the lowest floor.
	assert_float(course.out_of_bounds_height).is_equal_approx(
		-LevelCourseBuilder.OUT_OF_BOUNDS_MARGIN, TOLERANCE
	)


## A row of floor tiles on layer 0, from the origin towards the east.
func _row(length: int) -> LevelData:
	var level := LevelData.new()
	for x: int in length:
		level.set_tile(0, Vector2i(x, 0), LevelTile.new(&"floor"))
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


func _area(course: Course, surface_path: NodePath, surface: int) -> float:
	var mesh_instance: MeshInstance3D = course.get_node(surface_path)
	var corners: PackedVector3Array = mesh_instance.mesh.surface_get_arrays(surface)[
		Mesh.ARRAY_VERTEX
	]
	var area: float = 0.0
	for index: int in range(0, corners.size(), 3):
		area += _triangle_area(corners, index)
	return area


## The area of the walls' faces that look up: their tops.
func _top_area(course: Course) -> float:
	var mesh_instance: MeshInstance3D = course.get_node(^"Walls")
	var corners: PackedVector3Array = mesh_instance.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = mesh_instance.mesh.surface_get_arrays(0)[Mesh.ARRAY_NORMAL]
	var area: float = 0.0
	for index: int in range(0, corners.size(), 3):
		if normals[index].y > 0.5:
			area += _triangle_area(corners, index)
	return area


func _triangle_area(corners: PackedVector3Array, index: int) -> float:
	var first: Vector3 = corners[index]
	return (corners[index + 1] - first).cross(corners[index + 2] - first).length() * 0.5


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
