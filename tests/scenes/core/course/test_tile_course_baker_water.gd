extends GdUnitTestSuite
## TileCourseBaker and water tiles: a water tile has no floor, its cell holds the ground
## up to the water, its layer gets a water that reflects the hole, and the bounds hold it.
## What a water is made of is checked in test_tile_water_baker.gd.

const LIBRARY: CourseTileLibrary = preload("res://resources/core/tile_libraries/course_tiles.tres")
const TILE: float = 0.25
const WATER_DEPTH: float = 0.03
const TOLERANCE: float = 0.0005
const FLOOR_SURFACE: int = 0
const GROUND_SURFACE: int = 1


func test_a_water_tile_has_no_floor_and_its_layer_gets_a_water() -> void:
	var level: LevelData = _row(2)
	level.set_tile(0, Vector2i(1, 0), LevelTile.new(&"water"))

	var course: Course = _bake(level)

	assert_float(_floor_area(course)).is_equal_approx(TILE * TILE, TOLERANCE)
	assert_array(course.waters).has_size(1)
	assert_object(course.waters[0].get_parent()).is_same(course)
	assert_float(course.waters[0].mesh.get_aabb().position.y).is_equal_approx(
		-WATER_DEPTH, TOLERANCE
	)


func test_a_level_without_water_tiles_has_no_water() -> void:
	assert_array(_bake(_row(2)).waters).is_empty()


func test_the_ground_shows_between_a_floor_and_the_water_only_above_the_water() -> void:
	var level: LevelData = _row(2)
	level.set_tile(0, Vector2i(1, 0), LevelTile.new(&"water"))

	var course: Course = _bake(level)

	# The side the floor shows towards the water, on the line between the two cells.
	var lowest: float = 0.0
	var found: int = 0
	var mesh: Mesh = (course.get_node(^"Floor") as MeshInstance3D).mesh
	var corners: PackedVector3Array = mesh.surface_get_arrays(GROUND_SURFACE)[Mesh.ARRAY_VERTEX]
	for index: int in range(0, corners.size(), 3):
		var is_between: bool = true
		for corner: int in 3:
			is_between = is_between and absf(corners[index + corner].x - TILE * 0.5) < TOLERANCE
		if is_between:
			found += 1
			for corner: int in 3:
				lowest = minf(lowest, corners[index + corner].y)
	assert_int(found).is_greater(0)
	assert_float(lowest).is_equal_approx(-WATER_DEPTH, TOLERANCE)


func test_the_water_reflects_the_floors_and_the_walls() -> void:
	var level: LevelData = _row(2)
	level.tile_at(0, Vector2i.ZERO).walls = GridSide.WEST
	level.set_tile(0, Vector2i(1, 0), LevelTile.new(&"water"))

	var course: Course = _bake(level)

	(
		assert_array(course.waters[0].reflected)
		. contains_exactly(
			[
				(course.get_node(^"Floor") as MeshInstance3D).mesh,
				(course.get_node(^"Walls") as MeshInstance3D).mesh,
			]
		)
	)


func test_the_blocks_cast_a_shadow_only_in_a_hole_with_water() -> void:
	var with_water: LevelData = _row(1)
	with_water.set_tile(0, Vector2i(1, 0), LevelTile.new(&"water"))

	var dry_ground: MeshInstance3D = _bake(_row(2)).get_node(^"Floor")
	var ground: MeshInstance3D = _bake(with_water).get_node(^"Floor")

	assert_int(dry_ground.cast_shadow).is_equal(GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	assert_int(ground.cast_shadow).is_equal(GeometryInstance3D.SHADOW_CASTING_SETTING_ON)


func test_the_sensor_of_water_over_open_ground_stays_inside_its_slab() -> void:
	var level := LevelData.new()
	level.set_tile(0, Vector2i.ZERO, LevelTile.new(&"floor"))
	while level.layers.size() < 4:
		level.layers.append(LevelLayer.new())
	level.set_tile(3, Vector2i.ZERO, LevelTile.new(&"water"))
	level.set_ground(Vector2i.ZERO, false)

	var box: AABB = _bake(level).waters[0].sensor_boxes[0]

	# The slab is one step thick under the floors of its layer: 2 steps up.
	assert_float(box.position.y).is_equal_approx(0.125, TOLERANCE)


func test_the_bounds_hold_the_water() -> void:
	var level: LevelData = _row(1)
	level.set_tile(0, Vector2i(1, 0), LevelTile.new(&"water"))

	var bounds: AABB = _bake(level).playing_bounds

	assert_float(bounds.end.x).is_equal_approx(TILE * 1.5, TOLERANCE)
	assert_float(bounds.position.y).is_equal_approx(-WATER_DEPTH, TOLERANCE)


## A row of floor tiles on layer 0, from the origin towards the east.
func _row(length: int) -> LevelData:
	var level := LevelData.new()
	for x: int in length:
		level.set_tile(0, Vector2i(x, 0), LevelTile.new(&"floor"))
	return level


func _bake(level: LevelData) -> Course:
	var course: Course = TileCourseBaker.new(LIBRARY).bake(level)
	auto_free(course)
	return course


## The area of the floors of [param course].
func _floor_area(course: Course) -> float:
	var mesh: Mesh = (course.get_node(^"Floor") as MeshInstance3D).mesh
	var corners: PackedVector3Array = mesh.surface_get_arrays(FLOOR_SURFACE)[Mesh.ARRAY_VERTEX]
	var area: float = 0.0
	for index: int in range(0, corners.size(), 3):
		var first: Vector3 = corners[index + 1] - corners[index]
		area += first.cross(corners[index + 2] - corners[index]).length() * 0.5
	return area
