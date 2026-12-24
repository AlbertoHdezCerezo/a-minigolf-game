extends GdUnitTestSuite
## LoopController: it is off until it is given the focus; off, neither it nor the nodes under
## it receive input; on, they do. ARC-17.

var _controller: LoopController
var _reader: InputReader


## A node that counts the input it receives.
class InputReader:
	extends Node
	var received: int = 0

	func _unhandled_input(_event: InputEvent) -> void:
		received += 1


func before_test() -> void:
	_controller = auto_free(LoopController.new())
	_reader = InputReader.new()
	_controller.add_child(_reader)
	add_child(_controller)


func test_a_new_controller_is_off() -> void:
	assert_bool(_controller.enabled).is_false()


func test_off_the_nodes_under_it_receive_no_input() -> void:
	_press_a_key()

	assert_int(_reader.received).is_equal(0)


func test_on_the_nodes_under_it_receive_input() -> void:
	_controller.enabled = true

	_press_a_key()

	assert_int(_reader.received).is_equal(1)


func test_turned_off_again_the_nodes_under_it_receive_no_input() -> void:
	_controller.enabled = true
	_controller.enabled = false

	_press_a_key()

	assert_int(_reader.received).is_equal(0)


func test_it_says_when_it_is_turned_on_or_off() -> void:
	var changes: Array[bool] = []
	_controller.enabled_changed.connect(func(is_enabled: bool) -> void: changes.append(is_enabled))

	_controller.enabled = true
	_controller.enabled = true
	_controller.enabled = false

	assert_array(changes).is_equal([true, false])


func _press_a_key() -> void:
	var key := InputEventKey.new()
	key.physical_keycode = KEY_SPACE
	key.pressed = true
	get_viewport().push_input(key)
