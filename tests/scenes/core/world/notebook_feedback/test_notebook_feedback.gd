extends GdUnitTestSuite
## NotebookFeedback on one notebook that the tests move: it is heard to slide, to open and to
## land, as loud as it moves fast, and never cut. FRONT-08, ARC-18.

const STAGE: PackedScene = preload("res://lib/paper/paper_stage.tscn")
const NOTEBOOK: PackedScene = preload("res://lib/paper/notebook/paper_notebook.tscn")
const FEEDBACK: PackedScene = preload(
	"res://scenes/core/world/notebook_feedback/notebook_feedback.tscn"
)
const FRAME: float = 1.0 / 60.0
## The most a sound may lose in one frame, as a share of its loudest.
const SMOOTH: float = 0.12

var _notebook: PaperNotebook
var _feedback: NotebookFeedback
## How loud the slide and the opening were, frame by frame, and when it landed.
var _slides: Array[float] = []
var _opens: Array[float] = []
var _landed_at: Array[float] = []


func before_test() -> void:
	_slides = []
	_opens = []
	_landed_at = []
	var stage: PaperStage = auto_free(STAGE.instantiate())
	_notebook = NOTEBOOK.instantiate()
	_notebook.data = NotebookData.new()
	stage.add_child(_notebook)
	add_child(stage)
	_feedback = FEEDBACK.instantiate()
	_feedback.subject = _notebook
	# The tests move the time themselves.
	_feedback.process_mode = Node.PROCESS_MODE_DISABLED
	_notebook.add_child(_feedback)


func test_coming_in_it_is_heard_until_it_lies_still() -> void:
	_notebook.is_coming_in = true
	_notebook.height.animate_value(1000.0, 1.0)
	_run(1.5)

	assert_float(_slides[30]).is_greater(_slides[5])
	assert_float(_slides[-1]).is_equal(0.0)


func test_making_way_for_another_it_is_silent() -> void:
	_notebook.height.animate_value(1000.0, 1.0)
	_run(1.5)

	assert_float(_slides.max()).is_equal(0.0)


func test_its_cover_is_heard_most_as_it_turns_fastest_and_not_once_it_is_open() -> void:
	_notebook.cover.animate_value(1.0, 1.3)
	_run(2.0)

	assert_int(_opens.find(_opens.max())).is_between(34, 46)
	assert_float(_opens[-1]).is_equal(0.0)
	assert_array(_landed_at).is_empty()


func test_turned_back_halfway_the_opening_dies_away_and_it_lands() -> void:
	_notebook.cover.animate_value(1.0, 1.3)
	_run(0.65)
	_notebook.cover.animate_value(0.0, 1.0)
	_run(1.5)

	assert_float(_biggest_drop(_opens)).is_between(0.01, SMOOTH)
	assert_float(_opens[-1]).is_equal(0.0)
	assert_array(_landed_at).has_size(1)


func test_closing_it_is_heard_once_as_the_cover_comes_down() -> void:
	_notebook.cover.animate_value(1.0)
	_run(FRAME)
	_notebook.cover.animate_value(0.0, 1.0)
	_run(1.5)

	assert_array(_landed_at).has_size(1)
	assert_float(_landed_at[0]).is_between(0.0, 0.2)
	assert_float(_opens.max()).is_equal(0.0)


func test_its_landing_plays_on_when_the_menu_is_switched_off() -> void:
	_notebook.get_parent().process_mode = Node.PROCESS_MODE_DISABLED

	assert_bool(_player_of(&"Lands").can_process()).is_true()


func test_put_somewhere_at_once_it_is_silent() -> void:
	_notebook.is_coming_in = true
	_notebook.cover.animate_value(1.0)
	_notebook.height.animate_value(1000.0)
	_run(0.5)
	_notebook.cover.animate_value(0.0)
	_run(0.5)

	assert_float(_slides.max()).is_equal(0.0)
	assert_float(_opens.max()).is_equal(0.0)
	assert_array(_landed_at).is_empty()


## Moves the notebook and its sounds, and listens.
func _run(seconds: float) -> void:
	for frame: int in roundi(seconds / FRAME):
		_notebook.step(FRAME)
		_feedback._process(FRAME)
		_slides.append(_loudness_of(&"Slides"))
		_opens.append(_loudness_of(&"Opens"))
		var landing: ContactSoundPlayer = _player_of(&"Lands")
		if landing.state == ContactSoundPlayer.State.BURST:
			_landed_at.append(_notebook.cover.value)
			landing.state = ContactSoundPlayer.State.SILENT


func _loudness_of(event: StringName) -> float:
	var player: ContactSoundPlayer = _player_of(event)
	player._process(FRAME)
	return player.get_volume()


func _player_of(event: StringName) -> ContactSoundPlayer:
	return _feedback.get_node("%s/Sound/Player" % event)


func _biggest_drop(loudness: Array[float]) -> float:
	var loudest: float = loudness.max()
	var biggest: float = 0.0
	for frame: int in range(1, loudness.size()):
		biggest = maxf(biggest, loudness[frame - 1] - loudness[frame])
	return biggest / maxf(loudest, 0.0001)
