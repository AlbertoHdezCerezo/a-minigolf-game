extends GdUnitTestSuite
## OcclusionCutout's switch: switched off it cuts nothing, whatever its probe says, and
## switched on again it opens if its target is still hidden; and its start over, which closes
## it at once. The probe of these specs is set by hand. SCN-07, ARC-07.

const CUTOUT: PackedScene = preload("res://lib/occlusion/occlusion_cutout.tscn")


func test_a_cutout_switched_off_closes_the_circle() -> void:
	var cutout: OcclusionCutout = _add_cutout()
	await _settle()

	cutout.is_enabled = false
	await _settle()

	assert_float(cutout.parameters.radius).is_equal(0.0)


func test_a_cutout_switched_off_stays_closed_when_its_target_gets_hidden() -> void:
	var cutout: OcclusionCutout = _add_cutout(false)
	cutout.is_enabled = false

	cutout.probe.is_hidden = true
	await _settle()

	assert_float(cutout.parameters.radius).is_equal(0.0)


func test_a_cutout_switched_on_again_opens_if_its_target_is_still_hidden() -> void:
	var cutout: OcclusionCutout = _add_cutout()
	cutout.is_enabled = false
	await _settle()

	cutout.is_enabled = true
	await _settle()

	assert_float(cutout.parameters.radius).is_equal_approx(cutout.config.radius, 0.0001)


func test_a_cutout_switched_on_again_stays_closed_while_its_target_is_in_view() -> void:
	var cutout: OcclusionCutout = _add_cutout(false)
	cutout.is_enabled = false

	cutout.is_enabled = true
	await _settle()

	assert_float(cutout.parameters.radius).is_equal(0.0)


func test_a_cutout_that_starts_again_closes_the_circle_at_once_whatever_its_fade_time() -> void:
	var cutout: OcclusionCutout = _add_cutout()
	await _settle()
	cutout.config.fade_time = 10.0

	cutout.start_again()
	await _settle()

	assert_float(cutout.parameters.radius).is_equal(0.0)


func test_a_cutout_that_started_again_opens_when_its_target_is_seen_to_be_hidden() -> void:
	var cutout: OcclusionCutout = _add_cutout()
	cutout.start_again()

	cutout.probe.is_hidden = true
	await _settle()

	assert_float(cutout.parameters.radius).is_equal_approx(cutout.config.radius, 0.0001)


# A cutout in the tree, with a probe set by hand, which jumps open and closed.
func _add_cutout(is_hidden: bool = true) -> OcclusionCutout:
	var probe: OcclusionProbe = auto_free(OcclusionProbe.new())
	add_child(probe)
	# Nothing casts rays here: the specs say what the probe sees.
	probe.set_physics_process(false)
	probe.is_hidden = is_hidden
	var cutout: OcclusionCutout = auto_free(CUTOUT.instantiate())
	cutout.config = OcclusionCutoutConfig.new()
	cutout.config.fade_time = 0.0
	cutout.probe = probe
	add_child(cutout)
	return cutout


func _settle() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
