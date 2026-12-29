extends GdUnitTestSuite
## PaperSticker in a PaperStage, pressed with a simulated finger: it sinks while it is held,
## acts when the finger lifts on it, and does nothing when the finger lifts elsewhere, when it
## is off or hidden. Its peeled corner goes down a little under a mouse, and all the way when it
## is pressed. FRONT-06, ARC-11.

const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")
const STAGE: PackedScene = preload("res://lib/paper/paper_stage.tscn")
const STICKER: PackedScene = preload("res://lib/paper/paper_sticker.tscn")
const FRAME: float = 1.0 / 60.0
## Longer than its corner takes.
const SETTLED: float = 2.0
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


func test_a_short_tap_sticks_it_down_and_it_peels_only_once_it_is_flat() -> void:
	var told: Array[String] = _listen()
	_screen.tap(0, _on_it)
	var at_once: Array[String] = told.duplicate()
	for frame: int in roundi(SETTLED / FRAME):
		_sticker._process(FRAME)

	assert_array(at_once).is_equal(["stuck_down"])
	assert_array(told).is_equal(["stuck_down", "peeled"])


func test_slid_off_and_back_on_it_peels_and_sticks_again() -> void:
	var told: Array[String] = _listen()
	_screen.press(0, _on_it)
	_screen.drag(0, _on_it + Vector2(0.0, 150.0))
	_screen.drag(0, _on_it)

	assert_array(told).is_equal(["stuck_down", "peeled", "stuck_down"])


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


func test_at_rest_its_corner_peels() -> void:
	assert_float(_sticker.get_peel()).is_equal(1.0)


func test_under_a_mouse_its_corner_goes_down_but_not_all_the_way() -> void:
	_sticker.hover(_on_it)
	_run(SETTLED)

	assert_float(_sticker.get_peel()).is_between(0.2, 0.8)


func test_its_corner_peels_again_once_the_mouse_has_left() -> void:
	_sticker.hover(_on_it)
	_run(SETTLED)
	_sticker.hover(Vector2.INF)
	_run(SETTLED)

	assert_float(_sticker.get_peel()).is_equal_approx(1.0, 0.001)


func test_held_it_sticks_down_flat() -> void:
	_screen.press(0, _on_it)
	_run(SETTLED)

	assert_float(_sticker.get_peel()).is_equal_approx(0.0, 0.001)


func test_let_go_its_corner_peels_again() -> void:
	_screen.press(0, _on_it)
	_run(SETTLED)
	_screen.release(0)
	_run(SETTLED)

	assert_float(_sticker.get_peel()).is_equal_approx(1.0, 0.001)


func test_a_tap_too_short_to_see_still_sticks_it_down() -> void:
	_screen.tap(0, _on_it)
	var least: float = 1.0
	for frame: int in 60:
		_sticker._process(FRAME)
		least = minf(least, _sticker.get_peel())

	assert_float(least).is_less(0.06)


func test_off_it_does_not_answer_a_mouse() -> void:
	_sticker.is_enabled = false
	_sticker.hover(_on_it)
	_run(SETTLED)

	assert_float(_sticker.get_peel()).is_equal(1.0)


func test_turned_off_under_a_mouse_its_corner_peels_again() -> void:
	_sticker.hover(_on_it)
	_run(SETTLED)
	_sticker.is_enabled = false
	_run(SETTLED)

	assert_float(_sticker.get_peel()).is_equal_approx(1.0, 0.001)


func _run(seconds: float) -> void:
	for frame: int in roundi(seconds / FRAME):
		_sticker._process(FRAME)


## Returns what it says about its corner, as it says it.
func _listen() -> Array[String]:
	var told: Array[String] = []
	_sticker.stuck_down.connect(func() -> void: told.append("stuck_down"))
	_sticker.peeled.connect(func() -> void: told.append("peeled"))
	return told
