extends GdUnitTestSuite
## The baked Tower Stair: its floor and walls are on their layers with one shape each, walls
## edge the fairway everywhere but the kicker, the bounds cover the playing surfaces, and the
## cup's pocket is open where the layout puts it, and the committed bake is the source's latest.
## LVL-01, LVL-02, LVL-04, LVL-05, SCN-01, SCN-03, FLOW-04, BALL-05, ARC-05.

const Fairway := preload("res://tests/scenes/core/course/test_prototype_level_fixture.gd")
const LEVEL_SCENE: String = "res://scenes/core/course/prototype_level.tscn"
const SOURCE_SCENE: String = "res://scenes/core/course/prototype_level_csg.tscn"
const LAYOUT: LevelLayoutData = preload("res://resources/core/levels/prototype_level_layout.tres")
const APART: Vector3 = Vector3(10.0, 0.0, 0.0)
const FRESH_BAKE: String = "user://test_prototype_level.tscn"
const WALLS_PHYSICS: PhysicsMaterial = preload("res://scenes/core/course/walls_physics.tres")
const BALL_RADIUS: float = 0.021
## Steps along the fairway between two checks of its walls.
const WALL_CHECK_STEP: float = 0.05
## The broad tee deck is the widest part of the fairway between walls.
const WALL_REACH: float = 0.25
## Sideways from the kicker, a ray this long reaches no other part of the hole.
const KICKER_REACH: float = 0.18
const ISLAND_CENTER: Vector3 = Vector3(-0.7154, 0.14, -0.63)
const ISLAND_HALF_SIZE: float = 0.14
const TOLERANCE: float = 0.001
## The tee deck's floor, the highest of the hole, and how far the walls stand above a floor.
const TEE_DECK_HEIGHT: float = 0.616
const WALL_HEIGHT: float = 0.0378
## The middle of the tee deck's back edge, behind the tee.
const TEE_BACK: Vector3 = Vector3(0.0, 0.0, -0.98)
## A point on each side of the tee deck, beside the mouth of the fairway.
const TEE_DECK_SIDES: Array[Vector3] = [Vector3(-0.2, 0.0, -0.815), Vector3(-0.2, 0.0, -1.145)]
## How far below the lowest deck the ball is lost.
const OUT_OF_BOUNDS_MARGIN: float = 0.25
## Each square corner, with its two outer sides: the fairway comes in and goes out by the others.
const SQUARE_CORNERS: Dictionary[Vector3, Array] = {
	Vector3(-1.022, 0.0, 0.0): [Vector3.LEFT, Vector3.BACK],
	Vector3(0.0, 0.0, -0.63): [Vector3.RIGHT, Vector3.FORWARD],
}
const SIDES: Array[Vector3] = [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]
## Two bake platforms may round a vertex differently in its last bits.
const BAKE_TOLERANCE: float = 0.00001

var _course: Course


func before_test() -> void:
	_course = (load(LEVEL_SCENE) as PackedScene).instantiate()
	add_child(_course)
	auto_free(_course)
	# Shapes added to the tree answer queries after a physics frame (#21).
	await get_tree().physics_frame


func test_the_floor_is_one_shape_on_the_ground_layer() -> void:
	var body: StaticBody3D = _course.get_node(^"Floor/Body")

	assert_int(body.collision_layer).is_equal(Course.GROUND_LAYER)
	assert_int(_shape_count(body)).is_equal(1)


func test_the_walls_are_one_lively_shape_on_the_walls_layer() -> void:
	var body: StaticBody3D = _course.get_node(^"Walls/Body")

	assert_int(body.collision_layer).is_equal(Course.WALLS_LAYER)
	assert_int(_shape_count(body)).is_equal(1)
	assert_object(body.physics_material_override).is_same(WALLS_PHYSICS)


func test_walls_edge_both_sides_of_the_fairway_up_to_the_kicker() -> void:
	var unwalled: Array[String] = []
	var distance: float = WALL_CHECK_STEP
	while distance < Fairway.KICKER_START - WALL_CHECK_STEP:
		if Fairway.is_at_corner(distance):
			distance += WALL_CHECK_STEP
			continue
		for side: float in [-1.0, 1.0]:
			if not _has_wall_beside(distance, side, WALL_REACH):
				unwalled.append("%.2f m, side %d" % [distance, side])
		distance += WALL_CHECK_STEP

	assert_array(unwalled).is_empty()


func test_a_wall_stands_behind_the_tee() -> void:
	var start: Vector3 = _floor_below(TEE_BACK + Vector3.LEFT * 0.1) + Vector3.UP * BALL_RADIUS

	assert_bool(_hits_wall(start, Vector3.RIGHT * WALL_REACH)).is_true()


func test_walls_close_the_tee_deck_on_both_sides_of_the_fairways_mouth() -> void:
	for side: Vector3 in TEE_DECK_SIDES:
		var start: Vector3 = _floor_below(side) + Vector3.UP * BALL_RADIUS

		assert_bool(_hits_wall(start, Vector3.LEFT * WALL_REACH)).is_true()


func test_walls_close_the_outer_sides_of_the_square_corners() -> void:
	for corner: Vector3 in SQUARE_CORNERS:
		var start: Vector3 = _floor_below(corner) + Vector3.UP * BALL_RADIUS
		for side: Vector3 in SIDES:
			var is_outer: bool = SQUARE_CORNERS[corner].has(side)
			(
				assert_bool(_hits_wall(start, side * WALL_REACH))
				. override_failure_message("corner %s, side %s" % [corner, side])
				. is_equal(is_outer)
			)


func test_the_kicker_has_no_walls() -> void:
	var walled: Array[String] = []
	var distance: float = Fairway.KICKER_START + WALL_CHECK_STEP
	while distance < Fairway.length():
		for side: float in [-1.0, 1.0]:
			if _has_wall_beside(distance, side, KICKER_REACH):
				walled.append("%.2f m, side %d" % [distance, side])
		distance += WALL_CHECK_STEP

	assert_array(walled).is_empty()


func test_the_island_is_walled_on_three_sides_and_open_towards_the_kicker() -> void:
	var start: Vector3 = ISLAND_CENTER + Vector3.UP * BALL_RADIUS
	var reach: float = ISLAND_HALF_SIZE + 0.05

	assert_bool(_hits_wall(start, Vector3.LEFT * reach)).is_true()
	assert_bool(_hits_wall(start, Vector3.FORWARD * reach)).is_true()
	assert_bool(_hits_wall(start, Vector3.BACK * reach)).is_true()
	assert_bool(_hits_wall(start, Vector3.RIGHT * reach)).is_false()


func test_the_tee_sits_where_the_layout_puts_it_on_the_tee_deck() -> void:
	var tee: Tee = _course.tee

	assert_vector(tee.global_position).is_equal_approx(LAYOUT.tee_position, Vector3.ONE * TOLERANCE)
	assert_float(tee.global_position.y).is_equal_approx(TEE_DECK_HEIGHT, TOLERANCE)
	assert_float(_floor_below(tee.global_position).y).is_equal_approx(
		tee.global_position.y, TOLERANCE
	)


func test_the_cup_sits_where_the_layout_puts_it() -> void:
	assert_vector(_course.cup.global_position).is_equal_approx(
		LAYOUT.cup_position, Vector3.ONE * TOLERANCE
	)


func test_the_cup_is_an_open_pocket_as_deep_as_the_cup() -> void:
	var cup: Cup = _course.cup
	var bottom: Vector3 = _floor_below(cup.global_position)

	assert_float(bottom.y).is_equal_approx(cup.global_position.y - cup.depth, TOLERANCE)
	assert_bool(cup.holds(bottom + Vector3.UP * BALL_RADIUS)).is_true()


func test_the_green_is_whole_just_outside_the_cup() -> void:
	var cup: Cup = _course.cup
	var beside: Vector3 = cup.global_position + Vector3.BACK * (cup.radius + 0.005)

	assert_float(_floor_below(beside).y).is_equal_approx(cup.global_position.y, TOLERANCE)


func test_a_bake_places_the_tee_and_cuts_the_pocket_where_a_new_layout_puts_them() -> void:
	var source: CourseBaker = (load(SOURCE_SCENE) as PackedScene).instantiate()
	source.baked_path = FRESH_BAKE
	source.layout = LevelLayoutData.new()
	source.layout.cup_position = LAYOUT.cup_position + Vector3.BACK * 0.05
	source.layout.tee_position = LAYOUT.tee_position + Vector3.BACK * 0.05
	add_child(source)
	auto_free(source)
	await get_tree().process_frame

	assert_int(await source.bake()).is_equal(OK)
	var fresh: Course = auto_free(
		(
			(ResourceLoader.load(FRESH_BAKE, "", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene)
			. instantiate()
		)
	)
	# Apart from the committed bake, which shares the world.
	fresh.position = APART
	add_child(fresh)
	await get_tree().physics_frame
	assert_object(fresh.tee).is_not_null()
	assert_vector(fresh.tee.position).is_equal_approx(
		source.layout.tee_position, Vector3.ONE * TOLERANCE
	)
	var cup: Cup = fresh.cup
	assert_vector(cup.position).is_equal_approx(source.layout.cup_position, Vector3.ONE * TOLERANCE)
	var bottom: Vector3 = _floor_below(cup.global_position)
	assert_float(bottom.y).is_equal_approx(cup.global_position.y - cup.depth, TOLERANCE)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FRESH_BAKE))


func test_the_playing_bounds_reach_from_the_lowest_deck_to_the_top_of_the_tee_walls() -> void:
	var bounds: AABB = _course.playing_bounds

	assert_float(bounds.position.y).is_equal_approx(0.0, TOLERANCE)
	assert_float(bounds.end.y).is_equal_approx(TEE_DECK_HEIGHT + WALL_HEIGHT, TOLERANCE)


func test_the_playing_bounds_cover_the_fairway_and_the_island() -> void:
	var outside: Array[String] = []
	var distance: float = 0.0
	while distance <= Fairway.length():
		# The bank corners cut away the outer edge of their squares.
		var laterals: Array[float] = [0.0]
		if not Fairway.is_at_corner(distance):
			laterals.append_array([-Fairway.HALF_PLAY, Fairway.HALF_PLAY])
		for lateral: float in laterals:
			var point: Vector3 = _floor_below(Fairway.point(distance, lateral))
			if not _course.playing_bounds.grow(TOLERANCE).has_point(point):
				outside.append("%.2f m, %.2f m" % [distance, lateral])
		distance += WALL_CHECK_STEP

	assert_array(outside).is_empty()
	assert_bool(_course.playing_bounds.has_point(ISLAND_CENTER)).is_true()


func test_the_ball_is_lost_a_margin_below_the_lowest_deck() -> void:
	assert_float(_course.out_of_bounds_height).is_equal_approx(
		_course.playing_bounds.position.y - OUT_OF_BOUNDS_MARGIN, TOLERANCE
	)


## Catches a source edited without baking again.
func test_the_committed_course_is_the_latest_bake_of_its_source() -> void:
	var source: CourseBaker = (load(SOURCE_SCENE) as PackedScene).instantiate()
	source.baked_path = FRESH_BAKE
	add_child(source)
	auto_free(source)
	await get_tree().process_frame  # CSG builds its shapes on the next frame

	assert_int(await source.bake()).is_equal(OK)
	var fresh: Course = auto_free(
		(
			(ResourceLoader.load(FRESH_BAKE, "", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene)
			. instantiate()
		)
	)
	for surface: NodePath in [^"Floor", ^"Walls"]:
		assert_float(_largest_gap(_faces(fresh, surface), _faces(_course, surface))).is_less(
			BAKE_TOLERANCE
		)
	var fresh_bounds: AABB = fresh.playing_bounds
	var bounds: AABB = _course.playing_bounds
	assert_float(fresh_bounds.position.distance_to(bounds.position)).is_less(BAKE_TOLERANCE)
	assert_float(fresh_bounds.end.distance_to(bounds.end)).is_less(BAKE_TOLERANCE)
	assert_float(fresh.out_of_bounds_height).is_equal_approx(
		_course.out_of_bounds_height, BAKE_TOLERANCE
	)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FRESH_BAKE))


func _shape_count(body: StaticBody3D) -> int:
	return (
		body.get_children().filter(func(node: Node) -> bool: return node is CollisionShape3D).size()
	)


## The farthest apart two matching vertices are, or INF when the meshes differ in size.
func _largest_gap(first: PackedVector3Array, second: PackedVector3Array) -> float:
	if first.size() != second.size():
		return INF
	var largest: float = 0.0
	for index: int in first.size():
		largest = maxf(largest, first[index].distance_to(second[index]))
	return largest


func _faces(course: Course, surface: NodePath) -> PackedVector3Array:
	var mesh_instance: MeshInstance3D = course.get_node(surface)
	return mesh_instance.mesh.get_faces()


## Whether a wall stands within `reach` to one side of the fairway, at ball height.
func _has_wall_beside(distance: float, side: float, reach: float) -> bool:
	var start: Vector3 = _floor_below(Fairway.point(distance)) + Vector3.UP * BALL_RADIUS
	return _hits_wall(start, Fairway.side(distance) * side * reach)


func _hits_wall(start: Vector3, motion: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(start, start + motion, Course.WALLS_LAYER)
	return not _course.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## The top of the floor under `point`.
func _floor_below(point: Vector3) -> Vector3:
	var from: Vector3 = Vector3(point.x, 2.0, point.z)
	var hit: Dictionary = Fairway.surface_below(_course.get_world_3d().direct_space_state, from)
	if hit.is_empty():
		return Vector3(point.x, -INF, point.z)
	var position: Vector3 = hit["position"]
	return position
