extends GdUnitTestSuite
## DraggableControl: grabbed on its control and nowhere else, with a press and with a double
## press alike; a control smaller than a fingertip is grabbed a fingertip wide; a hidden one
## is not grabbed at all. HUD-03, ARC-11.

const AT: Vector2 = Vector2(100.0, 200.0)
const SIZE: Vector2 = Vector2(120.0, 80.0)
const SMALL: Vector2 = Vector2(10.0, 10.0)

var _control: Control
var _draggable: DraggableControl
var _config: InputConfig


func before_test() -> void:
	_config = InputConfig.new()
	_control = auto_free(Control.new())
	_control.position = AT
	_control.size = SIZE
	add_child(_control)
	_draggable = DraggableControl.new()
	_draggable.control = _control
	_draggable.input_config = _config
	_control.add_child(_draggable)


func test_a_press_on_the_control_is_taken() -> void:
	assert_bool(_draggable.accepts(_press_at(AT + SIZE / 2.0, 1))).is_true()


func test_a_double_press_on_the_control_is_taken_too() -> void:
	assert_bool(_draggable.accepts(_press_at(AT + SIZE / 2.0, 2))).is_true()


func test_a_press_beside_the_control_is_not_taken() -> void:
	assert_bool(_draggable.accepts(_press_at(AT - Vector2(5.0, 0.0), 1))).is_false()
	assert_bool(_draggable.accepts(_press_at(AT + SIZE + Vector2(0.0, 5.0), 1))).is_false()


func test_a_small_control_is_still_a_fingertip_wide() -> void:
	_control.size = SMALL

	var near: Vector2 = Vector2(0.9 * _fingertip() / 2.0, 0.0)

	assert_float(near.x).is_greater(SMALL.x)
	assert_bool(_draggable.is_over(AT + SMALL / 2.0 + near)).is_true()


func test_a_small_control_is_not_grabbed_past_a_fingertip() -> void:
	_control.size = SMALL

	var past: Vector2 = Vector2(1.1 * _fingertip() / 2.0, 0.0)

	assert_bool(_draggable.is_over(AT + SMALL / 2.0 + past)).is_false()


func test_a_hidden_control_is_not_taken() -> void:
	_control.hide()

	assert_bool(_draggable.accepts(_press_at(AT + SIZE / 2.0, 1))).is_false()


func test_a_control_moved_is_grabbed_where_it_now_is() -> void:
	_control.position = AT + SIZE * 2.0

	assert_bool(_draggable.is_over(AT + SIZE / 2.0)).is_false()
	assert_bool(_draggable.is_over(AT + SIZE * 2.5)).is_true()


func _press_at(at: Vector2, press_count: int) -> DragData:
	var drag := DragData.new()
	drag.start_position = at
	drag.press_count = press_count
	return drag


func _fingertip() -> float:
	return _config.min_touch_size * get_viewport().get_visible_rect().size.x


func test_a_fingertip_size_is_given_to_all_of_them_under_a_root() -> void:
	var other := InputConfig.new()
	var deeper := DraggableControl.new()
	_draggable.add_child(deeper)

	DraggableControl.configure_all_in(_control, other)

	assert_object(_draggable.input_config).is_same(other)
	assert_object(deeper.input_config).is_same(other)


func test_the_part_a_box_clips_away_is_not_grabbed() -> void:
	var box: Control = auto_free(Control.new())
	box.clip_contents = true
	box.position = AT
	box.size = SIZE / 2.0
	add_child(box)
	_control.reparent(box, false)
	_control.position = Vector2.ZERO

	assert_bool(_draggable.is_over(AT + SIZE / 4.0)).is_true()
	assert_bool(_draggable.is_over(AT + SIZE * 0.75)).is_false()
