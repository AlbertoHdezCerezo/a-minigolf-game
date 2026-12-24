extends GdUnitTestSuite
## LevelWaterBuilder: the water tiles of a level become one water for each layer that holds
## some, at the height of the water, with a mesh whose cells know their shore, a sensor
## under the surface and the cells the reflection may show on.

const TILE: float = 0.25
const STEP: float = 0.0625
const DEPTH: float = 0.03
const TOLERANCE: float = 0.0005
## Where the blocks of these waters go down to: further than the sensor does.
const UNDERSIDE: float = -1.0
const EVERY_SHORE: int = 255
## The flags of the east side and of the two corners beside it.
const EAST: int = 2
const NORTH_EAST: int = 16
const SOUTH_EAST: int = 32

var _builder: LevelWaterBuilder


func before_test() -> void:
	_builder = LevelWaterBuilder.new(CourseGridData.new())


func test_a_level_without_water_has_no_waters() -> void:
	assert_array(_waters()).is_empty()


func test_each_layer_that_holds_water_gets_one_water() -> void:
	_builder.add(0, Vector2i.ZERO, UNDERSIDE)
	_builder.add(0, Vector2i(5, 5), UNDERSIDE)
	_builder.add(2, Vector2i.ZERO, UNDERSIDE)

	assert_array(_waters()).has_size(2)


func test_the_water_lies_a_little_under_the_floors_of_its_layer() -> void:
	_builder.add(2, Vector2i.ZERO, UNDERSIDE)

	var water: Water = _waters()[0]

	assert_float(_builder.height(2)).is_equal_approx(2.0 * STEP - DEPTH, TOLERANCE)
	assert_float(water.mesh.get_aabb().position.y).is_equal_approx(2.0 * STEP - DEPTH, TOLERANCE)
	assert_float(water.mesh.get_aabb().size.y).is_equal_approx(0.0, TOLERANCE)


func test_the_mesh_covers_the_cells_of_the_water_and_no_more() -> void:
	_builder.add(0, Vector2i(1, 0), UNDERSIDE)
	_builder.add(0, Vector2i(2, 0), UNDERSIDE)

	var box: AABB = _waters()[0].mesh.get_aabb()

	assert_float(box.position.x).is_equal_approx(TILE * 0.5, TOLERANCE)
	assert_float(box.end.x).is_equal_approx(TILE * 2.5, TOLERANCE)
	assert_float(box.position.z).is_equal_approx(-TILE * 0.5, TOLERANCE)
	assert_float(box.end.z).is_equal_approx(TILE * 0.5, TOLERANCE)


func test_a_cell_alone_has_a_shore_on_every_side_and_corner() -> void:
	_builder.add(0, Vector2i.ZERO, UNDERSIDE)

	for shore: Vector2 in _shores(_waters()[0]):
		assert_int(roundi(shore.x)).is_equal(EVERY_SHORE)


func test_a_cell_has_no_shore_towards_the_water_beside_it() -> void:
	_builder.add(0, Vector2i.ZERO, UNDERSIDE)
	_builder.add(0, Vector2i(1, 0), UNDERSIDE)

	var water: Water = _waters()[0]
	var places: PackedVector3Array = water.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var shores: PackedVector2Array = _shores(water)

	# The first cell is the western one: its east side is water, the corners beside it not.
	for index: int in shores.size():
		if places[index].x < TILE * 0.5 - TOLERANCE:
			assert_int(roundi(shores[index].x)).is_equal(EVERY_SHORE & ~EAST)
			assert_int(roundi(shores[index].x) & (NORTH_EAST | SOUTH_EAST)).is_equal(
				NORTH_EAST | SOUTH_EAST
			)


func test_the_shore_is_further_in_the_middle_of_wide_water() -> void:
	for x: int in 4:
		for y: int in 4:
			_builder.add(0, Vector2i(x, y), UNDERSIDE)

	var water: Water = _waters()[0]
	var places: PackedVector3Array = water.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var shores: PackedVector2Array = _shores(water)
	var middle := Vector3(TILE * 1.5, 0.0, TILE * 1.5)

	for index: int in shores.size():
		var place := Vector3(places[index].x, 0.0, places[index].z)
		if place.distance_to(middle) < TOLERANCE:
			assert_float(shores[index].y).is_equal_approx(2.0, TOLERANCE)
		if absf(places[index].x + TILE * 0.5) < TOLERANCE:
			assert_float(shores[index].y).is_equal_approx(0.0, TOLERANCE)


func test_the_sensor_is_one_box_under_each_run_of_cells() -> void:
	_builder.add(0, Vector2i(0, 0), UNDERSIDE)
	_builder.add(0, Vector2i(1, 0), UNDERSIDE)
	_builder.add(0, Vector2i(1, 1), UNDERSIDE)

	var boxes: Array[AABB] = _waters()[0].sensor_boxes

	assert_array(boxes).has_size(2)
	var inset: float = LevelWaterBuilder.SENSOR_INSET
	# The run of two cells: as long as both, and its top is the surface.
	assert_float(boxes[0].size.x).is_equal_approx(TILE * 2.0 - inset * 2.0, TOLERANCE)
	assert_float(boxes[0].end.y).is_equal_approx(-DEPTH, TOLERANCE)
	assert_float(boxes[1].position.x).is_equal_approx(TILE * 0.5 + inset, TOLERANCE)


func test_the_sensor_stops_at_the_underside_of_a_thin_block() -> void:
	_builder.add(0, Vector2i(0, 0), -DEPTH - 0.04)
	_builder.add(0, Vector2i(1, 0), UNDERSIDE)

	var boxes: Array[AABB] = _waters()[0].sensor_boxes

	# Two blocks that go down differently are two boxes, each as deep as its block lets it.
	assert_array(boxes).has_size(2)
	assert_float(boxes[0].position.y).is_equal_approx(-DEPTH - 0.04, TOLERANCE)
	assert_float(boxes[1].size.y).is_equal_approx(LevelWaterBuilder.SENSOR_DEPTH, TOLERANCE)


func test_the_cells_are_kept_with_a_ring_of_dry_cells_round_them() -> void:
	_builder.add(0, Vector2i(2, 3), UNDERSIDE)
	_builder.add(0, Vector2i(3, 3), UNDERSIDE)

	var water: Water = _waters()[0]
	var image: Image = water.cells.get_image()

	assert_vector(image.get_size()).is_equal(Vector2i(4, 3))
	assert_float(image.get_pixel(1, 1).r).is_equal_approx(1.0, TOLERANCE)
	assert_float(image.get_pixel(2, 1).r).is_equal_approx(1.0, TOLERANCE)
	assert_float(image.get_pixel(0, 1).r).is_equal_approx(0.0, TOLERANCE)
	assert_float(image.get_pixel(1, 0).r).is_equal_approx(0.0, TOLERANCE)
	assert_vector(water.cells_region.position).is_equal_approx(
		Vector2(TILE * 0.5, TILE * 1.5), Vector2.ONE * TOLERANCE
	)
	assert_vector(water.cells_region.size).is_equal_approx(
		Vector2(TILE * 4.0, TILE * 3.0), Vector2.ONE * TOLERANCE
	)


func test_a_water_reflects_the_meshes_it_is_given() -> void:
	_builder.add(0, Vector2i.ZERO, UNDERSIDE)
	var mesh := BoxMesh.new()

	var water: Water = _builder.waters([mesh])[0]
	auto_free(water)

	assert_array(water.reflected).contains_exactly([mesh])


func _waters() -> Array[Water]:
	var waters: Array[Water] = _builder.waters([])
	for water: Water in waters:
		auto_free(water)
	return waters


func _shores(water: Water) -> PackedVector2Array:
	return water.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
