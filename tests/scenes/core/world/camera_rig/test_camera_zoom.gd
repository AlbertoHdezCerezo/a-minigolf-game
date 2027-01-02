extends GdUnitTestSuite
## CameraZoom: the zoom stays between the whole hole and the closest view once settled, eases
## the same at any frame rate, and says how much the view has left the middle of the hole.
## SCN-03, SCN-08, ARC-06.

const TOLERANCE: float = 0.0001
const FRAME: float = 1.0 / 60.0

var _config: CameraConfig
var _zoom: CameraZoom


func before_test() -> void:
	_config = CameraConfig.new()
	_zoom = CameraZoom.new(_config)


func test_it_starts_at_the_whole_hole_on_its_middle() -> void:
	assert_float(_zoom.zoom).is_equal(1.0)
	assert_float(_zoom.centring).is_equal(0.0)


func test_zooming_in_eases_towards_the_target() -> void:
	_zoom.zoom_by(2.0)

	var is_moving: bool = _zoom.step(FRAME)

	assert_bool(is_moving).is_true()
	assert_float(_zoom.zoom).is_between(1.001, 1.999)
	assert_float(_zoom.target_zoom).is_equal_approx(2.0, TOLERANCE)


func test_the_easing_ends_on_the_target() -> void:
	_zoom.zoom_by(2.0)

	_finish()

	assert_float(_zoom.zoom).is_equal_approx(2.0, TOLERANCE)


func test_the_easing_is_the_same_at_any_frame_rate() -> void:
	var other := CameraZoom.new(_config)
	_zoom.zoom_by(2.0)
	other.zoom_by(2.0)

	_zoom.step(0.1)
	for _step: int in 10:
		other.step(0.01)

	assert_float(_zoom.zoom).is_equal_approx(other.zoom, TOLERANCE)


func test_a_pinch_can_pass_the_closest_zoom_a_little_and_settles_back() -> void:
	_zoom.zoom_by(100.0)
	var passed: float = _zoom.target_zoom

	_zoom.settle()

	assert_float(passed).is_equal_approx(
		_config.zoom_max * (1.0 + _config.zoom_overshoot), TOLERANCE
	)
	assert_float(_zoom.target_zoom).is_equal_approx(_config.zoom_max, TOLERANCE)


func test_a_pinch_can_pass_the_whole_hole_a_little_and_settles_back() -> void:
	_zoom.zoom_by(0.01)
	var passed: float = _zoom.target_zoom

	_zoom.settle()

	assert_float(passed).is_equal_approx(1.0 / (1.0 + _config.zoom_overshoot), TOLERANCE)
	assert_float(_zoom.target_zoom).is_equal_approx(1.0, TOLERANCE)


func test_it_goes_further_than_the_whole_hole_when_it_may() -> void:
	_zoom.zoom_min = 0.5

	_zoom.zoom_by(0.01)
	_zoom.settle()

	assert_float(_zoom.target_zoom).is_equal_approx(0.5, 0.0001)
	assert_float(_zoom.centring).is_equal(0.0)


func test_the_view_glides_from_the_middle_of_the_hole_as_it_zooms_in() -> void:
	_zoom.zoom_by((1.0 + _config.zoom_centred_at) / 2.0)
	_finish()

	assert_float(_zoom.centring).is_between(0.05, 0.95)


func test_the_view_is_centred_from_the_configured_zoom_on() -> void:
	_zoom.zoom_by(_config.zoom_centred_at)
	_finish()
	var at_it: float = _zoom.centring
	_zoom.zoom_by(1.5)
	_finish()

	assert_float(at_it).is_equal_approx(1.0, TOLERANCE)
	assert_float(_zoom.centring).is_equal(1.0)


func test_passed_the_whole_hole_the_view_stays_on_its_middle() -> void:
	_zoom.zoom_by(0.01)
	_finish()

	assert_float(_zoom.centring).is_equal(0.0)


func test_reset_heads_back_to_the_whole_hole_eased_or_at_once() -> void:
	_zoom.zoom_by(2.0)
	_finish()

	_zoom.reset()
	var eased: float = _zoom.zoom
	_zoom.reset(false)

	assert_float(eased).is_equal_approx(2.0, TOLERANCE)
	assert_float(_zoom.zoom).is_equal(1.0)


## Steps until the zoom is settled.
func _finish() -> void:
	for _step: int in 1000:
		if not _zoom.step(FRAME):
			return
	fail("The zoom never settled.")
