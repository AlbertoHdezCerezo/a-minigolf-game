extends GdUnitTestSuite
## UiWindow: a card over the screen. Open, it takes every press: one beside its card
## closes it, as do its cross and Esc, and what is on its card is still pressed. What it
## covers is not pressed, and hears no key pressed. ARC-21, ARC-11, PLAT-11.

const UiStage := preload("res://tests/lib/ui/components/ui_stage.gd")

const WINDOW: PackedScene = preload("res://lib/ui/components/ui_window.tscn")
const BUTTON: PackedScene = preload("res://lib/ui/components/ui_button.tscn")
## A corner of the screen, away from the card in its middle.
const BEHIND_AT: Vector2 = Vector2(10.0, 10.0)

var _stage: UiStage
var _window: UiWindow
var _behind: UiButton
var _inside: UiButton
var _closes: Array[bool] = []
var _behind_presses: Array[bool] = []
var _inside_presses: Array[bool] = []


## Something behind the window that listens to the keys, as the editor does.
class KeyListener:
	extends Node

	var heard: Array[bool]

	func _unhandled_key_input(event: InputEvent) -> void:
		heard.append(event.is_pressed())


func before_test() -> void:
	_stage = UiStage.new(self)
	_closes = []
	_behind_presses = []
	_inside_presses = []
	_behind = BUTTON.instantiate()
	_behind.text = "Behind"
	_stage.add(_behind, BEHIND_AT)
	_behind.pressed.connect(func() -> void: _behind_presses.append(true))
	_window = WINDOW.instantiate()
	_window.title = "Delete it?"
	_stage.add(_window)
	_inside = BUTTON.instantiate()
	_inside.text = "Delete"
	_window.get_body().add_child(_inside)
	_inside.pressed.connect(func() -> void: _inside_presses.append(true))
	_window.closed.connect(func() -> void: _closes.append(true))
	await get_tree().process_frame


func test_it_starts_closed_and_hidden() -> void:
	assert_bool(_window.is_open()).is_false()
	assert_bool(_window.visible).is_false()


func test_closed_what_it_would_cover_is_pressed() -> void:
	_stage.tap(_behind)

	assert_int(_behind_presses.size()).is_equal(1)


func test_open_it_shows_with_its_title() -> void:
	await _open()

	assert_bool(_window.visible).is_true()
	assert_str((_window.get_node("%Title") as Label).text).is_equal("Delete it?")


func test_open_its_card_is_in_the_middle() -> void:
	await _open()

	var middle: Vector2 = _window.get_global_rect().get_center()

	assert_float(_card().get_global_rect().get_center().x).is_equal_approx(middle.x, 1.0)
	assert_float(_card().get_global_rect().get_center().y).is_equal_approx(middle.y, 1.0)


func test_its_card_is_as_small_as_its_content_once_some_of_it_goes() -> void:
	await _open()
	var before: float = _card().size.y
	var more := Control.new()
	more.custom_minimum_size.y = 200.0
	_window.get_body().add_child(more)
	await get_tree().process_frame
	assert_float(_card().size.y).is_greater(before)

	more.hide()
	await get_tree().process_frame
	await get_tree().process_frame

	assert_float(_card().size.y).is_equal(before)


func test_open_what_it_covers_is_not_pressed() -> void:
	await _open()

	_stage.tap(_behind)

	assert_array(_behind_presses).is_empty()


func test_a_press_beside_its_card_closes_it() -> void:
	await _open()

	_stage.tap(_behind)

	assert_bool(_window.is_open()).is_false()
	assert_array(_closes).is_equal([true])


func test_what_is_on_its_card_is_pressed() -> void:
	await _open()

	_stage.tap(_inside)

	assert_int(_inside_presses.size()).is_equal(1)
	assert_bool(_window.is_open()).is_true()


func test_what_is_put_on_its_card_while_open_is_pressed() -> void:
	await _open()
	_inside.visible = false
	var later: UiButton = BUTTON.instantiate()
	var later_presses: Array[bool] = []
	later.pressed.connect(func() -> void: later_presses.append(true))
	_window.get_body().add_child(later)
	await get_tree().process_frame
	await get_tree().process_frame

	_stage.tap(later)

	assert_int(later_presses.size()).is_equal(1)


func test_a_press_on_its_card_keeps_it_open() -> void:
	await _open()

	_stage.screen.tap(0, _card().get_global_rect().position + Vector2(6.0, 6.0))

	assert_bool(_window.is_open()).is_true()


func test_its_cross_closes_it() -> void:
	await _open()

	_stage.tap(_window.get_node("%Close") as UiIconButton)

	assert_bool(_window.is_open()).is_false()
	assert_array(_closes).is_equal([true])


func test_esc_closes_it() -> void:
	await _open()

	_stage.press_action(&"ui_cancel")

	assert_bool(_window.is_open()).is_false()


func test_a_key_pressed_does_not_reach_what_it_covers() -> void:
	var heard: Array[bool] = _keys_heard_behind()
	await _open()

	_push_key(true)
	_push_key(false)
	assert_array(heard).is_equal([false])

	_window.close()
	_push_key(true)
	assert_array(heard).is_equal([false, true])


func test_one_that_is_not_modal_leaves_the_keys() -> void:
	var heard: Array[bool] = _keys_heard_behind()
	_window.is_modal = false
	await _open()

	_push_key(true)

	assert_array(heard).is_equal([true])


func test_closed_again_what_it_covered_is_pressed() -> void:
	await _open()
	_window.close()

	_stage.tap(_behind)

	assert_int(_behind_presses.size()).is_equal(1)
	assert_bool(_window.visible).is_false()


func test_one_that_is_not_modal_leaves_the_presses_beside_it() -> void:
	_window.is_modal = false
	await _open()

	_stage.tap(_behind)

	assert_int(_behind_presses.size()).is_equal(1)
	assert_bool(_window.is_open()).is_true()


func test_with_time_it_fades_in() -> void:
	var stage := UiStage.new(self, true)
	var window: UiWindow = WINDOW.instantiate()
	stage.add(window)

	window.open()
	await get_tree().process_frame
	await get_tree().process_frame

	assert_bool(window.visible).is_true()
	assert_float((window.get_node("%Card") as UiPanel).opacity).is_between(0.0, 0.99)


## Returns the list of the keys that get past the window, as they come: true for one
## pressed, false for one let go.
func _keys_heard_behind() -> Array[bool]:
	var heard: Array[bool] = []
	var listener: KeyListener = auto_free(KeyListener.new())
	listener.heard = heard
	add_child(listener)
	# What is earlier in the tree hears a key later.
	move_child(listener, 0)
	return heard


func _push_key(is_pressed: bool) -> void:
	var key := InputEventKey.new()
	key.keycode = KEY_R
	key.pressed = is_pressed
	get_viewport().push_input(key)


func _card() -> UiPanel:
	return _window.get_node("%Card")


func _open() -> void:
	_window.open()
	await get_tree().process_frame
	await get_tree().process_frame
