extends GdUnitTestSuite
## PrismMesher, the standing faces added alone, for shapes that are no prism: which way they are
## seen from, and what hides them.

const TOLERANCE: float = 0.0001


func test_a_face_of_its_own_is_seen_from_the_left_of_the_way_it_runs() -> void:
	var mesher := PrismMesher.new()

	# At an angle, from low to high: a strip that bends has such edges.
	mesher.add_side(Vector2(0, 0), Vector2(1, 1), Vector2(0, 1), Vector2(0, 2), &"edge")

	var corners: PackedVector3Array = mesher.triangles(&"edge")
	assert_float(_area(corners)).is_equal_approx(1.5 * sqrt(2.0), TOLERANCE)
	for normal: Vector3 in PrismMesher.normals(corners):
		assert_vector(normal).is_equal_approx(
			Vector3(1.0, 0.0, -1.0).normalized(), Vector3.ONE * TOLERANCE
		)


func test_a_face_of_its_own_on_a_grid_line_is_hidden_by_the_block_it_stands_against() -> void:
	var mesher := PrismMesher.new()
	mesher.add_prism(
		PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]),
		PackedFloat64Array([1, 1, 1, 1]),
		PackedFloat64Array([0, 0, 0, 0]),
		&"top",
		&"side"
	)
	var whole: float = _area(mesher.triangles(&"side"))

	# The end of a strip against the east side of the block, half as high: it faces west.
	mesher.add_side(Vector2(1, 1), Vector2(1, 0), Vector2(0, 0.5), Vector2(0, 0.5), &"side")

	assert_float(_area(mesher.triangles(&"side"))).is_equal_approx(whole - 0.5, TOLERANCE)


func _area(corners: PackedVector3Array) -> float:
	var area: float = 0.0
	for index: int in range(0, corners.size() - 2, 3):
		var first: Vector3 = corners[index]
		area += (corners[index + 1] - first).cross(corners[index + 2] - first).length() * 0.5
	return area
