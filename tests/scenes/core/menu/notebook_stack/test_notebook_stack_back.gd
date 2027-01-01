extends GdUnitTestSuite
## NotebookStack back from a level: from its pause nothing moves until the sheet is gone, and from
## its end the notebook the player already sees rests, rises, and turns a leaf over its page.
## FRONT-05, FLOW-06, FLOW-08.

const PretendDevice := preload("res://tests/scenes/core/data/settings/pretend_device.gd")
const STAGE: PackedScene = preload("res://lib/paper/paper_stage.tscn")
const STACK: PackedScene = preload("res://scenes/core/menu/notebook_stack/notebook_stack.tscn")
const IN_ORDER: Array[StringName] = [
	NotebookStack.JOURNEY, NotebookStack.SINGLE_HOLE, NotebookStack.SETTINGS
]
const FRAME: float = 1.0 / 60.0
## Longer than any change takes.
const SETTLED: float = 6.0

var _device: PretendDevice
var _stack: NotebookStack
var _journey: PaperNotebook


func before_test() -> void:
	_device = PretendDevice.put_in_place(self)
	var stage: PaperStage = auto_free(STAGE.instantiate())
	_stack = STACK.instantiate()
	_stack.picture = auto_free(ColorRect.new())
	add_child(_stack.picture)
	stage.add_child(_stack)
	add_child(stage)
	# The tests move the time themselves.
	_stack.set_process(false)
	_journey = _stack.get_notebook(NotebookStack.JOURNEY)


func test_back_from_a_pause_no_notebook_moves_until_its_sheet_is_gone() -> void:
	_stack.put_on(NotebookStack.AWAY)

	_stack.show_page(NotebookStack.JOURNEY)
	_run(_stack.config.after_pause)
	for id: StringName in IN_ORDER:
		assert_float(_stack.get_notebook(id).height.value).is_equal(_stack.config.off_screen)

	_run(SETTLED)
	assert_float(_journey.height.value).is_equal(_open(NotebookStack.JOURNEY))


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

	_run(0.35)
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
	_device.is_motion_reduced = true
	_stack.put_on(NotebookStack.AWAY)

	_stack.show_page(NotebookStack.JOURNEY, true)

	assert_float(_journey.leaf.value).is_equal(1.0)


func _run(seconds: float) -> void:
	for frame: int in roundi(seconds / FRAME):
		_stack._process(FRAME)


func _open(notebook: StringName) -> float:
	return _stack.config.get_open_height(IN_ORDER.find(notebook))
