extends GdUnitTestSuite
## UiFinger: follows one finger from a press on its control until it lifts, wherever it
## goes, and takes no other meanwhile. ARC-21, ARC-11.

const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")

const AT: Vector2 = Vector2(40.0, 40.0)
const ON_IT: Vector2 = AT + Vector2(10.0, 10.0)
const FAR: Vector2 = Vector2(300.0, 400.0)


## Counts the presses that get past the UI.
class WorldReader:
	extends Node
	var presses: int = 0

	func _unhandled_input(event: InputEvent) -> void:
		var touch: InputEventScreenTouch = event as InputEventScreenTouch
		if touch != null and touch.pressed:
			presses += 1


var _control: Control
var _finger: UiFinger
var _screen: FakeTouchScreen
var _events: Array[String] = []


func before_test() -> void:
	_events = []
	_control = auto_free(Control.new())
	_control.position = AT
	_control.size = Vector2(60.0, 30.0)
	_finger = UiFinger.new()
	_control.add_child(_finger)
	add_child(_control)
	_finger.went_down.connect(func(_at: Vector2) -> void: _events.append("down"))
	_finger.moved.connect(func(_at: Vector2) -> void: _events.append("moved"))
	_finger.lifted.connect(func(_at: Vector2) -> void: _events.append("lifted"))
	_finger.called_off.connect(func() -> void: _events.append("off"))
	_screen = FakeTouchScreen.new(get_viewport())


func test_a_press_on_its_control_is_followed_until_it_lifts() -> void:
	_screen.press(0, ON_IT)
	_screen.drag(0, FAR)
	_screen.release(0)

	assert_array(_events).is_equal(["down", "moved", "lifted"])


func test_it_says_where_the_finger_went_down_on_the_screen() -> void:
	_screen.press(0, ON_IT)

	assert_object(_finger.get_start()).is_equal(ON_IT)


func test_a_press_beside_its_control_is_not_followed() -> void:
	_screen.tap(0, FAR)

	assert_array(_events).is_empty()


func test_a_second_finger_is_left_alone() -> void:
	_screen.press(0, ON_IT)

	_screen.tap(1, ON_IT)

	assert_array(_events).is_equal(["down"])


func test_a_touch_the_system_takes_calls_the_press_off() -> void:
	_screen.press(0, ON_IT)

	_screen.cancel(0)

	assert_array(_events).is_equal(["down", "off"])


func test_turned_off_it_calls_the_press_off_and_takes_no_other() -> void:
	_screen.press(0, ON_IT)

	_finger.enabled = false
	_screen.release(0)
	_screen.tap(0, ON_IT)

	assert_array(_events).is_equal(["down", "off"])


func test_it_follows_a_finger_it_is_given() -> void:
	_screen.press(0, FAR)

	_finger.follow(0, FAR)
	_screen.release(0)

	assert_array(_events).is_equal(["down", "lifted"])


func test_a_second_finger_on_its_control_goes_no_further() -> void:
	var world: WorldReader = auto_free(WorldReader.new())
	add_child(world)
	_screen.press(0, ON_IT)

	_screen.press(1, ON_IT)

	assert_int(world.presses).is_equal(0)


func test_its_finger_pressed_again_without_its_lift_calls_the_press_off() -> void:
	_screen.press(0, ON_IT)

	_screen.press(0, FAR)
	_screen.drag(0, FAR + Vector2(10.0, 0.0))

	assert_array(_events).is_equal(["down", "off"])


func test_the_app_losing_the_focus_calls_the_press_off() -> void:
	_screen.press(0, ON_IT)

	_finger.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)

	assert_array(_events).is_equal(["down", "off"])


func test_its_control_hidden_calls_the_press_off() -> void:
	_screen.press(0, ON_IT)

	_control.visible = false

	assert_array(_events).is_equal(["down", "off"])


func test_the_presses_under_a_root_are_called_off_together() -> void:
	_screen.press(0, ON_IT)

	UiFinger.call_off_all_in(self)

	assert_array(_events).is_equal(["down", "off"])
