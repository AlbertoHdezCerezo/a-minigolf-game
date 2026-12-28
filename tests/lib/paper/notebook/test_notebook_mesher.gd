extends GdUnitTestSuite
## NotebookMesher: a pen is as long and as thick as its parts, and shows its ink; the wire has a
## pair of loops at every ring. FRONT-06.

const TOLERANCE := Vector3.ONE * 0.01


func test_a_pen_is_as_long_and_as_thick_as_its_parts() -> void:
	var barrel: PenPart = _part(Vector2(-50.0, 6.0), Vector2(30.0, 6.0))
	var point: PenPart = _part(Vector2(30.0, 6.0), Vector2(45.0, 0.0))

	var box: AABB = _pen([barrel, point]).get_aabb()

	assert_float(box.position.x).is_equal_approx(-50.0, 0.01)
	assert_float(box.end.x).is_equal_approx(45.0, 0.01)
	assert_float(box.size.y).is_between(10.0, 12.01)


func test_a_clear_barrel_shows_its_ink() -> void:
	var barrel: PenPart = _part(Vector2.ZERO, Vector2(10.0, 0.0) + Vector2(0.0, 5.0))
	barrel.ink_color = Color.BLUE

	var colors: PackedColorArray = _pen([barrel]).surface_get_arrays(0)[Mesh.ARRAY_COLOR]

	assert_bool(colors.has(Color.BLUE)).is_true()
	assert_bool(colors.has(barrel.color)).is_true()


func test_the_wire_reaches_from_the_first_ring_to_the_last() -> void:
	var places := PackedFloat32Array([-40.0, 0.0, 40.0])

	var box: AABB = NotebookMesher.wire(places, 6.0, 25.0, 2.0, Color.WHITE).get_aabb()

	assert_vector(box.size).is_equal_approx(Vector3(89.46, 53.46, 53.0), Vector3.ONE * 0.6)
	assert_vector(box.get_center()).is_equal_approx(Vector3.ZERO, TOLERANCE * 30.0)


func _pen(parts: Array[PenPart]) -> ArrayMesh:
	var data := PenData.new()
	data.parts = parts
	return NotebookMesher.pen(data)


func _part(from: Vector2, to: Vector2) -> PenPart:
	var part := PenPart.new()
	part.from = from
	part.to = to
	part.color = Color.RED
	return part
