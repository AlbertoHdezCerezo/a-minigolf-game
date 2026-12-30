extends GdUnitTestSuite
## OcclusionProbe: it takes its size from its target, and says the target is hidden when a
## body on its mask stands between the camera and its centre or rim, higher than its top;
## not in full view, behind something low or a wall on a low floor, or without a camera.
## SCN-07, ARC-07.

## A bar across the ray from the camera of these specs to the origin, 1 m above the ground.
const BAR_AT := Vector3(0.0, 1.0, 1.0)
const BAR_SIZE := Vector3(1.0, 0.2, 0.2)
const FLOOR_LAYER: int = 1 << 0
const WALL_LAYER: int = 1 << 1


func test_a_body_between_the_camera_and_the_target_hides_it() -> void:
	_add_camera()
	_add_box(BAR_AT, BAR_SIZE)
	var probe: OcclusionProbe = _add_probe()

	await _settle()

	assert_bool(probe.is_hidden).is_true()


func test_the_target_is_watched_where_it_is_and_not_where_the_probe_is() -> void:
	_add_camera()
	_add_box(BAR_AT, BAR_SIZE)
	var probe: OcclusionProbe = _add_probe()

	probe.global_position = Vector3(3.0, 0.0, 0.0)
	await _settle()

	assert_bool(probe.is_hidden).is_true()


func test_a_target_shown_away_from_its_place_is_watched_in_its_place() -> void:
	_add_camera()
	_add_box(BAR_AT, BAR_SIZE)
	var probe: OcclusionProbe = _add_probe()
	probe.place = auto_free(Node3D.new())
	add_child(probe.place)

	probe.target.global_position = Vector3(3.0, 0.0, 0.0)
	await _settle()

	assert_bool(probe.is_hidden).is_true()


func test_nothing_hides_a_target_that_is_not_shown() -> void:
	_add_camera()
	_add_box(BAR_AT, BAR_SIZE)
	var probe: OcclusionProbe = _add_probe()

	probe.target.visible = false
	await _settle()

	assert_bool(probe.is_hidden).is_false()


func test_a_body_over_the_rim_alone_hides_the_target() -> void:
	_add_camera()
	# The bar covers the view from 0.1 m to the right of the centre.
	_add_box(BAR_AT + Vector3(0.6, 0.0, 0.0), BAR_SIZE)
	var probe: OcclusionProbe = _add_probe(0.2)

	await _settle()

	assert_bool(probe.is_hidden).is_true()


func test_a_target_in_full_view_is_not_hidden() -> void:
	_add_camera()
	_add_box(BAR_AT + Vector3(3.0, 0.0, 0.0), BAR_SIZE)
	var probe: OcclusionProbe = _add_probe()

	await _settle()

	assert_bool(probe.is_hidden).is_false()


func test_the_target_shows_again_when_what_hid_it_leaves() -> void:
	_add_camera()
	var bar: StaticBody3D = _add_box(BAR_AT, BAR_SIZE)
	var probe: OcclusionProbe = _add_probe()
	await _settle()

	bar.position.x = 3.0
	await _settle()

	assert_bool(probe.is_hidden).is_false()


func test_the_floor_under_the_target_does_not_hide_it() -> void:
	_add_camera()
	# A slab the target is sunk into: the ray to its lower rim ends inside it.
	_add_box(Vector3(0.0, -0.1, 0.0), Vector3(4.0, 0.1, 4.0))
	var probe: OcclusionProbe = _add_probe(0.2)

	await _settle()

	assert_bool(probe.is_hidden).is_false()


func test_a_body_off_the_occluder_mask_does_not_hide_the_target() -> void:
	_add_camera()
	_add_box(BAR_AT, BAR_SIZE)
	var probe: OcclusionProbe = _add_probe()
	probe.occluder_mask = 1 << 4

	await _settle()

	assert_bool(probe.is_hidden).is_false()


func test_a_low_wall_over_the_rim_alone_does_not_hide_the_target() -> void:
	_add_camera()
	_add_box(Vector3(0.0, -0.3, 0.0), Vector3(4.0, 0.1, 4.0))
	# The wall covers the view from 0.1 m to the right of the centre.
	_add_wall(BAR_AT + Vector3(0.6, 0.0, 0.0), BAR_SIZE)
	var probe: OcclusionProbe = _add_probe(0.2)
	probe.floor_mask = FLOOR_LAYER

	await _settle()

	assert_bool(probe.is_hidden).is_false()


func test_a_low_wall_over_the_centre_hides_the_target() -> void:
	_add_camera()
	_add_box(Vector3(0.0, -0.3, 0.0), Vector3(4.0, 0.1, 4.0))
	_add_wall(BAR_AT, BAR_SIZE)
	var probe: OcclusionProbe = _add_probe()
	probe.floor_mask = FLOOR_LAYER

	await _settle()

	assert_bool(probe.is_hidden).is_true()


func test_a_wall_on_a_higher_floor_hides_the_target_over_its_rim_alone() -> void:
	_add_camera()
	_add_box(Vector3(0.6, 0.6, 1.0), Vector3(1.0, 0.2, 0.2))
	_add_wall(BAR_AT + Vector3(0.6, 0.0, 0.0), BAR_SIZE)
	var probe: OcclusionProbe = _add_probe(0.2)
	probe.floor_mask = FLOOR_LAYER

	await _settle()

	assert_bool(probe.is_hidden).is_true()


func test_a_block_behind_a_low_wall_hides_the_target() -> void:
	_add_camera()
	_add_wall(Vector3(0.6, 2.0, 2.0), BAR_SIZE)
	_add_box(BAR_AT + Vector3(0.6, 0.0, 0.0), BAR_SIZE)
	var probe: OcclusionProbe = _add_probe(0.2)
	probe.floor_mask = FLOOR_LAYER

	await _settle()

	assert_bool(probe.is_hidden).is_true()


func test_a_perspective_camera_finds_what_hides_the_target() -> void:
	_add_camera(Camera3D.PROJECTION_PERSPECTIVE)
	_add_box(BAR_AT, BAR_SIZE)
	var probe: OcclusionProbe = _add_probe()

	await _settle()

	assert_bool(probe.is_hidden).is_true()


func test_without_a_camera_the_target_is_not_hidden() -> void:
	_add_box(BAR_AT, BAR_SIZE)
	var probe: OcclusionProbe = _add_probe()

	await _settle()

	assert_bool(probe.is_hidden).is_false()


func test_it_takes_its_size_from_its_target() -> void:
	var probe: OcclusionProbe = _add_probe(0.2)

	assert_float(probe.get_target_radius()).is_equal_approx(0.2, 0.0001)


func test_a_scaled_target_is_as_big_as_it_looks() -> void:
	var probe: OcclusionProbe = _add_probe(0.2)

	probe.target.scale = Vector3.ONE * 2.0

	assert_float(probe.get_target_radius()).is_equal_approx(0.4, 0.0001)


func test_without_a_target_it_watches_the_point_where_it_is() -> void:
	_add_camera()
	_add_box(BAR_AT, BAR_SIZE)
	var probe: OcclusionProbe = auto_free(OcclusionProbe.new())
	add_child(probe)

	await _settle()

	assert_float(probe.get_target_radius()).is_equal(0.0)
	assert_bool(probe.is_hidden).is_true()


func test_it_says_so_once_when_the_target_gets_hidden_and_once_when_it_shows() -> void:
	_add_camera()
	var bar: StaticBody3D = _add_box(BAR_AT, BAR_SIZE)
	var probe: OcclusionProbe = _add_probe()
	var said: Array[bool] = []
	probe.hidden_changed.connect(func(is_hidden: bool) -> void: said.append(is_hidden))

	await _settle()
	bar.position.x = 3.0
	await _settle()

	assert_array(said).is_equal([true, false])


# A probe at the origin that watches a sphere of [param radius] there.
func _add_probe(radius: float = 0.05) -> OcclusionProbe:
	var sphere: MeshInstance3D = auto_free(MeshInstance3D.new())
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	sphere.mesh = mesh
	add_child(sphere)
	var probe: OcclusionProbe = auto_free(OcclusionProbe.new())
	probe.target = sphere
	add_child(probe)
	return probe


# A camera above and in front of the origin, looking down on it at 45 degrees.
func _add_camera(projection: Camera3D.ProjectionType = Camera3D.PROJECTION_ORTHOGONAL) -> void:
	var camera: Camera3D = auto_free(Camera3D.new())
	camera.projection = projection
	add_child(camera)
	camera.look_at_from_position(Vector3(0.0, 5.0, 5.0), Vector3.ZERO)
	camera.make_current()


func _add_wall(at: Vector3, size: Vector3) -> void:
	_add_box(at, size).collision_layer = WALL_LAYER


func _add_box(at: Vector3, size: Vector3) -> StaticBody3D:
	var body: StaticBody3D = auto_free(StaticBody3D.new())
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.position = at
	add_child(body)
	return body


# Lets the bodies reach the physics space, then the probe cast its rays.
func _settle() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	await get_tree().physics_frame
