extends GdUnitTestSuite
## StripScroll: the strip follows the finger, gives a little past its ends, goes on when it is
## flicked and always settles with a photo in the middle, without passing it. FRONT-04.

const COUNT: int = 5
const FRAME: float = 1.0 / 60.0
const SETTLED: float = 4.0
const TOLERANCE: float = 0.01

var _config: SingleHolePageConfig
var _scroll: StripScroll


func before_test() -> void:
	_config = SingleHolePageConfig.new()
	_scroll = StripScroll.new(_config)
	_scroll.count = COUNT


func test_held_it_follows_the_finger() -> void:
	_scroll.jump_to(1)
	_scroll.hold()

	_scroll.pull(0.6)
	_run(0.5)

	assert_float(_scroll.value).is_equal_approx(1.6, TOLERANCE)


func test_past_its_ends_it_gives_only_a_little() -> void:
	_scroll.hold()
	_scroll.pull(-1.0)
	assert_float(_scroll.value).is_equal_approx(-_config.held_back, TOLERANCE)

	_scroll.jump_to(COUNT - 1)
	_scroll.hold()
	_scroll.pull(1.0)
	assert_float(_scroll.value).is_equal_approx(COUNT - 1 + _config.held_back, TOLERANCE)


func test_let_go_it_settles_on_the_nearest_photo() -> void:
	_scroll.hold()
	_scroll.pull(1.4)
	_scroll.let_go(0.0)

	_run(SETTLED)

	assert_float(_scroll.value).is_equal_approx(1.0, TOLERANCE)


func test_flicked_it_goes_on_and_does_not_pass_the_photo_it_settles_on() -> void:
	_scroll.hold()
	_scroll.pull(0.3)
	_scroll.let_go(2.0 / _config.throw_time)
	var furthest: float = 0.0
	for frame: int in roundi(SETTLED / FRAME):
		_scroll.step(FRAME)
		furthest = maxf(furthest, _scroll.value)

	assert_int(_scroll.target).is_equal(2)
	assert_float(_scroll.value).is_equal_approx(2.0, TOLERANCE)
	assert_float(furthest).is_less(2.0 + TOLERANCE)


func test_the_hardest_flick_stops_at_the_last_photo() -> void:
	_scroll.hold()
	_scroll.let_go(1000.0)

	assert_int(_scroll.target).is_equal(mini(COUNT - 1, roundi(_config.throw_most)))


func test_it_tells_how_fast_it_goes() -> void:
	_scroll.go_to(3)
	_run(0.2)
	assert_float(_scroll.speed).is_greater(_config.hurried)

	_run(SETTLED)
	assert_float(_scroll.speed).is_less(_config.calm)


func test_it_is_settled_only_once_it_rests_on_a_photo_with_no_finger_on_it() -> void:
	_scroll.hold()
	_scroll.pull(1.0)
	_run(0.5)
	var held: bool = _scroll.is_settled()
	_scroll.go_to(3)
	_run(0.2)
	var rolling: bool = _scroll.is_settled()
	_run(SETTLED)

	assert_bool(held or rolling).is_false()
	assert_bool(_scroll.is_settled()).is_true()


func test_with_no_photos_it_stays_where_it_is() -> void:
	_scroll.count = 0

	_scroll.go_to(3)
	_run(1.0)

	assert_float(_scroll.value).is_equal(0.0)


func _run(seconds: float) -> void:
	for frame: int in roundi(seconds / FRAME):
		_scroll.step(FRAME)
