extends GdUnitTestSuite
## UiTooltip: names what the pointer rests on, a moment after it comes, and closes when
## it leaves or a press begins. What has no hint is not named. ARC-21, PLAT-11.

const UiStage := preload("res://tests/lib/ui/components/ui_stage.gd")

const TOOLTIP: PackedScene = preload("res://lib/ui/components/ui_tooltip.tscn")
const BUTTON: PackedScene = preload("res://lib/ui/components/ui_button.tscn")
const AT: Vector2 = Vector2(100.0, 100.0)
const FAR: Vector2 = Vector2(300.0, 600.0)

var _stage: UiStage
var _tooltip: UiTooltip
var _button: UiButton


func before_test() -> void:
	_stage = UiStage.new(self)
	_button = BUTTON.instantiate()
	_button.text = "Save"
	_button.hint = "Save the level"
	_button.hint_key = "S"
	_stage.add(_button, AT)
	_tooltip = TOOLTIP.instantiate()
	_tooltip.delay = 0.05
	_stage.add(_tooltip)
	UiTooltip.connect_all_in(_stage.root, _tooltip)
	await get_tree().process_frame


func test_it_starts_closed() -> void:
	assert_bool(_tooltip.visible).is_false()
	assert_object(_tooltip.get_named()).is_null()


func test_it_does_not_open_the_moment_the_pointer_comes() -> void:
	_stage.point_at(_stage.centre_of(_button))

	assert_bool(_tooltip.visible).is_false()


func test_it_opens_once_the_pointer_has_rested() -> void:
	_stage.point_at(_stage.centre_of(_button))

	await _wait_until_open()

	assert_object(_tooltip.get_named()).is_same(_button)
	assert_str((_tooltip.get_node("%Text") as Label).text).is_equal("Save the level")
	assert_str((_tooltip.get_node("%Key") as UiKeyHint).key).is_equal("S")


func test_it_opens_under_what_it_names() -> void:
	_stage.point_at(_stage.centre_of(_button))

	await _wait_until_open()

	assert_float(_tooltip.global_position.y).is_greater_equal(_button.get_global_rect().end.y)


func test_it_closes_when_the_pointer_leaves() -> void:
	_stage.point_at(_stage.centre_of(_button))
	await _wait_until_open()

	_stage.point_at(FAR)

	assert_bool(_tooltip.visible).is_false()


func test_it_closes_when_a_press_begins() -> void:
	_stage.point_at(_stage.centre_of(_button))
	await _wait_until_open()

	_stage.screen.press(0, _stage.centre_of(_button))

	assert_bool(_tooltip.visible).is_false()


func test_what_has_no_hint_is_not_named() -> void:
	_button.hint = ""
	_stage.point_at(_stage.centre_of(_button))

	await get_tree().create_timer(0.2).timeout

	assert_bool(_tooltip.visible).is_false()


func _wait_until_open() -> void:
	for _frame: int in UiStage.MAX_FRAMES:
		if _tooltip.visible:
			return
		await get_tree().process_frame
