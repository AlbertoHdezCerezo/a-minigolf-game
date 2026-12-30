extends GdUnitTestSuite
## OcclusionCutout's kept parts: they stay whole in the circle, from the moment it opens; one that
## joins or leaves them later does so over the fade time. The probe of these specs is set by
## hand. SCN-07, ARC-07.

const CUTOUT: PackedScene = preload("res://lib/occlusion/occlusion_cutout.tscn")
const PART: int = 300
const WHOLE: int = 255

var _cutout: OcclusionCutout


func before_test() -> void:
	var probe: OcclusionProbe = auto_free(OcclusionProbe.new())
	add_child(probe)
	probe.set_physics_process(false)
	_cutout = auto_free(CUTOUT.instantiate())
	_cutout.config = OcclusionCutoutConfig.new()
	_cutout.config.fade_time = 10.0
	_cutout.probe = probe
	add_child(_cutout)


func test_every_part_is_cut_unless_it_is_kept() -> void:
	await _open()

	assert_int(_cutout.parameters.kept[PART]).is_equal(0)


func test_a_part_kept_before_the_circle_opens_is_whole_at_once() -> void:
	_cutout.kept_parts = [PART]

	await _open()

	assert_int(_cutout.parameters.kept[PART]).is_equal(WHOLE)
	assert_int(_cutout.parameters.kept[PART + 1]).is_equal(0)


func test_a_part_joins_an_open_circle_over_the_fade_time() -> void:
	await _open()

	_cutout.config.fade_time = 0.1
	_cutout.kept_parts = [PART]
	await _wait(1)

	assert_int(_cutout.parameters.kept[PART]).is_between(1, WHOLE - 1)


func test_a_part_that_is_no_longer_kept_is_cut_in_the_end() -> void:
	_cutout.kept_parts = [PART]
	await _open()

	_cutout.kept_parts = []
	_cutout.config.fade_time = 0.0
	await _wait(1)

	assert_int(_cutout.parameters.kept[PART]).is_equal(0)


func _open() -> void:
	_cutout.probe.is_hidden = true
	await _wait(3)


func _wait(frames: int) -> void:
	for frame: int in frames:
		await get_tree().process_frame
