extends GdUnitTestSuite
## OcclusionCutout: while its probe says the target is hidden, it opens a circle round where
## the target is and tells the shaders and its ring; in view, hidden itself, removed or
## without a probe it cuts nothing; only one is active at a time. The probe of these specs is
## set by hand. SCN-07, ARC-07, ARC-16, DBG-01.

const CUTOUT: PackedScene = preload("res://lib/occlusion/occlusion_cutout.tscn")


func test_the_circle_is_open_round_a_hidden_target() -> void:
	var cutout: OcclusionCutout = _add_cutout()
	cutout.config.radius = 0.2
	cutout.probe.global_position = Vector3(1.0, 2.0, 3.0)

	await _settle()

	assert_that(cutout.parameters.position).is_equal(Vector3(1.0, 2.0, 3.0))
	assert_float(cutout.parameters.radius).is_equal_approx(0.2, 0.0001)


func test_the_circle_follows_the_target_wherever_the_cutout_is() -> void:
	var cutout: OcclusionCutout = _add_cutout()
	cutout.global_position = Vector3(5.0, 5.0, 5.0)
	cutout.probe.target = _add_sphere(0.1)

	cutout.probe.target.global_position = Vector3(1.0, 2.0, 3.0)
	await _settle()

	assert_that(cutout.parameters.position).is_equal(Vector3(1.0, 2.0, 3.0))


func test_only_what_is_higher_than_the_top_of_the_target_is_cut() -> void:
	var cutout: OcclusionCutout = _add_cutout()
	cutout.probe.target = _add_sphere(0.1)
	cutout.probe.target.global_position = Vector3(1.0, 2.0, 3.0)

	await _settle()

	assert_float(cutout.parameters.min_height).is_equal_approx(2.1, 0.0001)


func test_the_circle_stays_closed_while_the_target_is_in_view() -> void:
	var cutout: OcclusionCutout = _add_cutout(false)

	await _settle()

	assert_float(cutout.parameters.radius).is_equal(0.0)
	assert_bool(_ring_of(cutout).visible).is_false()


func test_the_circle_opens_when_the_target_gets_hidden_and_closes_when_it_shows() -> void:
	var cutout: OcclusionCutout = _add_cutout(false)
	await _settle()

	cutout.probe.is_hidden = true
	await _settle()
	var radius_when_hidden: float = cutout.parameters.radius
	cutout.probe.is_hidden = false
	await _settle()

	assert_float(radius_when_hidden).is_equal_approx(cutout.config.radius, 0.0001)
	assert_float(cutout.parameters.radius).is_equal(0.0)


func test_the_ring_is_drawn_round_the_open_circle() -> void:
	var cutout: OcclusionCutout = _add_cutout()
	cutout.config.radius = 0.2
	cutout.config.set_value(&"ring_width", 0.05)
	cutout.probe.global_position = Vector3(1.0, 2.0, 3.0)

	await _settle()

	var ring: OcclusionCutoutRing = _ring_of(cutout)
	assert_bool(ring.visible).is_true()
	assert_that(ring.global_position).is_equal(Vector3(1.0, 2.0, 3.0))
	assert_float(ring.global_basis.x.length()).is_equal_approx(0.25, 0.0001)


func test_a_hidden_cutout_closes_at_once_whatever_its_fade_time() -> void:
	var cutout: OcclusionCutout = _add_cutout()
	await _settle()
	cutout.config.fade_time = 10.0

	cutout.visible = false
	await _settle()

	assert_float(cutout.parameters.radius).is_equal(0.0)
	assert_bool(_ring_of(cutout).visible).is_false()


func test_a_removed_cutout_closes_the_circle() -> void:
	var cutout: OcclusionCutout = _add_cutout()
	await _settle()

	remove_child(cutout)

	assert_float(cutout.parameters.radius).is_equal(0.0)
	assert_bool(_ring_of(cutout).visible).is_false()


func test_a_cutout_back_in_the_tree_opens_again() -> void:
	var cutout: OcclusionCutout = _add_cutout()
	await _settle()
	remove_child(cutout)

	add_child(cutout)
	await _settle()

	assert_float(cutout.parameters.radius).is_equal_approx(cutout.config.radius, 0.0001)


func test_a_second_cutout_is_ignored_with_a_warning() -> void:
	var first: OcclusionCutout = _add_cutout()
	var second: OcclusionCutout = _new_cutout()

	await assert_error(func() -> void: add_child(second)).is_push_warning(any_string())
	second.probe.global_position = Vector3(5.0, 5.0, 5.0)
	await _settle()

	assert_float(second.parameters.radius).is_equal(0.0)
	assert_float(first.parameters.radius).is_greater(0.0)


func test_another_cutout_takes_over_once_the_first_is_gone() -> void:
	var first: OcclusionCutout = _add_cutout()
	await _settle()
	remove_child(first)

	var second: OcclusionCutout = _add_cutout()
	await _settle()

	assert_float(second.parameters.radius).is_greater(0.0)


func test_a_cutout_takes_over_from_one_that_is_about_to_be_freed() -> void:
	var first: OcclusionCutout = _add_cutout()
	await _settle()

	first.queue_free()
	var second: OcclusionCutout = _add_cutout()
	await _settle()

	assert_float(second.parameters.radius).is_greater(0.0)


func test_a_cutout_without_a_probe_warns_and_never_opens() -> void:
	var cutout: OcclusionCutout = auto_free(CUTOUT.instantiate())

	await assert_error(func() -> void: add_child(cutout)).is_push_warning(any_string())
	await _settle()

	assert_float(cutout.parameters.radius).is_equal(0.0)


func test_what_shows_through_the_circle_takes_the_shade_of_the_config_live() -> void:
	var cutout: OcclusionCutout = _add_cutout()
	cutout.config.set_value(&"shade_color", Color.BLUE)
	cutout.config.set_value(&"shade_opacity", 0.5)

	assert_that(cutout.parameters.shade).is_equal(Color(Color.BLUE, 0.5))


func test_a_cutout_without_a_config_takes_the_defaults() -> void:
	var cutout: OcclusionCutout = _new_cutout()
	cutout.config = null

	add_child(cutout)

	assert_object(cutout.config).is_not_null()


func test_a_live_edit_of_the_radius_shows_on_the_next_frame() -> void:
	var cutout: OcclusionCutout = _add_cutout()

	cutout.config.set_value(&"radius", 0.4)
	await _settle()

	assert_float(cutout.parameters.radius).is_equal_approx(0.4, 0.0001)


func test_a_live_edit_of_the_look_shows_at_once() -> void:
	var cutout: OcclusionCutout = _add_cutout()

	cutout.config.set_value(&"ring_color", Color.BLUE)

	var material: ShaderMaterial = _ring_of(cutout).material_override
	assert_that(material.get_shader_parameter(&"ring_color")).is_equal(Color.BLUE)


func test_the_circle_closes_when_its_probe_leaves() -> void:
	var cutout: OcclusionCutout = _add_cutout()
	await _settle()

	remove_child(cutout.probe)
	await _settle()

	assert_float(cutout.parameters.radius).is_equal(0.0)


func test_a_cutout_shown_again_opens_if_its_target_is_still_hidden() -> void:
	var cutout: OcclusionCutout = _add_cutout()
	cutout.visible = false
	await _settle()

	cutout.visible = true
	await _settle()

	assert_float(cutout.parameters.radius).is_equal_approx(cutout.config.radius, 0.0001)


# A cutout in the tree, with a probe set by hand, which jumps open and closed.
func _add_cutout(is_hidden: bool = true) -> OcclusionCutout:
	var cutout: OcclusionCutout = _new_cutout()
	cutout.probe.is_hidden = is_hidden
	add_child(cutout)
	return cutout


func _new_cutout() -> OcclusionCutout:
	var probe: OcclusionProbe = auto_free(OcclusionProbe.new())
	add_child(probe)
	# Nothing casts rays here: the specs say what the probe sees.
	probe.set_physics_process(false)
	var cutout: OcclusionCutout = auto_free(CUTOUT.instantiate())
	cutout.config = OcclusionCutoutConfig.new()
	cutout.config.fade_time = 0.0
	cutout.probe = probe
	return cutout


func _add_sphere(radius: float) -> MeshInstance3D:
	var sphere: MeshInstance3D = auto_free(MeshInstance3D.new())
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	sphere.mesh = mesh
	add_child(sphere)
	return sphere


func _settle() -> void:
	await get_tree().process_frame
	await get_tree().process_frame


func _ring_of(cutout: OcclusionCutout) -> OcclusionCutoutRing:
	return cutout.get_node(^"Ring")
