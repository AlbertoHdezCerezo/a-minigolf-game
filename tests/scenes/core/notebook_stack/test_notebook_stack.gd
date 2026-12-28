extends GdUnitTestSuite
## NotebookStack: which notebook is open on each page, that a cover turns only when the other
## notebook is out of its way, that a change asked for halfway makes nothing jump and leaves
## nothing open, and that with reduced motion a page fades into the next. FRONT-01, FRONT-02.

const STAGE: PackedScene = preload("res://lib/paper/paper_stage.tscn")
const STACK: PackedScene = preload("res://scenes/core/notebook_stack/notebook_stack.tscn")
const PAGES: Array[StringName] = [
	NotebookStack.LANDING, NotebookStack.JOURNEY, NotebookStack.SINGLE_HOLE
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


func test_it_starts_with_both_notebooks_closed_at_the_foot() -> void:
	assert_str(_stack.page).is_equal(NotebookStack.LANDING)
	for notebook: PaperNotebook in [_journey, _single_hole]:
		assert_float(notebook.cover.value).is_equal(0.0)
	assert_float(_journey.height.value).is_equal(_places(NotebookStack.JOURNEY).stacked)
	assert_float(_single_hole.height.value).is_equal(_places(NotebookStack.SINGLE_HOLE).stacked)


func test_a_page_opens_its_notebook_and_the_other_peeps_out() -> void:
	_stack.show_page(NotebookStack.JOURNEY)
	_run(SETTLED)

	assert_float(_journey.cover.value).is_equal(1.0)
	assert_float(_journey.height.value).is_equal(_places(NotebookStack.JOURNEY).open)
	assert_float(_single_hole.cover.value).is_equal(0.0)
	assert_float(_single_hole.height.value).is_equal(_places(NotebookStack.SINGLE_HOLE).below)


func test_back_on_the_landing_page_both_are_closed() -> void:
	_stack.show_page(NotebookStack.SINGLE_HOLE)
	_run(SETTLED)

	_stack.show_page(NotebookStack.LANDING)
	_run(SETTLED)

	assert_float(_single_hole.cover.value).is_equal(0.0)
	assert_float(_single_hole.height.value).is_equal(_places(NotebookStack.SINGLE_HOLE).stacked)


func test_a_cover_turns_only_while_the_other_notebook_is_out_of_its_way() -> void:
	var screen_height: float = _stack.config.designed_height
	for from: StringName in PAGES:
		for to: StringName in PAGES:
			if from == to:
				continue
			_stack.put_on(NotebookStack.LANDING)
			if from != NotebookStack.LANDING:
				_stack.show_page(from)
				_run(SETTLED)
			_stack.show_page(to)
			for frame: int in roundi(SETTLED / FRAME):
				_stack._process(FRAME)
				if _is_turning(_journey):
					assert_float(_single_hole.height.value).is_greater(screen_height - 60.0)
				if _is_turning(_single_hole):
					assert_float(_journey.height.value).is_greater(screen_height - 60.0)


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

	assert_float(height_at_first).is_equal(_places(NotebookStack.JOURNEY).stacked)
	assert_float(_journey.height.value).is_equal(_places(NotebookStack.JOURNEY).open)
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
	assert_float(_journey.height.value).is_equal(_places(NotebookStack.JOURNEY).stacked)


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


func _run(seconds: float) -> void:
	for frame: int in roundi(seconds / FRAME):
		_stack._process(FRAME)


## The middle of the screen, [param down] design pixels from its top as it was designed.
func _on(down: float) -> Vector2:
	var screen: Vector2 = get_viewport().get_visible_rect().size
	return Vector2(screen.x / 2.0, screen.y - _stack.config.designed_height + down)


func _is_turning(notebook: PaperNotebook) -> bool:
	return notebook.cover.value > 0.02 and notebook.cover.value < 0.98


func _places(notebook: StringName) -> NotebookPlaces:
	return _stack.config.get_places(notebook)
