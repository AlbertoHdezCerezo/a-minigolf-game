extends GdUnitTestSuite
## ResultTimeline: the ball runs the shot from its start to its end and slows down; each dot comes
## when the ball is there, never too soon after the one before; the score climbs with it and lands
## with the line; the shot straightens from its first point to its last; a failed level has only its
## two ends and no score. FRONT-05, RULE-08, ARC-40.

const TOLERANCE: float = 0.001

var _config: ResultConfig


func before_test() -> void:
	_config = ResultConfig.new()


func test_the_ball_runs_from_the_tee_to_the_end_of_the_shot() -> void:
	var timeline: ResultTimeline = _timeline([_part(ScorePart.Kind.BUMP, 50, 5.0)])

	assert_float(timeline.ball_at(0.0)).is_zero()
	assert_float(timeline.ball_at(timeline.start)).is_zero()
	assert_float(timeline.ball_at(timeline.done)).is_equal(1.0)
	var last: float = 0.0
	for step: int in 20:
		var time: float = lerpf(timeline.start, timeline.done, (step + 1) / 20.0)
		assert_float(timeline.ball_at(time)).is_greater(last)
		last = timeline.ball_at(time)


func test_each_dot_comes_as_the_ball_is_there() -> void:
	var timeline: ResultTimeline = _timeline(
		[_part(ScorePart.Kind.BUMP, 50, 3.0), _part(ScorePart.Kind.FLIGHT, 75, 8.0)]
	)

	for dot: ResultDot in timeline.dots:
		assert_float(timeline.ball_at(dot.time)).is_equal_approx(dot.share, TOLERANCE)
	assert_float(timeline.dots[1].share).is_equal_approx(0.3, TOLERANCE)
	assert_float(timeline.dots[2].share).is_equal_approx(0.8, TOLERANCE)


func test_bumps_close_together_still_come_one_after_another() -> void:
	var timeline: ResultTimeline = _timeline(
		[
			_part(ScorePart.Kind.BUMP, 50, 5.0),
			_part(ScorePart.Kind.BUMP, 100, 5.01),
			_part(ScorePart.Kind.BUMP, 150, 5.02),
		]
	)

	for index: int in range(1, timeline.dots.size()):
		var gap: float = timeline.dots[index].time - timeline.dots[index - 1].time
		assert_float(gap).is_greater_equal(_config.dot_gap - TOLERANCE)


func test_the_score_climbs_with_the_ball_and_lands_with_the_line() -> void:
	var timeline: ResultTimeline = _timeline(
		[_part(ScorePart.Kind.BUMP, 50, 3.0), _part(ScorePart.Kind.BUMP, 100, 6.0)]
	)

	assert_int(timeline.score_at(timeline.start)).is_zero()
	assert_int(timeline.score_at(timeline.dots[1].time)).is_equal(50)
	assert_int(timeline.score_at(timeline.dots[2].time)).is_equal(150)
	assert_int(timeline.score_at(timeline.lift)).is_equal(150)
	assert_int(timeline.score_at(timeline.final)).is_equal(1270)


func test_the_shot_straightens_from_its_first_point_to_its_last() -> void:
	var timeline: ResultTimeline = _timeline([])

	assert_float(timeline.straight_at(timeline.lift, 0.0)).is_zero()
	var midway: float = timeline.lift + 0.4
	assert_float(timeline.straight_at(midway, 0.0)).is_greater(timeline.straight_at(midway, 1.0))
	assert_float(timeline.straight_at(timeline.rest, 1.0)).is_equal(1.0)


func test_the_way_passes_through_every_dot_and_flight() -> void:
	var shot: ShotRecording = _shot()
	shot.flights = [ShotFlight.new(2.03, 1.0, Vector3.ZERO)]
	var score: LevelScore = _score([_part(ScorePart.Kind.BUMP, 50, 7.77)])

	var timeline := ResultTimeline.new(shot, score, _config)

	assert_bool(timeline.shares.has(timeline.dots[1].share)).is_true()
	assert_float(timeline.flights[0].x).is_equal_approx(0.203, TOLERANCE)
	assert_float(timeline.flights[0].y).is_equal_approx(0.303, TOLERANCE)
	assert_vector(timeline.points[0]).is_equal(Vector3.ZERO)
	assert_vector(timeline.points[-1]).is_equal_approx(Vector3.RIGHT * 10.0, Vector3.ONE * 0.001)
	assert_int(timeline.points.size()).is_equal(timeline.shares.size())


func test_a_failed_level_has_only_the_ends_of_its_shot() -> void:
	var timeline := ResultTimeline.new(_shot(), null, _config)

	assert_int(timeline.dots.size()).is_equal(2)
	assert_object(timeline.dots[0].part).is_null()
	assert_int(timeline.score_at(timeline.rest)).is_zero()


func test_a_level_with_no_recorded_shot_still_ends() -> void:
	var timeline := ResultTimeline.new(null, null, _config)

	assert_float(timeline.rest).is_greater(timeline.done)
	assert_vector(timeline.points[-1]).is_equal(Vector3.ZERO)


func _timeline(style: Array[ScorePart]) -> ResultTimeline:
	return ResultTimeline.new(_shot(), _score(style), _config)


func _score(style: Array[ScorePart]) -> LevelScore:
	var score := LevelScore.new()
	score.parts = [ScorePart.new(ScorePart.Kind.SHOTS, 1000, 2, 0.0)]
	score.parts.append_array(style)
	score.parts.append(ScorePart.new(ScorePart.Kind.TIME, 120, 14.0, 10.0))
	return score


func _part(kind: ScorePart.Kind, points: int, seconds: float) -> ScorePart:
	return ScorePart.new(kind, points, 1.0, seconds)


## Ten metres in ten seconds, as fast all the way.
func _shot() -> ShotRecording:
	var recording := ShotRecording.new()
	for step: int in 11:
		recording.add_point(step, Vector3.RIGHT * step)
	return recording
