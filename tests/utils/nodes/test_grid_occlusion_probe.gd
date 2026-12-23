extends GdUnitTestSuite
## GridOcclusionProbe: with a grid it says the target is hidden when a block stands between
## it and the camera, never for what the target stands on; the grid can be in the space of
## a node; without a grid it casts rays as an OcclusionProbe does.

const CELL: float = 0.25
const RADIUS: float = 0.05


func test_a_block_between_the_camera_and_the_target_hides_it() -> void:
	_add_camera()
	var probe: GridOcclusionProbe = _add_probe()
	_add_box(probe.grid, Vector2i(0, 1), -1.0, 1.0, 1)

	await _settle()

	assert_bool(probe.is_hidden).is_true()


func test_a_block_behind_the_target_does_not_hide_it() -> void:
	_add_camera()
	var probe: GridOcclusionProbe = _add_probe()
	_add_box(probe.grid, Vector2i(0, -1), -1.0, 1.0, 1)

	await _settle()

	assert_bool(probe.is_hidden).is_false()


func test_what_the_target_stands_on_does_not_hide_it() -> void:
	_add_camera()
	var probe: GridOcclusionProbe = _add_probe()
	# A tile two cells long under the target, that stands high on its second cell.
	_add_box(probe.grid, Vector2i(0, 0), -1.0, -RADIUS, 1)
	_add_box(probe.grid, Vector2i(0, 1), -1.0, 1.0, 1)

	await _settle()

	assert_bool(probe.is_hidden).is_false()


func test_the_same_block_as_another_piece_hides_it() -> void:
	_add_camera()
	var probe: GridOcclusionProbe = _add_probe()
	_add_box(probe.grid, Vector2i(0, 0), -1.0, -RADIUS, 1)
	_add_box(probe.grid, Vector2i(0, 1), -1.0, 1.0, 2)

	await _settle()

	assert_bool(probe.is_hidden).is_true()


func test_a_perspective_camera_finds_what_hides_the_target() -> void:
	_add_camera(Camera3D.PROJECTION_PERSPECTIVE)
	var probe: GridOcclusionProbe = _add_probe()
	_add_box(probe.grid, Vector2i(0, 1), -1.0, 1.0, 1)

	await _settle()

	assert_bool(probe.is_hidden).is_true()


func test_the_grid_is_read_in_the_space_of_its_node() -> void:
	_add_camera()
	var probe: GridOcclusionProbe = _add_probe()
	# The block is in front of the target only once the grid is moved four cells west.
	_add_box(probe.grid, Vector2i(4, 1), -1.0, 1.0, 1)
	await _settle()
	assert_bool(probe.is_hidden).is_false()

	var space: Node3D = auto_free(Node3D.new())
	space.position = Vector3(-4.0 * CELL, 0.0, 0.0)
	add_child(space)
	probe.grid_space = space
	await _settle()

	assert_bool(probe.is_hidden).is_true()


func test_without_a_camera_the_target_is_not_hidden() -> void:
	var probe: GridOcclusionProbe = _add_probe()
	_add_box(probe.grid, Vector2i(0, 1), -1.0, 1.0, 1)

	await _settle()

	assert_bool(probe.is_hidden).is_false()


func test_without_a_grid_it_asks_the_physics() -> void:
	_add_camera()
	var probe: GridOcclusionProbe = _add_probe()
	probe.grid = null
	await _settle()
	assert_bool(probe.is_hidden).is_false()

	var body: StaticBody3D = auto_free(StaticBody3D.new())
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.0, 0.2, 0.2)
	shape.shape = box
	body.add_child(shape)
	body.position = Vector3(0.0, 1.0, 1.0)
	add_child(body)
	await _settle()

	assert_bool(probe.is_hidden).is_true()


# A probe at the origin, with an empty grid, that watches a sphere there.
func _add_probe() -> GridOcclusionProbe:
	var sphere: MeshInstance3D = auto_free(MeshInstance3D.new())
	var mesh := SphereMesh.new()
	mesh.radius = RADIUS
	mesh.height = RADIUS * 2.0
	sphere.mesh = mesh
	add_child(sphere)
	var probe: GridOcclusionProbe = auto_free(GridOcclusionProbe.new())
	probe.target = sphere
	probe.grid = OcclusionGrid.new(CELL)
	add_child(probe)
	return probe


# A camera above and in front of the origin, looking down on it at 45 degrees.
func _add_camera(projection: Camera3D.ProjectionType = Camera3D.PROJECTION_ORTHOGONAL) -> void:
	var camera: Camera3D = auto_free(Camera3D.new())
	camera.projection = projection
	add_child(camera)
	camera.look_at_from_position(Vector3(0.0, 5.0, 5.0), Vector3.ZERO)
	camera.make_current()


# Lets the probe look, and a body reach the physics space first.
func _settle() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	await get_tree().physics_frame


# Puts a flat block on [param cell] of [param grid], from [param bottom] up to [param top].
func _add_box(grid: OcclusionGrid, cell: Vector2i, bottom: float, top: float, piece: int) -> void:
	grid.add(
		cell,
		PackedFloat32Array([top, top, top, top]),
		PackedFloat32Array([bottom, bottom, bottom, bottom]),
		piece
	)
