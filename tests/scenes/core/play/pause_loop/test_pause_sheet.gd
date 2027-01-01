extends GdUnitTestSuite
## PauseSheet on its PaperStage: the note stands behind it only when there are scores, higher with
## each; the papers lean to a finger on them, each less than the one over it, and settle as they
## lay; with reduced motion nothing leans. FLOW-09, FRONT-06.

const PretendDevice := preload("res://tests/scenes/core/data/settings/pretend_device.gd")
const STAGE: PackedScene = preload("res://lib/paper/paper_stage.tscn")
const PAUSE_SHEET: PackedScene = preload("res://scenes/core/play/pause_loop/pause_sheet.tscn")
const FRAME: float = 1.0 / 60.0
const FRAMES_TO_SETTLE: int = 300
const TOLERANCE: float = 0.01
const OFF_THE_PAPER: Vector2 = Vector2(200.0, 100.0)

var _device: PretendDevice
var _sheet: PauseSheet
var _page: Node3D
var _next_page: Node3D
var _note: Node3D
## The right of the paper, on the screen.
var _on_the_right: Vector2


func before_test() -> void:
	_device = PretendDevice.put_in_place(self)
	var stage: PaperStage = auto_free(STAGE.instantiate())
	_sheet = PAUSE_SHEET.instantiate()
	stage.add_child(_sheet)
	add_child(stage)
	_sheet.rise(1.0)
	_page = _sheet.get_node(^"%Page")
	_next_page = _sheet.get_node(^"%NextPage")
	_note = _sheet.get_node(^"%Note")
	var screen: Vector2 = get_viewport().get_visible_rect().size
	_on_the_right = Vector2(screen.x / 2.0 + 140.0, screen.y - 60.0)


func test_the_note_shows_only_with_scores_and_stands_higher_with_each() -> void:
	_sheet.show_level("Tower Stair", _results(0))
	assert_bool(_note.visible).is_false()

	_sheet.show_level("Tower Stair", _results(1))
	var with_one: float = _note.position.y
	assert_bool(_note.visible).is_true()

	_sheet.show_level("Tower Stair", _results(3))
	assert_float(_note.position.y).is_greater(with_one)


func test_the_papers_lean_to_a_finger_each_less_and_settle_as_they_lay() -> void:
	var page_before: Vector3 = _page.rotation_degrees
	var next_before: Vector3 = _next_page.rotation_degrees
	_sheet.lean_towards(_on_the_right)
	_sheet._process(FRAME)
	var after_a_frame: float = _page.rotation_degrees.y
	_settle()
	var leant: float = _page.rotation_degrees.y

	assert_float(leant).is_greater(1.0)
	assert_float(after_a_frame).is_between(0.0, leant / 2.0)
	assert_float(_next_page.rotation_degrees.y).is_between(TOLERANCE, leant - TOLERANCE)

	_sheet.hover(Vector2.INF)
	_settle()

	assert_vector(_page.rotation_degrees).is_equal_approx(page_before, Vector3.ONE * TOLERANCE)
	assert_vector(_next_page.rotation_degrees).is_equal_approx(next_before, Vector3.ONE * TOLERANCE)


func test_a_finger_off_the_paper_leans_nothing() -> void:
	_sheet.lean_towards(OFF_THE_PAPER)
	_settle()

	assert_float(_page.rotation_degrees.y).is_equal_approx(0.0, TOLERANCE)


func test_with_reduced_motion_nothing_leans() -> void:
	_device.is_motion_reduced = true
	_sheet.lean_towards(_on_the_right)
	_settle()

	assert_float(_page.rotation_degrees.y).is_equal_approx(0.0, TOLERANCE)


func test_out_of_sight_it_is_under_the_screen_with_its_note() -> void:
	_sheet.show_level("Tower Stair", _results(3))
	_sheet.rise(0.0)

	var foot: float = -get_viewport().get_visible_rect().size.y / 2.0
	var paper: PaperSheet = _sheet.get_node(^"%NotePaper")
	assert_float(paper.global_position.y + paper.size.y / 2.0).is_less(foot)


func _settle() -> void:
	for i: int in FRAMES_TO_SETTLE:
		_sheet._process(FRAME)


func _results(count: int) -> Array[LevelResult]:
	var results: Array[LevelResult] = []
	for i: int in count:
		results.append(LevelResult.new(i + 2, 10.0, true))
	return results
