extends GdUnitTestSuite
## UiSelect: one of many, shown as the picked one until it is opened. A press opens its
## menu; a pill picks its option, closes it and says so; a press outside, Esc, or the
## picked pill close it and say nothing. ARC-21, ARC-11, PLAT-11.

const UiStage := preload("res://tests/lib/ui/components/ui_stage.gd")

const SELECT: PackedScene = preload("res://lib/ui/components/ui_select.tscn")
const AT: Vector2 = Vector2(40.0, 100.0)
const FAR: Vector2 = Vector2(320.0, 700.0)

var _stage: UiStage
var _select: UiSelect
var _picks: Array[int] = []


func before_test() -> void:
	_stage = UiStage.new(self)
	_picks = []
	_select = SELECT.instantiate()
	_select.options = PackedStringArray(["Coral", "Moon", "Rose"])
	_stage.add(_select, AT)
	_select.picked.connect(func(index: int) -> void: _picks.append(index))
	await get_tree().process_frame


func test_it_shows_the_picked_option() -> void:
	assert_str(_select.text).is_equal("Coral")


func test_an_option_picked_from_code_is_shown_and_says_nothing() -> void:
	_select.picked_index = 2

	assert_str(_select.text).is_equal("Rose")
	assert_array(_picks).is_empty()


func test_it_starts_closed() -> void:
	assert_bool(_select.is_open()).is_false()


func test_a_press_opens_its_menu_under_it() -> void:
	_stage.tap(_select)

	assert_bool(_select.is_open()).is_true()
	assert_float(_menu().global_position.y).is_greater_equal(_select.get_global_rect().end.y)
	assert_bool(_select.get_option(0).is_on).is_true()


func test_a_second_press_closes_it() -> void:
	_stage.tap(_select)

	_stage.tap(_select)

	assert_bool(_select.is_open()).is_false()


func test_a_pill_picks_its_option_and_closes_the_menu() -> void:
	await _open()

	_stage.tap(_select.get_option(1))

	assert_array(_picks).is_equal([1])
	assert_str(_select.text).is_equal("Moon")
	assert_bool(_select.is_open()).is_false()


func test_the_picked_pill_closes_the_menu_and_says_nothing() -> void:
	await _open()

	_stage.tap(_select.get_option(0))

	assert_array(_picks).is_empty()
	assert_bool(_select.is_open()).is_false()


func test_a_press_outside_closes_it() -> void:
	await _open()

	_stage.screen.tap(0, FAR)

	assert_bool(_select.is_open()).is_false()
	assert_array(_picks).is_empty()


func test_esc_closes_it() -> void:
	await _open()

	_stage.press_action(&"ui_cancel")

	assert_bool(_select.is_open()).is_false()


func test_near_the_bottom_its_menu_opens_above_it() -> void:
	_select.position.y = get_viewport().get_visible_rect().size.y - _select.size.y - 4.0

	await _open()

	assert_float(_menu().get_global_rect().end.y).is_less_equal(_select.global_position.y)


func _menu() -> Control:
	return _select.get_node("%Menu")


func _open() -> void:
	_select.open()
	await get_tree().process_frame
	await get_tree().process_frame


func test_given_a_gradient_for_each_option_it_shows_a_sample_of_the_picked_one() -> void:
	var first := Gradient.new()
	var second := Gradient.new()
	_select.swatches = [first, second] as Array[Gradient]
	_select.picked_index = 1

	var samples: Array[Node] = _select.find_children("*", "UiGradientSwatch", true, false)
	var own: UiGradientSwatch = samples[0]
	assert_bool(own.visible).is_true()
	assert_object(own.gradient).is_same(second)
	assert_float(own.custom_minimum_size.x).is_greater(8.0)
	var words: Label = _select.get_node("%Text")
	assert_int(words.horizontal_alignment).is_equal(HORIZONTAL_ALIGNMENT_CENTER)
	# One of its own, and one for each of the two options that have a gradient.
	assert_int(samples.size()).is_equal(3)
