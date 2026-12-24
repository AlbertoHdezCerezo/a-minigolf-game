extends GdUnitTestSuite
## UiBackdrop: one copy of the screen around every panel that shows, as far as its
## margin, in the screen's own pixels; it follows the panels and copies nothing while none
## shows. ARC-21, PLAT-08.

const TOLERANCE: Vector2 = Vector2.ONE * 0.01
const FIRST_AT: Vector2 = Vector2(20.0, 30.0)
const SECOND_AT: Vector2 = Vector2(200.0, 300.0)
const MARGIN: float = 48.0
const SIZE: Vector2 = Vector2(80.0, 32.0)

var _backdrop: UiBackdrop
var _first: UiPanel
var _second: UiPanel


func before_test() -> void:
	var root: Control = auto_free(Control.new())
	_first = _panel_at(FIRST_AT)
	_second = _panel_at(SECOND_AT)
	_backdrop = UiBackdrop.new()
	_backdrop.margin = MARGIN
	_backdrop.panels = [_first, _second]
	root.add_child(_backdrop)
	root.add_child(_first)
	root.add_child(_second)
	add_child(root)


func test_it_copies_the_screen_around_every_panel() -> void:
	_assert_copies(_around(_first).merge(_around(_second)))


func test_it_follows_a_panel_that_moves() -> void:
	_second.position = SECOND_AT + Vector2(50.0, 50.0)

	_assert_copies(_around(_first).merge(_around(_second)))


func test_a_hidden_panel_is_left_out() -> void:
	_second.hide()

	_assert_copies(_around(_first))


func test_a_panel_that_is_not_solid_at_all_is_left_out() -> void:
	_first.opacity = 0.0

	_assert_copies(_around(_second))


func test_a_wider_margin_copies_further_around() -> void:
	_first.hide()

	_backdrop.margin = MARGIN * 2.0

	_assert_copies(_second.get_shown_rect().grow(MARGIN * 2.0))


func test_with_no_panel_to_show_it_copies_nothing() -> void:
	_first.hide()
	_second.hide()

	assert_bool(_backdrop.visible).is_false()


func test_it_copies_again_when_a_panel_comes_back() -> void:
	_first.hide()
	_second.hide()

	_second.show()

	assert_bool(_backdrop.visible).is_true()
	_assert_copies(_around(_second))


func test_a_panel_that_is_freed_is_left_out() -> void:
	_first.queue_free()
	await get_tree().process_frame

	_second.position = SECOND_AT + Vector2(50.0, 50.0)

	_assert_copies(_around(_second))


func test_a_panel_taken_out_of_the_tree_is_left_out() -> void:
	_first.get_parent().remove_child(_first)

	_assert_copies(_around(_second))
	auto_free(_first)


func test_a_panel_given_later_is_followed_too() -> void:
	var third: UiPanel = _panel_at(SECOND_AT * 1.2)
	_backdrop.get_parent().add_child(third)

	_backdrop.panels = [_first, _second, third]
	third.position = SECOND_AT * 1.5

	_assert_copies(_around(_first).merge(_around(_second)).merge(_around(third)))


func _panel_at(at: Vector2) -> UiPanel:
	var panel: UiPanel = UiPanel.new()
	panel.position = at
	panel.custom_minimum_size = SIZE
	return panel


func _around(panel: UiPanel) -> Rect2:
	return panel.get_shown_rect().grow(MARGIN)


func _assert_copies(around: Rect2) -> void:
	var expected: Rect2 = get_viewport().get_final_transform() * around
	assert_vector(_backdrop.rect.position).is_equal_approx(expected.position, TOLERANCE)
	assert_vector(_backdrop.rect.size).is_equal_approx(expected.size, TOLERANCE)
