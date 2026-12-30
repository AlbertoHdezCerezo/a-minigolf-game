extends GdUnitTestSuite
## OcclusionCutout's fade: its circle grows and shrinks over the config's fade time and
## along its curve, also when it is switched off, and one that turns round half way takes only
## the time of the way left.
## The probe of these specs is set by hand. SCN-07, ARC-07, DBG-01.

const CUTOUT: PackedScene = preload("res://lib/occlusion/occlusion_cutout.tscn")


func test_the_circle_takes_its_fade_time_to_open() -> void:
	var cutout: OcclusionCutout = _add_cutout(false)
	cutout.config.fade_time = 10.0

	cutout.probe.is_hidden = true
	await _settle()

	assert_float(cutout.parameters.radius).is_between(0.0001, cutout.config.radius - 0.0001)


func test_the_circle_takes_its_fade_time_to_close() -> void:
	var cutout: OcclusionCutout = _add_cutout()
	await _settle()
	cutout.config.fade_time = 10.0

	cutout.probe.is_hidden = false
	await _settle()

	assert_float(cutout.parameters.radius).is_between(0.0001, cutout.config.radius - 0.0001)


func test_the_circle_takes_its_fade_time_to_close_when_switched_off() -> void:
	var cutout: OcclusionCutout = _add_cutout()
	await _settle()
	cutout.config.fade_time = 10.0

	cutout.is_enabled = false
	await _settle()

	assert_float(cutout.parameters.radius).is_between(0.0001, cutout.config.radius - 0.0001)


func test_a_circle_that_turns_round_half_way_takes_only_the_time_of_the_way_left() -> void:
	var cutout: OcclusionCutout = _add_cutout(false)
	cutout.config.fade_time = 100.0
	cutout.probe.is_hidden = true
	await _settle()

	# It has barely opened: closing again is over within the frames of _settle.
	cutout.config.fade_time = 1.0
	cutout.probe.is_hidden = false
	await _settle()
	await _settle()

	assert_float(cutout.parameters.radius).is_equal(0.0)


func test_the_circle_follows_the_curve_of_its_config() -> void:
	var cutout: OcclusionCutout = _add_cutout(false)
	cutout.config.fade_time = 10.0
	cutout.config.fade_transition = Tween.TRANS_LINEAR
	cutout.probe.is_hidden = true
	await _settle()
	var linear_radius: float = cutout.parameters.radius

	cutout.probe.is_hidden = false
	cutout.config.fade_time = 0.0
	cutout.probe.is_hidden = true
	cutout.probe.is_hidden = false
	await _settle()
	cutout.config.fade_time = 10.0
	cutout.config.fade_transition = Tween.TRANS_EXPO
	cutout.probe.is_hidden = true
	await _settle()

	# Expo, eased out, starts much faster than a straight line.
	assert_float(cutout.parameters.radius).is_greater(linear_radius * 2.0)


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


func _settle() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
