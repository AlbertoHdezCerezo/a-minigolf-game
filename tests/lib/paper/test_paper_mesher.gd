extends GdUnitTestSuite
## PaperMesher: the size, the thickness and the round corners of the sheets it cuts, and that
## what faces the player is drawn. FRONT-06.

const SIZE := Vector2(100.0, 60.0)
const TOLERANCE := Vector3.ONE * 0.001


func test_a_flat_sheet_has_the_size_asked_for_and_no_thickness() -> void:
	var box: AABB = PaperMesher.sheet(SIZE, 4, 3).get_aabb()

	assert_vector(box.size).is_equal_approx(Vector3(100.0, 60.0, 0.0), TOLERANCE)
	assert_vector(box.get_center()).is_equal_approx(Vector3.ZERO, TOLERANCE)


func test_a_solid_sheet_stands_as_thick_as_asked_for() -> void:
	var box: AABB = PaperMesher.slab(SIZE, 10.0, 5.0, 1.0, 3, 3).get_aabb()

	assert_vector(box.position).is_equal_approx(Vector3(-50.0, -30.0, 0.0), TOLERANCE)
	assert_vector(box.size).is_equal_approx(Vector3(100.0, 60.0, 5.0), TOLERANCE)


func test_the_corners_are_round() -> void:
	var points: PackedVector3Array = PaperMesher.slab(SIZE, 10.0, 5.0, 1.0).get_faces()

	for point: Vector3 in points:
		var beyond: Vector2 = (Vector2(point.x, point.y).abs() - Vector2(40.0, 20.0)).max(
			Vector2.ZERO
		)
		assert_float(beyond.length()).is_less_equal(10.001)


func test_the_rim_has_the_columns_of_the_front_so_both_bend_alike() -> void:
	var points: PackedVector3Array = PaperMesher.slab(SIZE, 10.0, 5.0, 1.0, 4, 1).get_faces()

	for height: float in [0.0, 5.0]:
		var middles: Array[Vector3] = []
		for point: Vector3 in points:
			if absf(point.x) < 0.001 and point.y > 0.0 and is_equal_approx(point.z, height):
				middles.append(point)
		assert_array(middles).is_not_empty()


func test_every_triangle_is_drawn_from_outside(
	has_back: bool, _test_parameters := [[false], [true]]
) -> void:
	var middle := Vector3(0.0, 0.0, 2.5)
	var points: PackedVector3Array = (
		PaperMesher.slab(SIZE, 10.0, 5.0, 1.0, 2, 2, has_back).get_faces()
	)

	for index: int in range(0, points.size(), 3):
		# Godot draws the side a triangle runs clockwise on.
		var normal: Vector3 = (points[index + 2] - points[index]).cross(
			points[index + 1] - points[index]
		)
		var outward: Vector3 = (
			(points[index] + points[index + 1] + points[index + 2]) / 3.0 - middle
		)
		if normal.length() > 0.0001:
			assert_float(normal.dot(outward)).is_greater(0.0)


func test_the_picture_covers_the_front_from_edge_to_edge() -> void:
	var arrays: Array = PaperMesher.sheet(SIZE).surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]

	for index: int in points.size():
		var expected := Vector2(signf(points[index].x), -signf(points[index].y)) / 2.0
		assert_vector(uvs[index]).is_equal_approx(expected + Vector2.ONE / 2.0, Vector2.ONE * 0.001)
