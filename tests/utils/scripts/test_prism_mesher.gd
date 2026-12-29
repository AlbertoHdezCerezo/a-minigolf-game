extends GdUnitTestSuite
## PrismMesher: blocks side by side keep their tops whole and lose the parts of their sides
## hidden between them; what is left faces outwards.

const TOLERANCE: float = 0.0001
const SQUARE: PackedVector2Array = [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]


func test_a_block_alone_keeps_its_four_sides_and_its_top() -> void:
	var mesher := PrismMesher.new()
	_add_block(mesher, Vector2.ZERO, 1.0)

	assert_float(_area(mesher.triangles(&"side"))).is_equal_approx(4.0, TOLERANCE)
	assert_float(_area(mesher.triangles(&"top"))).is_equal_approx(1.0, TOLERANCE)


func test_a_bottom_is_made_only_when_asked_for_and_of_a_block_with_height() -> void:
	var mesher := PrismMesher.new()
	_add_block(mesher, Vector2.ZERO, 1.0)

	for tag: StringName in [&"top", &"side"]:
		for normal: Vector3 in PrismMesher.normals(mesher.triangles(tag)):
			assert_float(normal.y).is_greater_equal(-TOLERANCE)

	var none := PackedFloat64Array([0, 0, 0, 0])
	mesher.add_prism(SQUARE, none, none, &"top", &"side", &"bottom")
	assert_array(mesher.triangles(&"bottom")).is_empty()

	mesher.add_prism(SQUARE, PackedFloat64Array([1, 1, 1, 1]), none, &"top", &"side", &"bottom")
	assert_float(_area(mesher.triangles(&"bottom"))).is_equal_approx(1.0, TOLERANCE)
	assert_that(PrismMesher.normals(mesher.triangles(&"bottom"))[0]).is_equal(Vector3.DOWN)


func test_blocks_side_by_side_along_the_other_axis_share_no_face() -> void:
	var mesher := PrismMesher.new()
	_add_block(mesher, Vector2.ZERO, 1.0)
	_add_block(mesher, Vector2(0, 1), 2.0)

	assert_float(_area(mesher.triangles(&"side"))).is_equal_approx(3.0 + 6.0 + 1.0, TOLERANCE)


func test_a_small_block_against_the_middle_of_a_large_face_hides_nothing_of_it() -> void:
	var mesher := PrismMesher.new()
	var wall := PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 3), Vector2(0, 3)])
	mesher.add_prism(
		wall, PackedFloat64Array([3, 3, 3, 3]), PackedFloat64Array([0, 0, 0, 0]), &"top", &"wall"
	)
	mesher.add_prism(
		_square_at(Vector2(1, 1)),
		PackedFloat64Array([2, 2, 2, 2]),
		PackedFloat64Array([1, 1, 1, 1]),
		&"top",
		&"side"
	)

	# The wall keeps its whole face (9), though the small block covers 1 of it.
	assert_float(_area(mesher.triangles(&"wall"))).is_equal_approx(9.0 + 9.0 + 3.0 + 3.0, TOLERANCE)
	assert_float(_area(mesher.triangles(&"side"))).is_equal_approx(3.0, TOLERANCE)


func test_a_long_row_of_blocks_keeps_only_its_outside() -> void:
	var mesher := PrismMesher.new()
	for index: int in 40:
		_add_block(mesher, Vector2(index, 0), 1.0)
	_add_block(mesher, Vector2(0, 1), 1.0)
	_add_block(mesher, Vector2(39, 1), 1.0)

	# The row: 40 north, 38 south, 2 ends. Each block behind: 3 sides.
	assert_float(_area(mesher.triangles(&"side"))).is_equal_approx(80.0 + 6.0, TOLERANCE)


func test_two_blocks_of_one_height_share_no_face() -> void:
	var mesher := PrismMesher.new()
	_add_block(mesher, Vector2.ZERO, 1.0)
	_add_block(mesher, Vector2(1, 0), 1.0)

	assert_float(_area(mesher.triangles(&"side"))).is_equal_approx(6.0, TOLERANCE)


func test_blocks_apart_keep_every_side() -> void:
	var mesher := PrismMesher.new()
	_add_block(mesher, Vector2.ZERO, 1.0)
	_add_block(mesher, Vector2(3, 0), 1.0)

	assert_float(_area(mesher.triangles(&"side"))).is_equal_approx(8.0, TOLERANCE)


func test_a_higher_block_shows_only_what_rises_above_its_neighbour() -> void:
	var mesher := PrismMesher.new()
	_add_block(mesher, Vector2.ZERO, 1.0)
	_add_block(mesher, Vector2(1, 0), 2.0)

	# Three sides of the low one, three of the high one, and the step between them.
	assert_float(_area(mesher.triangles(&"side"))).is_equal_approx(3.0 + 6.0 + 1.0, TOLERANCE)


func test_beside_a_slope_only_the_wedge_above_it_shows() -> void:
	var mesher := PrismMesher.new()
	_add_block(mesher, Vector2.ZERO, 2.0)
	# A ramp along the shared side, from 0 up to 2.
	mesher.add_prism(
		_square_at(Vector2(1, 0)),
		PackedFloat64Array([0.0, 0.0, 2.0, 2.0]),
		PackedFloat64Array([0.0, 0.0, 0.0, 0.0]),
		&"top",
		&"ramp_side"
	)

	# The block: three whole sides, and half of the fourth above the slope.
	assert_float(_area(mesher.triangles(&"side"))).is_equal_approx(6.0 + 1.0, TOLERANCE)
	# The ramp: its far triangle and its high end; nothing of its side against the block.
	assert_float(_area(mesher.triangles(&"ramp_side"))).is_equal_approx(1.0 + 2.0, TOLERANCE)


func test_a_block_half_way_along_a_side_hides_only_what_it_covers() -> void:
	var mesher := PrismMesher.new()
	_add_block(mesher, Vector2.ZERO, 1.0)
	_add_block(mesher, Vector2(1, 0.5), 1.0)

	assert_float(_area(mesher.triangles(&"side"))).is_equal_approx(8.0 - 1.0, TOLERANCE)


func test_a_side_at_an_angle_is_kept_whole() -> void:
	var mesher := PrismMesher.new()
	var triangle := PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(0, 1)])
	mesher.add_prism(
		triangle, PackedFloat64Array([1, 1, 1]), PackedFloat64Array([0, 0, 0]), &"top", &"side"
	)

	assert_float(_area(mesher.triangles(&"side"))).is_equal_approx(2.0 + sqrt(2.0), TOLERANCE)


func test_a_block_without_a_top_tag_has_no_top() -> void:
	var mesher := PrismMesher.new()
	mesher.add_prism(
		SQUARE, PackedFloat64Array([1, 1, 1, 1]), PackedFloat64Array([0, 0, 0, 0]), &"", &"side"
	)

	assert_array(mesher.triangles(&"")).is_empty()
	assert_array(mesher.triangles(&"top")).is_empty()


func test_an_outline_drawn_the_other_way_round_gives_the_same_block() -> void:
	var mesher := PrismMesher.new()
	var reversed: PackedVector2Array = SQUARE.duplicate()
	reversed.reverse()
	mesher.add_prism(
		reversed,
		PackedFloat64Array([1, 1, 1, 1]),
		PackedFloat64Array([0, 0, 0, 0]),
		&"top",
		&"side"
	)

	assert_float(_area(mesher.triangles(&"side"))).is_equal_approx(4.0, TOLERANCE)
	_assert_faces_outwards(mesher.triangles(&"side"), Vector3(0.5, 0.5, 0.5))


func test_sides_face_outwards_and_tops_face_up() -> void:
	var mesher := PrismMesher.new()
	_add_block(mesher, Vector2.ZERO, 1.0)

	_assert_faces_outwards(mesher.triangles(&"side"), Vector3(0.5, 0.5, 0.5))
	for normal: Vector3 in PrismMesher.normals(mesher.triangles(&"top")):
		assert_vector(normal).is_equal_approx(Vector3.UP, Vector3.ONE * TOLERANCE)


func test_a_block_with_no_height_has_no_sides() -> void:
	var mesher := PrismMesher.new()
	_add_block(mesher, Vector2.ZERO, 0.0)

	assert_array(mesher.triangles(&"side")).is_empty()
	assert_float(_area(mesher.triangles(&"top"))).is_equal_approx(1.0, TOLERANCE)


func test_a_triangle_of_its_own_is_wound_to_face_the_way_asked() -> void:
	var mesher := PrismMesher.new()

	mesher.add_triangle(&"rim", Vector3.ZERO, Vector3.RIGHT, Vector3.BACK, Vector3.DOWN)

	for normal: Vector3 in PrismMesher.normals(mesher.triangles(&"rim")):
		assert_vector(normal).is_equal_approx(Vector3.DOWN, Vector3.ONE * TOLERANCE)


func test_a_block_added_after_asking_still_hides_the_face_it_covers() -> void:
	var mesher := PrismMesher.new()
	_add_block(mesher, Vector2.ZERO, 1.0)
	mesher.triangles(&"side")

	_add_block(mesher, Vector2(1, 0), 1.0)

	assert_float(_area(mesher.triangles(&"side"))).is_equal_approx(6.0, TOLERANCE)


func test_the_step_above_a_lower_neighbour_faces_outwards() -> void:
	var mesher := PrismMesher.new()
	_add_block(mesher, Vector2.ZERO, 1.0)
	mesher.add_prism(
		_square_at(Vector2(1, 0)),
		PackedFloat64Array([2.0, 2.0, 2.0, 2.0]),
		PackedFloat64Array([0.0, 0.0, 0.0, 0.0]),
		&"top",
		&"high_side"
	)

	_assert_faces_outwards(mesher.triangles(&"high_side"), Vector3(1.5, 1.0, 0.5))


func test_a_side_with_no_height_at_one_end_has_no_empty_triangle() -> void:
	var mesher := PrismMesher.new()
	var triangle := PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(0, 1)])
	mesher.add_prism(
		triangle, PackedFloat64Array([0, 1, 1]), PackedFloat64Array([0, 0, 0]), &"", &"side"
	)

	var corners: PackedVector3Array = mesher.triangles(&"side")
	for index: int in range(0, corners.size(), 3):
		assert_float(_area(corners.slice(index, index + 3))).is_greater(0.0)


func test_changing_the_triangles_handed_out_does_not_change_the_mesher() -> void:
	var mesher := PrismMesher.new()
	_add_block(mesher, Vector2.ZERO, 1.0)

	mesher.triangles(&"top").clear()

	assert_float(_area(mesher.triangles(&"top"))).is_equal_approx(1.0, TOLERANCE)


func _add_block(mesher: PrismMesher, at: Vector2, height: float) -> void:
	mesher.add_prism(
		_square_at(at),
		PackedFloat64Array([height, height, height, height]),
		PackedFloat64Array([0.0, 0.0, 0.0, 0.0]),
		&"top",
		&"side"
	)


func _square_at(at: Vector2) -> PackedVector2Array:
	var square := PackedVector2Array()
	for corner: Vector2 in SQUARE:
		square.append(corner + at)
	return square


func _area(corners: PackedVector3Array) -> float:
	var area: float = 0.0
	for index: int in range(0, corners.size() - 2, 3):
		var first: Vector3 = corners[index]
		area += (corners[index + 1] - first).cross(corners[index + 2] - first).length() * 0.5
	return area


func _assert_faces_outwards(corners: PackedVector3Array, centre: Vector3) -> void:
	var normals: PackedVector3Array = PrismMesher.normals(corners)
	for index: int in corners.size():
		assert_float(normals[index].dot(corners[index] - centre)).is_greater(0.0)
