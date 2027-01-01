extends GdUnitTestSuite
## MenuLoop: the landing page opens by itself, a tap hurries it, a pull on the level asks to play
## with the drag still under way, a notebook opens and the level outside it or its X leads back,
## and away the menu draws nothing and keeps no pictures of its paper. With reduced motion the
## page is there at once.
## FRONT-01, FRONT-02, FLOW-08, ARC-31.

const PretendDevice := preload("res://tests/scenes/core/data/settings/pretend_device.gd")
const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")
const MENU: PackedScene = preload("res://scenes/core/menu/menu_loop/menu_loop.tscn")
## The screen the places below were measured on. The notebooks keep to the middle and the foot.
const PHONE: Vector2 = Vector2(402.0, 874.0)
const FRAME: float = 1.0 / 60.0
## Longer than the opening and any change take.
const SETTLED: float = 7.0
const ON_THE_LEVEL: Vector2 = Vector2(200.0, 400.0)
const ON_THE_JOURNEY: Vector2 = Vector2(200.0, 690.0)
## Over an open notebook.
const OUTSIDE: Vector2 = Vector2(200.0, 15.0)
const ON_THE_X: Vector2 = Vector2(363.0, 143.0)

var _device: PretendDevice
var _menu: MenuLoop
var _stack: NotebookStack
var _players: Array[AnimationPlayer] = []
var _texts: Control
var _touch: FakeTouchScreen
var _plays: Array[DragInputRouter] = []
var _sunk: Array[float] = []


func before_test() -> void:
	_device = PretendDevice.put_in_place(self)
	_plays = []
	_sunk = []
	_menu = auto_free(MENU.instantiate())
	add_child(_menu)
	_stack = _menu.get_node(^"%NotebookStack")
	_players = [_menu.get_node(^"%Opening"), _menu.get_node(^"%Leaving")]
	for player: AnimationPlayer in _players:
		player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_texts = _menu.get_node(^"%LandingTitle").get_parent()
	_menu.play_requested.connect(func(drag: DragInputRouter) -> void: _plays.append(drag))
	_menu.level_sunk_changed.connect(func(metres: float) -> void: _sunk.append(metres))
	_touch = FakeTouchScreen.new(get_viewport())
	_menu.controller.enabled = true


func test_the_page_opens_with_the_level_in_the_fog_and_ends_with_it_in_its_place() -> void:
	_start()
	assert_float(_sunk[0]).is_greater(0.0)
	assert_float(_top_of(NotebookStack.JOURNEY)).is_greater(_screen_height())

	_run(SETTLED)

	assert_float(_sunk[-1]).is_equal(0.0)
	assert_float(_top_of(NotebookStack.JOURNEY)).is_less(_screen_height())


func test_a_tap_hurries_the_opening() -> void:
	_start()
	_touch.tap(0, _on(ON_THE_LEVEL))

	_run(1.0)

	assert_float(_sunk[-1]).is_equal(0.0)
	assert_array(_plays).is_empty()


func test_a_pull_on_the_level_asks_to_play_once() -> void:
	_open()
	_touch.press(0, _on(ON_THE_LEVEL))
	_touch.drag(0, _on(ON_THE_LEVEL) + Vector2(0.0, 40.0))
	_touch.drag(0, _on(ON_THE_LEVEL) + Vector2(0.0, 80.0))

	assert_int(_plays.size()).is_equal(1)


func test_a_tap_that_trembles_does_not_ask_to_play() -> void:
	_open()
	_touch.press(0, _on(ON_THE_LEVEL))
	_touch.drag(0, _on(ON_THE_LEVEL) + Vector2(5.0, 5.0))
	_touch.release(0)

	assert_array(_plays).is_empty()


func test_a_pull_right_after_a_tap_asks_to_play() -> void:
	_start()
	_touch.tap(0, _on(ON_THE_LEVEL))
	_touch.press(0, _on(ON_THE_LEVEL))
	_touch.drag(0, _on(ON_THE_LEVEL) + Vector2(0.0, 40.0))

	assert_int(_plays.size()).is_equal(1)


func test_a_notebook_opens_and_a_tap_outside_it_leads_back() -> void:
	_open()
	_touch.tap(0, _on(ON_THE_JOURNEY))
	_run(SETTLED)
	assert_str(_stack.page).is_equal(NotebookStack.JOURNEY)

	_touch.tap(0, _on(OUTSIDE))

	assert_str(_stack.page).is_equal(NotebookStack.LANDING)


func test_a_mouse_that_hovers_over_a_notebook_makes_it_lean_and_opens_nothing() -> void:
	_open()
	var motion := InputEventMouseMotion.new()
	motion.position = _on(ON_THE_JOURNEY) + Vector2(120.0, 0.0)
	get_viewport().push_input(motion, true)
	_run(1.0)

	assert_float(_stack.get_notebook(NotebookStack.JOURNEY).rotation.y).is_less(-0.02)
	assert_str(_stack.page).is_equal(NotebookStack.LANDING)


func test_the_x_of_the_journey_leads_back() -> void:
	_open()
	_menu.show_page(NotebookStack.JOURNEY)
	_run(SETTLED)

	_touch.tap(0, _on(ON_THE_X))

	assert_str(_stack.page).is_equal(NotebookStack.LANDING)


func test_a_pull_outside_an_open_notebook_does_not_ask_to_play() -> void:
	_open()
	_menu.show_page(NotebookStack.JOURNEY)
	_run(SETTLED)
	_touch.press(0, _on(OUTSIDE))
	_touch.drag(0, _on(OUTSIDE) + Vector2(80.0, 0.0))

	assert_array(_plays).is_empty()


func test_a_pull_outside_an_open_notebook_leaves_it_open() -> void:
	_open()
	_menu.show_page(NotebookStack.JOURNEY)
	_run(SETTLED)
	_touch.press(0, _on(OUTSIDE))
	_touch.drag(0, _on(OUTSIDE) + Vector2(80.0, 0.0))
	_touch.release(0)

	assert_str(_stack.page).is_equal(NotebookStack.JOURNEY)


func test_left_before_the_notebooks_came_in_none_shows_until_the_menu_is_back() -> void:
	_start()
	_run(3.0)
	_menu.show_page(NotebookStack.AWAY)
	for frame: int in roundi(1.0 / FRAME):
		_run(FRAME)
		assert_float(_top_of(NotebookStack.JOURNEY)).is_greater(_screen_height())

	_menu.show_page(NotebookStack.LANDING)
	_run(SETTLED)

	assert_float(_top_of(NotebookStack.JOURNEY)).is_less(_screen_height())


func test_the_title_and_the_hint_leave_for_a_notebook_and_come_back() -> void:
	_open()
	_menu.show_page(NotebookStack.JOURNEY)
	_run(SETTLED)
	assert_float(_texts.modulate.a).is_equal_approx(0.0, 0.001)

	_menu.show_page(NotebookStack.LANDING)
	_run(SETTLED)

	assert_float(_texts.modulate.a).is_equal_approx(1.0, 0.001)


func test_left_while_it_opens_the_level_glides_to_its_place() -> void:
	_start()
	_run(1.0)
	var before: float = _sunk[-1]

	_menu.show_page(NotebookStack.AWAY)
	_run(FRAME)
	assert_float(_sunk[-1]).is_between(before * 0.8, before)

	_run(1.0)
	assert_float(_sunk[-1]).is_equal(0.0)


func test_left_while_it_opens_the_page_is_whole_when_it_is_back() -> void:
	_start()
	_run(1.0)
	_menu.show_page(NotebookStack.JOURNEY)
	_run(1.0)

	_menu.show_page(NotebookStack.LANDING)
	_run(SETTLED)

	var title: LandingTitle = _menu.get_node(^"%LandingTitle")
	var hint: SwipeHint = _menu.get_node(^"%SwipeHint")
	assert_float(title.modulate.a).is_equal_approx(1.0, 0.001)
	assert_float(hint.opening).is_equal_approx(1.0, 0.001)


func test_left_while_it_comes_back_the_title_never_shows_more() -> void:
	_open()
	for wait: float in [0.6, 1.5, 1.8]:
		_menu.show_page(NotebookStack.JOURNEY)
		_run(SETTLED)
		_menu.show_page(NotebookStack.LANDING)
		_run(wait)
		_menu.show_page(NotebookStack.AWAY)

		var last: float = _texts.modulate.a
		for frame: int in roundi(1.0 / FRAME):
			_run(FRAME)
			assert_float(_texts.modulate.a).is_less_equal(last + 0.001)
			last = _texts.modulate.a
		assert_float(last).is_equal_approx(0.0, 0.001)
		_menu.show_page(NotebookStack.LANDING)
		_run(SETTLED)


func test_the_title_waits_for_the_notebook_to_close() -> void:
	_open()
	_menu.show_page(NotebookStack.JOURNEY)
	_run(SETTLED)

	_menu.show_page(NotebookStack.LANDING)
	_run(1.2)

	assert_float(_texts.modulate.a).is_equal_approx(0.0, 0.001)


func test_back_right_after_it_left_the_title_turns_from_where_it_is() -> void:
	_open()
	_menu.show_page(NotebookStack.JOURNEY)
	_run(0.15)
	var last: float = _texts.modulate.a

	_menu.show_page(NotebookStack.LANDING)
	for frame: int in roundi(1.0 / FRAME):
		_run(FRAME)
		assert_float(_texts.modulate.a).is_greater_equal(last - 0.001)
		last = _texts.modulate.a

	assert_float(last).is_equal_approx(1.0, 0.001)


func test_away_the_menu_draws_nothing_until_it_is_shown_again() -> void:
	var stage: PaperStage = _menu.get_node(^"%PaperStage")
	_open()
	_menu.show_page(NotebookStack.AWAY)
	assert_bool(_is_drawn()).is_true()
	assert_bool(stage.is_away).is_false()

	_run(SETTLED)
	assert_bool(_is_drawn()).is_false()
	assert_bool(stage.is_away).is_true()
	assert_bool(_menu.is_processing()).is_false()

	_menu.show_page(NotebookStack.LANDING)
	assert_bool(_is_drawn()).is_true()
	assert_bool(stage.is_away).is_false()


func test_with_reduced_motion_the_page_is_there_at_once() -> void:
	_device.is_motion_reduced = true
	_start()

	assert_float(_sunk[-1]).is_equal(0.0)
	assert_float(_top_of(NotebookStack.JOURNEY)).is_less(_screen_height())
	assert_float(_texts.modulate.a).is_equal_approx(1.0, 0.001)


## Starts the menu, with the time in the hands of the test.
func _start() -> void:
	_menu.start()
	_stack.set_process(false)
	_menu.set_process(false)


func _open() -> void:
	_start()
	_run(SETTLED)


func _run(seconds: float) -> void:
	for frame: int in roundi(seconds / FRAME):
		for player: AnimationPlayer in _players:
			player.advance(FRAME)
		_stack._process(FRAME)
		_menu._process(FRAME)


## Returns how far down the screen the top of a notebook lies.
func _top_of(id: StringName) -> float:
	var notebook: PaperNotebook = _stack.get_notebook(id)
	return notebook.height.value + notebook.drop.value


## Returns where a place of the phone is on the screen of the test.
func _on(phone: Vector2) -> Vector2:
	var screen: Vector2 = get_viewport().get_visible_rect().size
	return Vector2(phone.x + (screen.x - PHONE.x) / 2.0, phone.y + screen.y - PHONE.y)


func _screen_height() -> float:
	return get_viewport().get_visible_rect().size.y


func _is_drawn() -> bool:
	var layer: CanvasLayer = _menu.get_node(^"%PaperLayer")
	return layer.visible
