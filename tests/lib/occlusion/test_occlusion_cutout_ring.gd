extends GdUnitTestSuite
## OcclusionCutoutRing: it takes its look from a config, lies flat round the circle it is
## shown at, and hides at a radius of 0. SCN-07, ARC-07.

const CUTOUT: PackedScene = preload("res://lib/occlusion/occlusion_cutout.tscn")


func test_it_takes_its_colours_and_opacities_from_the_config() -> void:
	var ring: OcclusionCutoutRing = _add_ring()
	var config := OcclusionCutoutConfig.new()
	config.ring_color = Color.RED
	config.ring_opacity = 0.5
	config.glow_color = Color.BLUE
	config.glow_opacity = 0.3

	ring.apply(config)

	assert_that(_parameter(ring, &"ring_color")).is_equal(Color(Color.RED, 0.5))
	assert_that(_parameter(ring, &"glow_color")).is_equal(Color(Color.BLUE, 0.3))


func test_it_lies_flat_at_the_centre_of_the_circle() -> void:
	var ring: OcclusionCutoutRing = _add_ring()
	# Whatever its cutout is a child of may turn: the ring must not turn with it.
	var cutout: Node3D = ring.get_parent()
	cutout.rotation = Vector3(0.5, 0.0, 0.5)

	ring.show_at(Vector3(1.0, 2.0, 3.0), 0.2)

	assert_bool(ring.visible).is_true()
	assert_that(ring.global_position).is_equal(Vector3(1.0, 2.0, 3.0))
	assert_that(ring.global_basis.y).is_equal(Vector3.UP)


func test_it_is_as_wide_as_the_circle_and_its_ring() -> void:
	var ring: OcclusionCutoutRing = _add_ring()
	var config := OcclusionCutoutConfig.new()
	config.ring_width = 0.05
	config.glow_width = 0.1
	ring.apply(config)

	ring.show_at(Vector3.ZERO, 0.2)

	assert_float(ring.global_basis.x.length()).is_equal_approx(0.25, 0.0001)
	assert_float(_parameter(ring, &"ring_start")).is_equal_approx(0.8, 0.0001)
	assert_float(_parameter(ring, &"glow_start")).is_equal_approx(0.4, 0.0001)


func test_a_glow_wider_than_the_circle_starts_at_its_centre() -> void:
	var ring: OcclusionCutoutRing = _add_ring()
	var config := OcclusionCutoutConfig.new()
	config.glow_width = 0.5
	ring.apply(config)

	ring.show_at(Vector3.ZERO, 0.2)

	assert_float(_parameter(ring, &"glow_start")).is_equal(0.0)


func test_a_radius_of_zero_hides_it() -> void:
	var ring: OcclusionCutoutRing = _add_ring()
	ring.show_at(Vector3.ZERO, 0.2)

	ring.show_at(Vector3.ZERO, 0.0)

	assert_bool(ring.visible).is_false()


# The Ring of a cutout that stays out of its way: it has no probe, so it never opens.
func _add_ring() -> OcclusionCutoutRing:
	var cutout: OcclusionCutout = auto_free(CUTOUT.instantiate())
	add_child(cutout)
	cutout.set_process(false)
	return cutout.get_node(^"Ring")


func _parameter(ring: OcclusionCutoutRing, parameter: StringName) -> Variant:
	var material: ShaderMaterial = ring.material_override
	return material.get_shader_parameter(parameter)
