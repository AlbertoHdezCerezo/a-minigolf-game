extends GdUnitTestSuite
## LevelEditorRampHandles: three buttons that each open one slider, which says how the ramp
## shown should be and when it is held, and one that asks for the ramp to be removed.

var _handles: LevelEditorRampHandles
var _tuned: Array[LevelRamp]
var _events: Array[StringName]


func before_test() -> void:
	_handles = auto_free(LevelEditorRampHandles.new())
	add_child(_handles)
	_tuned = []
	_events = []
	_handles.tuned.connect(func(ramp: LevelRamp) -> void: _tuned.append(ramp))
	_handles.tune_started.connect(func() -> void: _events.append(&"started"))
	_handles.tune_ended.connect(func() -> void: _events.append(&"ended"))
	_handles.remove_requested.connect(func() -> void: _events.append(&"remove"))


@warning_ignore("unused_parameter")
func test_a_slider_goes_from_the_least_to_the_most_a_ramp_can_have(
	which: StringName,
	share: float,
	curve: float,
	slope: float,
	width: float,
	words: String,
	_test_parameters := [
		[&"curve", 0.0, 0.0, 0.6, 1.0, "Curvature 0%"],
		[&"curve", 0.5, 0.45, 0.6, 1.0, "Curvature 50%"],
		[&"curve", 1.0, 0.9, 0.6, 1.0, "Curvature 100%"],
		[&"slope", 0.0, 0.45, 0.0, 1.0, "Even slope"],
		[&"slope", 0.1, 0.45, 0.1, 1.0, "Even slope"],
		[&"slope", 0.75, 0.45, 0.75, 1.0, "Eased ends 75%"],
		[&"width", 0.0, 0.45, 0.6, 0.5, "Width 0.5 tiles"],
		# A width is a whole number of quarter tiles: half way from 0.5 to 3 is 1.75.
		[&"width", 0.5, 0.45, 0.6, 1.75, "Width 1.75 tiles"],
		[&"width", 1.0, 0.45, 0.6, 3.0, "Width 3.0 tiles"],
	]
) -> void:
	var tuned: LevelRamp = LevelEditorRampHandles.with_share(_ramp(), which, share)

	assert_float(tuned.curve).is_equal_approx(curve, 0.001)
	assert_float(tuned.slope).is_equal_approx(slope, 0.001)
	assert_float(tuned.width).is_equal_approx(width, 0.001)
	assert_str(LevelEditorRampHandles.words_of(tuned, which)).is_equal(words)
	assert_float(LevelEditorRampHandles.share_of(tuned, which)).is_equal_approx(share, 0.01)


func test_a_ramp_no_wider_than_the_narrowest_has_a_full_width_slider() -> void:
	var ramp: LevelRamp = _ramp()
	ramp.from.cells = Rect2i(0, 0, 1, 1)
	ramp.width = 1.0
	# One tile is the widest a ramp between two sides of one tile can be.
	assert_float(LevelEditorRampHandles.share_of(ramp, &"width")).is_equal(1.0)
	assert_float(LevelEditorRampHandles.with_share(ramp, &"width", 0.0).width).is_equal(0.5)


func test_it_opens_on_the_curve_and_each_button_opens_its_own_slider() -> void:
	_handles.show_ramp(_ramp())
	var pill: Control = _handles.get_node("Slider")
	var words: Label = _handles.find_child("Words", true, false)
	var slider: HSlider = _handles.find_child("Value", true, false)
	assert_str(String(_handles.property)).is_equal("curve")
	assert_bool(_button("Curvature").button_pressed).is_true()
	assert_str(words.text).is_equal("Curvature 50%")
	assert_float(slider.value).is_equal_approx(0.5, 0.001)

	_button("Width").button_pressed = true

	assert_str(String(_handles.property)).is_equal("width")
	assert_bool(_button("Curvature").button_pressed).is_false()
	assert_str(words.text).is_equal("Width 1.0 tiles")
	assert_float(slider.value).is_equal_approx(0.2, 0.001)
	assert_str(slider.tooltip_text).is_equal("Width")

	# One slider is always open: the button of the open one stays down.
	_button("Width").button_pressed = false
	assert_bool(pill.visible).is_true()
	assert_bool(_button("Width").button_pressed).is_true()
	_button("Inclination").button_pressed = true
	assert_str(words.text).is_equal("Eased ends 60%")
	assert_array(_tuned).is_empty()


func test_it_keeps_its_size_whatever_its_slider_says_and_stops_clicks_on_the_level() -> void:
	_handles.show_ramp(_ramp())
	var slider: HSlider = _handles.find_child("Value", true, false)
	await get_tree().process_frame
	var size: Vector2 = _handles.size

	for which: StringName in [&"slope", &"width", &"curve"]:
		_handles.property = which
		for share: float in [0.0, 0.1, 1.0]:
			slider.value = share
			await get_tree().process_frame
			assert_vector(_handles.size).is_equal(size)

	# A click between the buttons is a click on the handles.
	assert_int(_handles.mouse_filter).is_equal(Control.MOUSE_FILTER_STOP)


func test_the_slider_says_how_the_ramp_should_be_and_when_it_is_held() -> void:
	_handles.show_ramp(_ramp())
	var slider: HSlider = _handles.find_child("Value", true, false)
	var words: Label = _handles.find_child("Words", true, false)

	slider.drag_started.emit()
	slider.value = 1.0
	slider.drag_ended.emit(true)

	assert_array(_events).is_equal([&"started", &"ended"])
	assert_int(_tuned.size()).is_equal(1)
	assert_float(_tuned[0].curve).is_equal(0.9)
	assert_float(_tuned[0].slope).is_equal(0.6)
	assert_str(words.text).is_equal("Curvature 100%")
	# A slider that is hidden while it is held says it was let go: it never will otherwise.
	slider.drag_started.emit()
	_handles.visible = false
	assert_array(_events).is_equal([&"started", &"ended", &"started", &"ended"])
	_handles.visible = true
	slider.drag_ended.emit(false)
	assert_int(_events.size()).is_equal(4)
	# And so does one that leaves the tree while it is held.
	slider.drag_started.emit()
	remove_child(_handles)
	assert_int(_events.size()).is_equal(6)
	add_child(_handles)
	# Showing a ramp says nothing back.
	_handles.show_ramp(_ramp())
	assert_int(_tuned.size()).is_equal(1)
	assert_float(slider.value).is_equal_approx(0.5, 0.001)


func test_the_last_button_asks_for_the_ramp_to_be_removed() -> void:
	_button("Remove").pressed.emit()

	assert_array(_events).is_equal([&"remove"])
	assert_str(_button("Remove").tooltip_text).is_equal("Remove ramp")


## A ramp from a side three tiles long, tuned as a new one is.
func _ramp() -> LevelRamp:
	var ramp := LevelRamp.new(
		LevelRampEnd.new(0, Rect2i(0, 0, 1, 3), GridSide.EAST),
		LevelRampEnd.new(2, Rect2i(5, 0, 1, 1), GridSide.WEST)
	)
	ramp.curve = 0.45
	ramp.slope = 0.6
	return ramp


func _button(called: String) -> LevelEditorButton:
	return _handles.get_node("Buttons/" + called)
