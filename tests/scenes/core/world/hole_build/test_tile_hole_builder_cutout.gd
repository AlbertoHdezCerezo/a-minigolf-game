extends GdUnitTestSuite
## TileHoleBuilder, what an occlusion cutout shows of a block it opens: every block and wall
## has an underside, which the ball never meets, so nothing is seen through it, and no tile
## is built inside the block of a higher one. What it builds of each tile carries the number of
## its ground or of its walls, and the layers it stands on. SCN-07, ARC-07, EDIT-05.

const LIBRARY: CourseTileLibrary = preload("res://resources/core/tile_libraries/course_tiles.tres")
const STEP: float = 0.0625
const CELL: Vector2i = Vector2i.ZERO

var _hole: HoleData


func before_test() -> void:
	_hole = HoleData.new()
	_hole.add_layer(1)
	_hole.add_layer(2)


func test_a_block_has_an_underside_at_its_bottom_with_no_shape() -> void:
	_hole.ground_depth = 2
	_place(0)

	var underside: MeshInstance3D = _bake().get_node(^"Underside")

	assert_float(underside.mesh.get_aabb().position.y).is_equal_approx(-2.0 * STEP, 0.0001)
	assert_float(underside.mesh.get_aabb().size.y).is_equal_approx(0.0, 0.0001)
	assert_int(underside.get_child_count()).is_equal(0)


func test_a_block_of_no_height_has_no_underside() -> void:
	_hole.ground_depth = 0
	_place(0)

	assert_object(_bake().get_node_or_null(^"Underside")).is_null()


func test_a_wall_has_an_underside_on_its_floor_in_its_own_material() -> void:
	_hole.ground_depth = 0
	_place(0)
	_hole.tile_at(0, CELL).walls = GridSide.NORTH

	var underside: MeshInstance3D = _bake().get_node(^"Underside")

	assert_float(underside.mesh.get_aabb().position.y).is_equal_approx(0.0, 0.0001)
	assert_float(underside.mesh.get_aabb().size.y).is_equal_approx(0.0, 0.0001)
	assert_object(underside.mesh.surface_get_material(0)).is_same(TileHoleBuilder.WALLS_MATERIAL)


func test_a_tile_inside_the_block_of_a_higher_one_is_left_out_with_its_walls() -> void:
	_place(0)
	_hole.tile_at(0, CELL).walls = GridSide.NORTH
	_place(2)

	assert_array(_floor_heights()).is_equal([2.0 * STEP])
	assert_object(_bake().get_node_or_null(^"Walls")).is_null()


func test_a_ramp_that_reaches_the_tile_over_it_stays() -> void:
	_hole.set_tile(0, CELL, HoleTile.new(&"ramp_2"))
	_place(2)

	assert_array(_floor_heights()).is_equal([0.0, 2.0 * STEP])
	_hole.set_tile(0, CELL, HoleTile.new(&"ramp_1"))
	assert_array(_floor_heights()).is_equal([2.0 * STEP])


func test_a_floor_under_a_tile_with_no_ground_stays() -> void:
	_place(0)
	_place(2)
	_hole.set_ground(CELL, false)

	assert_array(_floor_heights()).is_equal([0.0, 2.0 * STEP])


func test_a_build_numbers_the_tiles_that_show() -> void:
	_place(0)
	_place(2)

	var tiles: Array[PlacedTile] = _bake().tiles

	assert_int(tiles.size()).is_equal(1)
	assert_int(tiles[0].layer).is_equal(2)
	assert_int(tiles[0].number).is_equal(1)


func test_every_corner_carries_the_number_of_its_part() -> void:
	_place(0)
	_hole.set_tile(0, Vector2i(1, 0), HoleTile.new(&"floor", 0, GridSide.EAST))
	var build: HoleBuild = _bake()
	var first: PlacedTile = build.tiles[0]
	var second: PlacedTile = build.tiles[1]

	assert_array(_parts_of(build, ^"Floor", 0)).is_equal([first.ground_part, second.ground_part])
	assert_array(_parts_of(build, ^"Floor", 1)).is_equal([first.ground_part, second.ground_part])
	assert_array(_parts_of(build, ^"Walls", 0)).is_equal([second.walls_part])
	assert_array(_parts_of(build, ^"Underside", 1)).is_equal([second.walls_part])


func test_every_corner_of_a_ramp_carries_the_number_of_its_stretch() -> void:
	_place(0)
	_hole.set_tile(1, Vector2i(3, 0), HoleTile.new(&"floor"))
	var low := HoleRampEnd.new(0, Rect2i(CELL, Vector2i.ONE), GridSide.EAST)
	var high := HoleRampEnd.new(1, Rect2i(3, 0, 1, 1), GridSide.WEST)
	_hole.ramps.append(HoleRamp.new(low, high))
	var build: HoleBuild = _bake()

	var grounds: Array[int] = [build.tiles[0].ground_part, build.tiles[1].ground_part]
	var walls: Array[int] = []
	for piece: HoleRampPiece in build.ramps:
		grounds.append(piece.ground_part)
		walls.append(piece.walls_part)
	assert_int(walls.size()).is_equal(HoleRampShape.SEGMENTS)
	assert_int(build.ramps[0].number).is_equal(3)
	assert_array(_parts_of(build, ^"Floor", 0)).is_equal(grounds)
	assert_array(_parts_of(build, ^"Walls", 0)).is_equal(walls)
	assert_array(_parts_of(build, ^"Underside", 1)).is_equal(walls)


func test_every_corner_carries_the_layers_its_part_stands_on() -> void:
	_place(0)
	_hole.set_tile(2, Vector2i(3, 0), HoleTile.new(&"floor", 0, GridSide.NORTH))
	var low := HoleRampEnd.new(0, Rect2i(CELL, Vector2i.ONE), GridSide.EAST)
	var high := HoleRampEnd.new(2, Rect2i(3, 0, 1, 1), GridSide.WEST)
	_hole.ramps.append(HoleRamp.new(low, high))
	var build: HoleBuild = _bake()

	assert_that(_layers_of(build, ^"Floor", build.tiles[0].ground_part)).is_equal(Vector2i(0, 0))
	assert_that(_layers_of(build, ^"Walls", build.tiles[1].walls_part)).is_equal(Vector2i(2, 2))
	assert_that(_layers_of(build, ^"Floor", build.ramps[0].ground_part)).is_equal(Vector2i(0, 2))


func test_the_shaders_have_room_for_the_parts_of_the_largest_hole() -> void:
	var stretches: int = HoleFormat.MAX_RAMPS * HoleRampShape.SEGMENTS

	assert_int((HoleFormat.MAX_TILES + stretches) * 2).is_less(OcclusionCutoutParameters.PARTS)


## The numbers on one surface of a mesh of [param build], each once, in order.
func _parts_of(build: HoleBuild, mesh: NodePath, surface: int) -> Array[int]:
	var instance: MeshInstance3D = build.get_node(mesh)
	var carried: PackedFloat32Array = instance.mesh.surface_get_arrays(surface)[Mesh.ARRAY_CUSTOM0]
	var parts: Array[int] = []
	# Each corner carries the number of its part and its two layers.
	for index: int in range(0, carried.size(), 3):
		if not parts.has(int(carried[index])):
			parts.append(int(carried[index]))
	parts.sort()
	return parts


## The lowest and the highest layer carried by the first corner of a part, on the first surface
## of a mesh of [param build].
func _layers_of(build: HoleBuild, mesh: NodePath, part: int) -> Vector2i:
	var instance: MeshInstance3D = build.get_node(mesh)
	var carried: PackedFloat32Array = instance.mesh.surface_get_arrays(0)[Mesh.ARRAY_CUSTOM0]
	for index: int in range(0, carried.size(), 3):
		if int(carried[index]) == part:
			return Vector2i(int(carried[index + 1]), int(carried[index + 2]))
	return -Vector2i.ONE


func _place(layer: int) -> void:
	_hole.set_tile(layer, CELL, HoleTile.new(&"floor"))


func _bake() -> HoleBuild:
	return auto_free(TileHoleBuilder.new(LIBRARY).bake(_hole))


## The heights that have a floor, from the lowest.
func _floor_heights() -> Array[float]:
	var ground: MeshInstance3D = _bake().get_node(^"Floor")
	var corners: PackedVector3Array = ground.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var heights: Array[float] = []
	for corner: Vector3 in corners:
		if not heights.has(corner.y):
			heights.append(corner.y)
	heights.sort()
	return heights
