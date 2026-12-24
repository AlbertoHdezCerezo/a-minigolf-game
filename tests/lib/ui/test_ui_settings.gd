extends GdUnitTestSuite
## UiSettings: the text scale stays between its limits, and every change is announced.
## PLAT-11.

var _settings: UiSettings


func before_test() -> void:
	_settings = UiSettings.new()


func test_the_text_starts_at_its_designed_size() -> void:
	assert_float(_settings.text_scale).is_equal(1.0)


func test_motion_starts_on() -> void:
	assert_bool(_settings.reduces_motion).is_false()


func test_a_text_scale_too_small_is_kept_at_the_smallest() -> void:
	_settings.text_scale = 0.1

	assert_float(_settings.text_scale).is_equal(UiSettings.MIN_TEXT_SCALE)


func test_a_text_scale_too_large_is_kept_at_the_largest() -> void:
	_settings.text_scale = 9.0

	assert_float(_settings.text_scale).is_equal(UiSettings.MAX_TEXT_SCALE)


func test_a_new_text_scale_is_announced() -> void:
	monitor_signals(_settings, false)

	_settings.text_scale = 1.2

	await assert_signal(_settings).is_emitted("changed")


func test_asking_for_less_motion_is_announced() -> void:
	monitor_signals(_settings, false)

	_settings.reduces_motion = true

	await assert_signal(_settings).is_emitted("changed")


func test_a_keyboard_is_there_until_it_is_told_otherwise() -> void:
	assert_bool(_settings.has_keyboard).is_true()


func test_a_keyboard_gone_is_announced() -> void:
	var changes: Array[bool] = []
	_settings.changed.connect(func() -> void: changes.append(true))

	_settings.has_keyboard = false

	assert_int(changes.size()).is_equal(1)
