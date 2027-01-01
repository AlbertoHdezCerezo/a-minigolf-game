extends GdUnitTestSuite
## NotebookStack: which notebook is open on each page and where the others peep out, that a cover
## turns only when the others are out of its way, that a change asked for halfway makes nothing jump
## and leaves nothing open, that with reduced motion a page fades into the next, and that from the
## end of a level a leaf turns over the page. FRONT-01, FRONT-02, FRONT-05.

const STAGE: PackedScene = preload("res://lib/paper/paper_stage.tscn")
const STACK: PackedScene = preload("res://scenes/core/menu/notebook_stack/notebook_stack.tscn")
const IN_ORDER: Array[StringName] = [
	NotebookStack.JOURNEY, NotebookStack.SINGLE_HOLE, NotebookStack.SETTINGS
]
const FRAME: float = 1.0 / 60.0
## Longer than any change takes.
const SETTLED: float = 6.0
const TOLERANCE: float = 0.01
## More frames than a fade ever takes.
const FRAMES_TO_FADE: int = 2000

var _stack: NotebookStack
var _journey: PaperNotebook
var _single_hole: PaperNotebook


func before_test() -> void:
	var stage: PaperStage = auto_free(STAGE.instantiate())
	_stack = STACK.instantiate()
	_stack.is_motion_reduced = false
	_stack.picture = auto_free(ColorRect.new())
	add_child(_stack.picture)
	stage.add_child(_stack)
	add_child(stage)
	# The tests move the time themselves.
	_stack.set_process(false)
	_journey = _stack.get_notebook(NotebookStack.JOURNEY)
	_single_hole = _stack.get_notebook(NotebookStack.SINGLE_HOLE)


func test_it_starts_with_every_notebook_closed_at_the_foot() -> void:
	assert_str(_stack.page).is_equal(NotebookStack.LANDING)
	for id: StringName in IN_ORDER:
		assert_float(_stack.get_notebook(id).cover.value).is_equal(0.0)
		assert_float(_stack.get_notebook(id).height.value).is_equal(_closed(id))


func test_a_page_opens_its_notebook_and_the_other_peeps_out() -> void:
	_stack.show_page(NotebookStack.JOURNEY)
	_run(SETTLED)

	assert_float(_journey.cover.value).is_equal(1.0)
	assert_float(_journey.height.value).is_equal(_open(NotebookStack.JOURNEY))
	assert_float(_single_hole.cover.value).is_equal(0.0)
	assert_float(_single_hole.height.value).is_equal(_closed(NotebookStack.SINGLE_HOLE))


func test_the_ones_before_an_open_notebook_peep_out_over_it_and_the_ones_after_under_it() -> void:
	_stack.show_page(NotebookStack.SINGLE_HOLE)
	_run(SETTLED)

	var open: float = _single_hole.height.value
	var settings: PaperNotebook = _stack.get_notebook(NotebookStack.SETTINGS)
	assert_float(_journey.height.value).is_less(open - 50.0)
	assert_float(settings.height.value).is_equal(_closed(NotebookStack.SETTINGS))


func test_let_in_the_notebooks_come_up_one_after_another() -> void:
	_stack.wait_below()
	_stack.let_in()
	_run(_stack.config.come_in_step / 2.0)

	assert_float(_journey.drop.value).is_less(_wait_below())
	assert_float(_single_hole.drop.value).is_equal(_wait_below())

	_run(SETTLED)
	for id: StringName in IN_ORDER:
		assert_float(_stack.get_notebook(id).drop.value).is_equal_approx(0.0, 0.1)


func test_back_on_the_landing_page_both_are_closed() -> void:
	_stack.show_page(NotebookStack.SINGLE_HOLE)
	_run(SETTLED)

	_stack.show_page(NotebookStack.LANDING)
	_run(SETTLED)

	assert_float(_single_hole.cover.value).is_equal(0.0)
	assert_float(_single_hole.height.value).is_equal(_closed(NotebookStack.SINGLE_HOLE))


func test_a_cover_turns_only_while_the_others_are_out_of_its_way() -> void:
	var pages: Array[StringName] = [NotebookStack.LANDING]
	pages.append_array(IN_ORDER)
	for from: StringName in pages:
		for to: StringName in pages:
			if from == to:
				continue
			_stack.put_on(from)
			_stack.show_page(to)
			for frame: int in roundi(SETTLED / FRAME):
				_stack._process(FRAME)
				_assert_nothing_is_in_the_way(from, to)


func test_asked_for_another_page_early_a_cover_still_turns_out_of_the_way_of_the_others() -> void:
	for first: StringName in [NotebookStack.JOURNEY, NotebookStack.LANDING, NotebookStack.AWAY]:
		for wait: float in [0.05, 0.3]:
			_stack.put_on(NotebookStack.SETTINGS)
			_stack.show_page(first)
			_run(wait)
			_stack.show_page(NotebookStack.SINGLE_HOLE)
			for frame: int in roundi(SETTLED / FRAME):
				_stack._process(FRAME)
				_assert_nothing_is_in_the_way(first, NotebookStack.SINGLE_HOLE)


func test_going_away_the_ones_still_to_come_in_stay_out_of_sight() -> void:
	_stack.wait_below()
	_stack.let_in()
	_run(_stack.config.come_in_step / 2.0)

	_stack.show_page(NotebookStack.AWAY)
	_run(SETTLED)

	assert_float(_single_hole.drop.value).is_equal(_wait_below())


func test_turned_back_halfway_nothing_jumps() -> void:
	_stack.show_page(NotebookStack.JOURNEY)
	_run(1.6)
	var cover: float = _journey.cover.value
	var height: float = _journey.height.value

	_stack.show_page(NotebookStack.LANDING)
	_stack._process(0.001)

	assert_float(cover).is_between(0.1, 0.9)
	assert_float(_journey.cover.value).is_equal_approx(cover, TOLERANCE)
	assert_float(_journey.height.value).is_equal_approx(height, 1.0)
	_run(SETTLED)
	assert_float(_journey.cover.value).is_equal(0.0)


func test_with_reduced_motion_the_page_fades_and_nothing_travels() -> void:
	_stack.is_motion_reduced = true
	var faintest: float = 1.0

	_stack.show_page(NotebookStack.JOURNEY)
	var height_at_first: float = _journey.height.value
	for frame: int in FRAMES_TO_FADE:
		await get_tree().process_frame
		faintest = minf(faintest, _stack.picture.modulate.r)
		if faintest < 0.5 and _stack.picture.modulate == Color.WHITE:
			break

	assert_float(height_at_first).is_equal(_closed(NotebookStack.JOURNEY))
	assert_float(_journey.height.value).is_equal(_open(NotebookStack.JOURNEY))
	assert_float(_journey.cover.value).is_equal(1.0)
	assert_float(faintest).is_less(0.5)
	assert_object(_stack.picture.modulate).is_equal(Color.WHITE)


func test_asked_for_the_other_page_early_the_first_still_closes() -> void:
	for wait: float in [0.0, 0.2, 0.4, 0.8]:
		_stack.put_on(NotebookStack.LANDING)
		_stack.show_page(NotebookStack.SINGLE_HOLE)
		_run(SETTLED)

		_stack.show_page(NotebookStack.LANDING)
		_run(wait)
		_stack.show_page(NotebookStack.JOURNEY)
		_run(SETTLED)

		assert_float(_single_hole.cover.value).is_equal(0.0)
		assert_float(_journey.cover.value).is_equal(1.0)


func test_back_before_it_is_out_of_sight_an_open_notebook_closes() -> void:
	_stack.show_page(NotebookStack.JOURNEY)
	_run(SETTLED)

	_stack.show_page(NotebookStack.AWAY)
	_run(0.3)
	_stack.show_page(NotebookStack.LANDING)
	_run(SETTLED)

	assert_float(_journey.cover.value).is_equal(0.0)
	assert_float(_journey.height.value).is_equal(_closed(NotebookStack.JOURNEY))


func test_a_page_nobody_knows_is_refused() -> void:
	await (
		assert_error(func() -> void: _stack.show_page(&"nowhere"))
		. is_push_error("NotebookStack: no way to the page nowhere.")
	)

	assert_str(_stack.page).is_equal(NotebookStack.LANDING)


func test_out_of_sight_an_open_notebook_is_closed() -> void:
	_stack.show_page(NotebookStack.JOURNEY)
	_run(SETTLED)

	_stack.show_page(NotebookStack.AWAY)
	_run(SETTLED)

	assert_float(_journey.cover.value).is_equal(0.0)


func test_from_a_result_a_blank_leaf_turns_over_the_page_as_its_notebook_rises() -> void:
	_stack.put_on(NotebookStack.AWAY)

	_stack.show_page(NotebookStack.JOURNEY, true)
	assert_float(_journey.height.value).is_equal(_stack.result.top)
	assert_float(_journey.cover.value).is_equal(1.0)
	assert_float(_journey.leaf.value).is_zero()
	assert_bool(_journey.content.visible).is_false()

	_run(SETTLED)
	assert_float(_journey.height.value).is_equal(_open(NotebookStack.JOURNEY))
	assert_float(_journey.leaf.value).is_equal(1.0)
	assert_bool(_journey.content.visible).is_true()


func test_from_a_result_the_notebook_rests_then_rises_then_its_leaf_turns() -> void:
	_stack.put_on(NotebookStack.AWAY)
	_stack.show_page(NotebookStack.JOURNEY, true)

	_run(0.2)
	assert_float(_journey.height.value).is_equal(_stack.result.top)

	_run(0.4)
	assert_float(_journey.height.value).is_less(_stack.result.top)
	assert_float(_journey.leaf.value).is_zero()

	_run(1.5)
	assert_float(_journey.leaf.value).is_equal(1.0)
	assert_bool(_stack.is_moving()).is_true()


func test_from_a_result_a_notebook_never_let_in_is_in_its_place_too() -> void:
	_stack.wait_below()
	_stack.show_page(NotebookStack.AWAY)
	_run(SETTLED)

	_stack.show_page(NotebookStack.JOURNEY, true)

	assert_float(_journey.drop.value).is_zero()


func test_closed_while_its_leaf_turns_a_notebook_opens_at_its_page_again() -> void:
	_stack.put_on(NotebookStack.AWAY)
	_stack.show_page(NotebookStack.JOURNEY, true)
	_run(0.5)

	_stack.show_page(NotebookStack.LANDING)
	_run(SETTLED)
	assert_float(_journey.cover.value).is_zero()

	_stack.show_page(NotebookStack.JOURNEY)
	_run(SETTLED)
	assert_float(_journey.leaf.value).is_equal(1.0)
	assert_bool(_journey.content.visible).is_true()


func test_from_a_result_with_reduced_motion_no_leaf_turns() -> void:
	_stack.is_motion_reduced = true
	_stack.put_on(NotebookStack.AWAY)

	_stack.show_page(NotebookStack.JOURNEY, true)

	assert_float(_journey.leaf.value).is_equal(1.0)


func _wait_below() -> float:
	return _stack.config.get_wait_below(IN_ORDER.size())


func _run(seconds: float) -> void:
	for frame: int in roundi(seconds / FRAME):
		_stack._process(FRAME)


## The middle of the screen, [param down] design pixels from its top as it was designed.
func _on(down: float) -> Vector2:
	var screen: Vector2 = get_viewport().get_visible_rect().size
	return Vector2(screen.x / 2.0, screen.y - _stack.config.designed_height + down)


## While a cover turns, every notebook it could hit is down at the foot of the screen.
func _assert_nothing_is_in_the_way(from: StringName, to: StringName) -> void:
	for turning: StringName in IN_ORDER:
		if not _is_turning(_stack.get_notebook(turning)):
			continue
		for other: StringName in IN_ORDER:
			if other != turning:
				(
					assert_float(_stack.get_notebook(other).height.value)
					. override_failure_message("%s in the way: %s to %s" % [other, from, to])
					. is_greater(_stack.config.designed_height - 60.0)
				)


func _is_turning(notebook: PaperNotebook) -> bool:
	return notebook.cover.value > 0.02 and notebook.cover.value < 0.98


func _closed(notebook: StringName) -> float:
	return _stack.config.get_closed_height(IN_ORDER.find(notebook), IN_ORDER.size())


func _open(notebook: StringName) -> float:
	return _stack.config.get_open_height(IN_ORDER.find(notebook))
