extends GdUnitTestSuite
## TileHoleBuilder and water tiles: a water tile has no floor, its cell holds the ground
## up to the water, its layer gets a water that reflects the hole, and the bounds hold it.
## What a water is made of is checked in test_tile_water_baker.gd.

const LIBRARY: CourseTileLibrary = preload("res://resources/core/tile_libraries/course_tiles.tres")
const TILE: float = 0.25
const WATER_DEPTH: float = 0.03
const TOLERANCE: float = 0.0005
const FLOOR_SURFACE: int = 0
const GROUND_SURFACE: int = 1


func test_a_water_tile_has_no_floor_and_its_layer_gets_a_water() -> void:
	var hole: HoleData = _row(2)
	hole.set_tile(0, Vector2i(1, 0), HoleTile.new(&"water"))

	var build: HoleBuild = _bake(hole)

	assert_float(_floor_area(build)).is_equal_approx(TILE * TILE, TOLERANCE)
	assert_array(build.waters).has_size(1)
	assert_object(build.waters[0].get_parent()).is_same(build)
	assert_float(build.waters[0].mesh.get_aabb().position.y).is_equal_approx(
		-WATER_DEPTH, TOLERANCE
	)


func test_the_layer_in_focus_reaches_the_waters() -> void:
	var hole: HoleData = _row(2)
	hole.set_tile(0, Vector2i(1, 0), HoleTile.new(&"water"))
	var build: HoleBuild = _bake(hole)
	add_child(build)

	build.focus_layer(3)

	var surface: MeshInstance3D = build.waters[0].get_node("%Surface")
	assert_float(surface.get_instance_shader_parameter(&"focused_layer")).is_equal(3.0)


func test_a_hole_without_water_tiles_has_no_water() -> void:
	assert_array(_bake(_row(2)).waters).is_empty()


func test_the_ground_shows_between_a_floor_and_the_water_only_above_the_water() -> void:
	var hole: HoleData = _row(2)
	hole.set_tile(0, Vector2i(1, 0), HoleTile.new(&"water"))

	var build: HoleBuild = _bake(hole)

	# The side the floor shows towards the water, on the line between the two cells.
	var lowest: float = 0.0
	var found: int = 0
	var mesh: Mesh = (build.get_node(^"Floor") as MeshInstance3D).mesh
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
	var hole: HoleData = _row(2)
	hole.tile_at(0, Vector2i.ZERO).walls = GridSide.WEST
	hole.set_tile(0, Vector2i(1, 0), HoleTile.new(&"water"))

	var build: HoleBuild = _bake(hole)

	(
		assert_array(build.waters[0].reflected)
		. contains_exactly(
			[
				(build.get_node(^"Floor") as MeshInstance3D).mesh,
				(build.get_node(^"Walls") as MeshInstance3D).mesh,
			]
		)
	)


func test_the_blocks_cast_a_shadow_only_in_a_hole_with_water() -> void:
	var with_water: HoleData = _row(1)
	with_water.set_tile(0, Vector2i(1, 0), HoleTile.new(&"water"))

	var dry_ground: MeshInstance3D = _bake(_row(2)).get_node(^"Floor")
	var ground: MeshInstance3D = _bake(with_water).get_node(^"Floor")

	assert_int(dry_ground.cast_shadow).is_equal(GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	assert_int(ground.cast_shadow).is_equal(GeometryInstance3D.SHADOW_CASTING_SETTING_ON)


func test_the_sensor_of_water_over_open_ground_stays_inside_its_slab() -> void:
	var hole := HoleData.new()
	hole.set_tile(0, Vector2i.ZERO, HoleTile.new(&"floor"))
	while hole.layers.size() < 4:
		hole.layers.append(HoleLayer.new())
	hole.set_tile(3, Vector2i.ZERO, HoleTile.new(&"water"))
	hole.set_ground(Vector2i.ZERO, false)

	var box: AABB = _bake(hole).waters[0].sensor_boxes[0]

	# The slab is one step thick under the floors of its layer: 2 steps up.
	assert_float(box.position.y).is_equal_approx(0.125, TOLERANCE)


func test_the_bounds_hold_the_water() -> void:
	var hole: HoleData = _row(1)
	hole.set_tile(0, Vector2i(1, 0), HoleTile.new(&"water"))

	var bounds: AABB = _bake(hole).playing_bounds

	assert_float(bounds.end.x).is_equal_approx(TILE * 1.5, TOLERANCE)
	assert_float(bounds.position.y).is_equal_approx(-WATER_DEPTH, TOLERANCE)


## A row of floor tiles on layer 0, from the origin towards the east.
func _row(length: int) -> HoleData:
	var hole := HoleData.new()
	for x: int in length:
		hole.set_tile(0, Vector2i(x, 0), HoleTile.new(&"floor"))
	return hole


func _bake(hole: HoleData) -> HoleBuild:
	var build: HoleBuild = TileHoleBuilder.new(LIBRARY).bake(hole)
	auto_free(build)
	return build


## The area of the floors of [param build].
func _floor_area(build: HoleBuild) -> float:
	var mesh: Mesh = (build.get_node(^"Floor") as MeshInstance3D).mesh
	var corners: PackedVector3Array = mesh.surface_get_arrays(FLOOR_SURFACE)[Mesh.ARRAY_VERTEX]
	var area: float = 0.0
	for index: int in range(0, corners.size(), 3):
		var first: Vector3 = corners[index + 1] - corners[index]
		area += first.cross(corners[index + 2] - corners[index]).length() * 0.5
	return area
