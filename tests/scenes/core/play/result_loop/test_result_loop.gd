extends GdUnitTestSuite
## ResultLoop, answered with a simulated finger: its stickers lead on, back to the tee and away, and
## work before the shot has been shown; without a next level there is no way on; nothing goes on by
## itself; a tap elsewhere shows how it ends; the hole makes room and comes back; out of sight it
## draws nothing; with reduced motion all is there at once. FRONT-05, ARC-40.

const PretendDevice := preload("res://tests/scenes/core/data/settings/pretend_device.gd")
const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")
const RESULT_LOOP: PackedScene = preload("res://scenes/core/play/result_loop/result_loop.tscn")
const SINGLE_HOLE: NotebookData = preload("res://resources/core/notebooks/single_hole.tres")
const TIME_SCALE: float = 5.0
const ON_THE_LEVEL := Vector2(200.0, 200.0)
const TOTAL: int = 1170
const MAX_FRAMES: int = 600

var _device: PretendDevice
var _loop: ResultLoop
var _touch: FakeTouchScreen
var _outcomes: Array[StringName] = []
var _presence: float = 0.0


func before_test() -> void:
	_device = PretendDevice.put_in_place(self)
	Engine.time_scale = TIME_SCALE
	_outcomes = []
	_loop = auto_free(RESULT_LOOP.instantiate())
	add_child(_loop)
	_loop.has_focus = true
	_loop.controller.enabled = true
	_loop.ended.connect(
		func(outcome: StringName, _data: Dictionary) -> void: _outcomes.append(outcome)
	)
	_loop.presence_changed.connect(func(presence: float) -> void: _presence = presence)
	_touch = FakeTouchScreen.new(get_viewport())


func after_test() -> void:
	Engine.time_scale = 1.0


func test_the_stickers_lead_on_back_to_the_tee_and_away() -> void:
	for sticker: NodePath in [^"%Next", ^"%Retry", ^"%Leave"]:
		_open(true)
		await _until(_is_up)
		_touch.tap(0, _on(sticker))
		await _until(func() -> bool: return not _loop.is_running)

	assert_array(_outcomes).is_equal([ResultLoop.NEXT, ResultLoop.RETRY, ResultLoop.LEFT])


func test_without_a_next_level_there_is_no_way_on() -> void:
	_open(false)
	await _until(_is_up)

	assert_bool(_sticker(^"%Next").visible).is_false()
	assert_bool(_sticker(^"%Next").is_enabled).is_false()
	assert_bool(_sticker(^"%Retry").is_enabled).is_true()


func test_it_waits_for_the_player_once_all_is_shown() -> void:
	_open(true)
	await _until(func() -> bool: return _score() == NumberText.of(TOTAL))
	await get_tree().create_timer(3.0).timeout

	assert_bool(_loop.is_running).is_true()
	assert_float(_presence).is_equal(1.0)


func test_a_tap_elsewhere_shows_how_it_ends(
	on_the_page: bool, _test_parameters := [[false], [true]]
) -> void:
	_open(true)
	await _until(_is_up)
	assert_str(_score()).is_not_equal(NumberText.of(TOTAL))

	var line: Vector2 = (_loop.get_node(^"%ResultNotebook") as ResultNotebook).line_at(0.5)
	_touch.tap(0, line if on_the_page else ON_THE_LEVEL)
	await get_tree().process_frame
	await get_tree().process_frame

	assert_str(_score()).is_equal(NumberText.of(TOTAL))
	assert_bool(_loop.is_running).is_true()


func test_a_failed_level_says_what_ran_out_and_no_score() -> void:
	_loop.start({ResultLoop.SHOT: _shot(), ResultLoop.FAILED_WORDS: "result.out_of_shots"})
	_touch.tap(0, ON_THE_LEVEL)
	await get_tree().process_frame
	await get_tree().process_frame

	var page: ResultPagePrint = _page()
	assert_float((page.get_node(^"%Score") as Label).modulate.a).is_zero()
	assert_float((page.get_node(^"%Failed") as Label).modulate.a).is_equal(1.0)
	assert_str((page.get_node(^"%Failed") as Label).text).is_equal("result.out_of_shots")


func test_left_while_it_comes_up_the_notebook_is_in_its_place_first() -> void:
	_open(true)
	await _until(func() -> bool: return _sticker(^"%Leave").is_enabled)
	var paper: PaperNotebook = _notebook().get_node(^"%Notebook")
	var last_seen: Array[float] = [paper.height.value]
	assert_float(last_seen[0]).is_greater(_loop.config.top)
	_sticker(^"%Leave").pressed.emit()

	await _until(
		func() -> bool:
			if _loop.is_running:
				last_seen[0] = paper.height.value
			return not _loop.is_running
	)

	assert_float(last_seen[0]).is_equal_approx(_loop.config.top, 1.0)


func test_the_hole_comes_back_and_nothing_is_drawn_once_it_is_over() -> void:
	var stage: PaperStage = _loop.get_node(^"%PaperStage")
	var layer: CanvasLayer = _loop.get_node(^"%PaperLayer")
	assert_bool(stage.is_away).is_true()
	_open(true)
	assert_bool(layer.visible).is_true()
	await _until(_is_up)

	_loop.end(ResultLoop.NEXT)
	await _until(func() -> bool: return not layer.visible)

	assert_float(_presence).is_zero()
	assert_bool(stage.is_away).is_true()


func test_with_reduced_motion_all_is_there_at_once() -> void:
	_device.is_motion_reduced = true
	_open(true)
	await get_tree().process_frame

	assert_str(_score()).is_equal(NumberText.of(TOTAL))


func test_gone_on_from_early_the_shot_stops_and_fades() -> void:
	_open(true)
	await _until(_is_up)
	_loop.end(ResultLoop.RETRY)
	var trace: ShotTrace = _loop.get_node(^"%ShotTrace")

	await _until(func() -> bool: return trace.modulate.a == 0.0)

	assert_float(_presence).is_greater(0.0)


func test_a_dot_says_what_its_points_are_for() -> void:
	var callouts: ShotCallouts = _loop.get_node(^"%ShotCallouts")
	var said: Array[String] = []
	for part: ScorePart in [
		ScorePart.new(ScorePart.Kind.SHOTS, 2000, 1.0, 0.0),
		ScorePart.new(ScorePart.Kind.SHOTS, 1000, 3.0, 0.0),
		ScorePart.new(ScorePart.Kind.BUMP, 50, 1.0, 1.0),
		ScorePart.new(ScorePart.Kind.FLIGHT, 50, 0.2, 1.5),
		ScorePart.new(ScorePart.Kind.TIME, 120, 14.0, 2.0),
	]:
		said.append(callouts.words_of(part))

	assert_array(said).is_equal(["hole in one", "3 shots", "bump", "0.2 s air", "14 s"])


func test_with_reduced_motion_it_comes_and_goes_by_fading() -> void:
	_device.is_motion_reduced = true
	_open(true)
	assert_float(_presence).is_less(1.0)
	await _until(func() -> bool: return _presence == 1.0)

	_loop.end(ResultLoop.RETRY)
	await get_tree().process_frame
	assert_float(_presence).is_greater(0.0)
	await _until(func() -> bool: return _presence == 0.0)


func test_it_comes_and_goes_whole_when_the_device_changes_meanwhile(
	is_reduced_at_first: bool, _test_parameters := [[false], [true]]
) -> void:
	_device.is_motion_reduced = is_reduced_at_first
	_open(true)
	await get_tree().process_frame

	_device.is_motion_reduced = not is_reduced_at_first
	await _until(func() -> bool: return _presence == 1.0 and not _notebook().is_moving())
	assert_float(_presence).is_equal(1.0)

	_loop.end(ResultLoop.RETRY)
	await _until(func() -> bool: return not _loop.is_processing())
	assert_float(_presence).is_zero()
	assert_bool((_loop.get_node(^"%PaperLayer") as CanvasLayer).visible).is_false()


func test_another_game_mode_has_its_own_notebook() -> void:
	_loop.notebook = SINGLE_HOLE
	_open(true)
	await _until(_is_up)
	_touch.tap(0, _on(^"%Retry"))

	assert_array(_outcomes).is_equal([ResultLoop.RETRY])
	assert_object(_notebook().data).is_same(SINGLE_HOLE)


func _open(has_next: bool) -> void:
	var score := LevelScore.new()
	score.parts = [
		ScorePart.new(ScorePart.Kind.SHOTS, 1000, 2.0, 0.0),
		ScorePart.new(ScorePart.Kind.BUMP, 50, 1.0, 1.0),
		ScorePart.new(ScorePart.Kind.TIME, 120, 14.0, 2.0),
	]
	(
		_loop
		. start(
			{
				ResultLoop.SCORE: score,
				ResultLoop.SHOT: _shot(),
				ResultLoop.HAS_NEXT: has_next,
			}
		)
	)


func _shot() -> ShotRecording:
	var shot := ShotRecording.new()
	for step: int in 3:
		shot.add_point(step, Vector3.RIGHT * step)
	return shot


func _is_up() -> bool:
	return _presence == 1.0 and not _notebook().is_moving() and _sticker(^"%Retry").is_enabled


func _until(is_so: Callable) -> void:
	for frame: int in MAX_FRAMES:
		if is_so.call():
			return
		await get_tree().process_frame
	fail("It did not happen within %d frames." % MAX_FRAMES)


func _notebook() -> ResultNotebook:
	return _loop.get_node(^"%PaperStage").get_child(-1)


func _sticker(path: NodePath) -> PaperSticker:
	return _notebook().get_node(path)


func _page() -> ResultPagePrint:
	return _notebook().get_node(^"%ResultPagePrint")


func _score() -> String:
	return (_page().get_node(^"%Score") as Label).text


## Where [param sticker] shows on the screen.
func _on(sticker: NodePath) -> Vector2:
	return PaperStage.shown_at(_sticker(sticker), Vector3.ZERO)
