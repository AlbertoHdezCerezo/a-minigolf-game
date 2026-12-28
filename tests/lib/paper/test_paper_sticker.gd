extends GdUnitTestSuite
## PaperSticker in a PaperStage, pressed with a simulated finger: it sinks while it is held,
## acts when the finger lifts on it, and does nothing when the finger lifts elsewhere, when it
## is off or hidden. FRONT-06, ARC-11.

const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")
const STAGE: PackedScene = preload("res://lib/paper/paper_stage.tscn")
const STICKER: PackedScene = preload("res://lib/paper/paper_sticker.tscn")
const PLACE := Vector3(60.0, 100.0, 0.0)

var _sticker: PaperSticker
var _screen: FakeTouchScreen
var _presses: Array[bool] = []
## Where the sticker shows on the screen.
var _on_it: Vector2


func before_test() -> void:
	var router: DragInputRouter = auto_free(DragInputRouter.new())
	router.config = InputConfig.new()
	add_child(router)
	var stage: PaperStage = auto_free(STAGE.instantiate())
	_sticker = STICKER.instantiate()
	_sticker.position = PLACE
	_sticker.rotation_degrees.z = 20.0
	stage.add_child(_sticker)
	add_child(stage)
	Draggable.connect_all_in(stage, router)
	_presses = []
	_sticker.pressed.connect(func() -> void: _presses.append(true))
	_screen = FakeTouchScreen.new(get_viewport())
	_on_it = get_viewport().get_visible_rect().size / 2.0 + Vector2(PLACE.x, -PLACE.y)


func test_it_sinks_while_it_is_held_and_acts_when_the_finger_lifts() -> void:
	_screen.press(0, _on_it)
	var was_held: bool = _sticker.is_held()
	var presses_before: int = _presses.size()
	_screen.release(0)

	assert_bool(was_held).is_true()
	assert_int(presses_before).is_equal(0)
	assert_bool(_sticker.is_held()).is_false()
	assert_int(_presses.size()).is_equal(1)


func test_released_outside_it_does_not_act() -> void:
	_screen.press(0, _on_it)
	_screen.drag(0, _on_it + Vector2(0.0, 150.0))
	var was_held: bool = _sticker.is_held()
	_screen.release(0)

	assert_bool(was_held).is_false()
	assert_array(_presses).is_empty()


func test_two_quick_taps_are_two_presses() -> void:
	_screen.tap(0, _on_it)
	_screen.tap(0, _on_it)

	assert_int(_presses.size()).is_equal(2)


func test_held_at_its_very_edge_until_it_has_sunk_it_still_acts() -> void:
	# Half as wide as it is, less a pixel, along its own turned side.
	var to_edge: Vector2 = Vector2(83.0, 0.0).rotated(deg_to_rad(-20.0))
	_screen.press(0, _on_it + to_edge)
	for frame: int in 60:
		_sticker._process(1.0 / 60.0)
	_screen.release(0)

	assert_int(_presses.size()).is_equal(1)


func test_hidden_while_it_is_held_it_does_not_act() -> void:
	_screen.press(0, _on_it)
	_sticker.hide()
	_screen.release(0)

	assert_array(_presses).is_empty()


func test_a_press_beside_it_is_not_its_own() -> void:
	_screen.press(0, _on_it + Vector2(0.0, 80.0))
	_screen.release(0)

	assert_array(_presses).is_empty()


func test_off_it_neither_sinks_nor_acts() -> void:
	_sticker.is_enabled = false

	_screen.press(0, _on_it)
	var was_held: bool = _sticker.is_held()
	_screen.release(0)

	assert_bool(was_held).is_false()
	assert_array(_presses).is_empty()


func test_hidden_it_does_not_act() -> void:
	_sticker.hide()

	_screen.press(0, _on_it)
	_screen.release(0)

	assert_array(_presses).is_empty()
