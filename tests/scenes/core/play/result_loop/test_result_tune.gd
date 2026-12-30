extends GdUnitTestSuite
## ResultTune: a knock and a higher note for each bump, a thud as the ball is there, the notes again
## with the line, a chord with the score, a run upwards for a new best, and two low notes for a
## failed level; a player who does not wait hears only its end. FRONT-05, ARC-40.

const LONG_AFTER: float = 100.0

var _config: ResultConfig


func before_test() -> void:
	_config = ResultConfig.new()


func test_each_bump_is_a_knock_and_a_higher_note() -> void:
	var timeline: ResultTimeline = _timeline([3.0, 6.0])
	var tune := ResultTune.new(timeline, false)

	tune.advance(timeline.dots[2].time)
	var heard: Array[ResultCue] = _take_all(tune)

	(
		assert_array(heard.map(_kind_of))
		. is_equal(
			[
				ResultCue.Kind.KNOCK,
				ResultCue.Kind.NOTE,
				ResultCue.Kind.KNOCK,
				ResultCue.Kind.NOTE,
			]
		)
	)
	assert_int(heard[3].pitch).is_greater(heard[1].pitch)


func test_nothing_sounds_before_its_time() -> void:
	var timeline: ResultTimeline = _timeline([3.0])
	var tune := ResultTune.new(timeline, false)

	tune.advance(timeline.dots[1].time - 0.01)

	assert_object(tune.take_due()).is_null()


func test_the_line_plays_its_notes_again_and_the_score_lands_on_a_chord() -> void:
	var timeline: ResultTimeline = _timeline([3.0, 6.0])
	var tune := ResultTune.new(timeline, false)
	tune.advance(timeline.done)
	_take_all(tune)

	tune.advance(timeline.final - 0.001 - timeline.done)
	assert_int(_take_all(tune).size()).is_equal(2)
	tune.advance(LONG_AFTER)

	assert_int(_take_all(tune).size()).is_equal(4)


func test_a_new_best_ends_on_a_run_upwards() -> void:
	var tune := ResultTune.new(_timeline([]), true)
	tune.advance(LONG_AFTER)

	var heard: Array[ResultCue] = _take_all(tune)

	assert_int(heard.size()).is_equal(1 + 4 + 4)
	assert_int(heard[-1].pitch).is_greater(heard[-4].pitch)


func test_who_does_not_wait_hears_only_the_end() -> void:
	var tune := ResultTune.new(_timeline([3.0, 6.0]), false)

	tune.skip_to_end()
	assert_int(_take_all(tune).size()).is_equal(1)
	tune.advance(LONG_AFTER)

	assert_int(_take_all(tune).size()).is_equal(3)


func test_a_failed_level_ends_on_two_notes_that_go_down() -> void:
	var tune := ResultTune.new(ResultTimeline.new(null, null, _config), false)
	tune.advance(LONG_AFTER)

	var heard: Array[ResultCue] = _take_all(tune)

	assert_int(heard.size()).is_equal(2)
	assert_int(heard[1].pitch).is_less(heard[0].pitch)


## The end of a level whose shot of ten seconds hit a wall at each of [param bumps].
func _timeline(bumps: Array[float]) -> ResultTimeline:
	var shot := ShotRecording.new()
	for step: int in 11:
		shot.add_point(step, Vector3.RIGHT * step)
	var score := LevelScore.new()
	score.parts = [ScorePart.new(ScorePart.Kind.SHOTS, 1000, 2.0, 0.0)]
	for seconds: float in bumps:
		score.parts.append(ScorePart.new(ScorePart.Kind.BUMP, 50, 1.0, seconds))
	score.parts.append(ScorePart.new(ScorePart.Kind.TIME, 0, 14.0, 10.0))
	return ResultTimeline.new(shot, score, _config)


func _take_all(tune: ResultTune) -> Array[ResultCue]:
	var cues: Array[ResultCue] = []
	var cue: ResultCue = tune.take_due()
	while cue != null:
		cues.append(cue)
		cue = tune.take_due()
	return cues


func _kind_of(cue: ResultCue) -> ResultCue.Kind:
	return cue.kind
