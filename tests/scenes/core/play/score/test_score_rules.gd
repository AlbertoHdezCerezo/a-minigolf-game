extends GdUnitTestSuite
## ScoreRules: the shots against the par, the seconds under the target time, and the bumps and the
## air of the best shot add up; what is worth nothing is no part; a long straight wall is one wall;
## no completed level is worth less than the least. RULE-08, LVL-10, CODE-04.

const NORTH: Vector3 = Vector3.BACK
const EAST: Vector3 = Vector3.LEFT

var _config: ScoreConfig
var _rules: ScoreRules
var _level: Level


func before_test() -> void:
	_config = ScoreConfig.new()
	_rules = ScoreRules.new(_config)
	_level = Level.new()
	_level.par = 2
	_level.target_seconds = 20.0


func test_shots_are_worth_more_under_par_and_less_over_it(
	shots: int, worth: int, _test_parameters := [[1, 1500], [2, 1000], [3, 700], [4, 400]]
) -> void:
	var score: LevelScore = _rules.score_of(_level, shots, 60.0, _shot())

	assert_int(_points_of(score, ScorePart.Kind.SHOTS)).is_equal(worth)


func test_each_second_under_the_target_time_counts_up_to_the_most(
	seconds: float,
	worth: int,
	_test_parameters := [[14.9, 120], [19.99, 20], [20.0, 0], [75.0, 0], [0.5, 400]]
) -> void:
	assert_int(_points_of(_score(seconds), ScorePart.Kind.TIME)).is_equal(worth)


func test_time_is_worth_no_more_than_the_most() -> void:
	_level.target_seconds = 60.0

	assert_int(_points_of(_score(1.0), ScorePart.Kind.TIME)).is_equal(_config.time_most)


func test_each_new_wall_is_worth_more_than_the_one_before() -> void:
	var shot: ShotRecording = _shot([_wall(0), _wall(1), _wall(2)])

	assert_array(_bump_points(shot)).is_equal([50, 100, 150])


func test_no_more_walls_count_than_the_most() -> void:
	var walls: Array[ShotBump] = []
	for i: int in 7:
		walls.append(_wall(i))

	assert_array(_bump_points(_shot(walls))).is_equal([50, 100, 150, 200, 250])


func test_the_same_wall_again_is_worth_little_and_only_so_often() -> void:
	var walls: Array[ShotBump] = []
	for i: int in 7:
		walls.append(ShotBump.new(i, Vector3.ZERO, NORTH))

	assert_array(_bump_points(_shot(walls))).is_equal([50, 25, 25, 25, 25])


func test_one_straight_line_is_one_wall_however_long() -> void:
	var here := ShotBump.new(1.0, Vector3(0.0, 0.0, 0.0), NORTH)
	var along := ShotBump.new(2.0, Vector3(0.8, 0.0, 0.01), NORTH)

	assert_array(_bump_points(_shot([here, along]))).is_equal([50, 25])


func test_walls_that_face_another_way_or_stand_elsewhere_are_others() -> void:
	var here := ShotBump.new(1.0, Vector3.ZERO, NORTH)
	var turned := ShotBump.new(2.0, Vector3.ZERO, EAST)
	var across := ShotBump.new(3.0, Vector3(0.0, 0.0, 0.5), NORTH)

	assert_array(_bump_points(_shot([here, turned, across]))).is_equal([50, 100, 150])


func test_air_counts_by_the_tenth_of_a_second() -> void:
	var shot: ShotRecording = _shot([], [ShotFlight.new(1.0, 0.4, Vector3.ZERO)])

	assert_int(_points_of(_rules.score_of(_level, 2, 20.0, shot), ScorePart.Kind.FLIGHT)).is_equal(
		100
	)


func test_the_parts_go_as_the_shot_went_with_the_shots_first_and_the_time_last() -> void:
	var shot: ShotRecording = _shot([_wall(3)], [ShotFlight.new(1.0, 0.5, Vector3.ZERO)])
	var kinds: Array[ScorePart.Kind] = []
	var seconds: Array[float] = []
	for part: ScorePart in _rules.score_of(_level, 2, 14.0, shot).parts:
		kinds.append(part.kind)
		seconds.append(part.seconds)

	(
		assert_array(kinds)
		. is_equal(
			[
				ScorePart.Kind.SHOTS,
				ScorePart.Kind.FLIGHT,
				ScorePart.Kind.BUMP,
				ScorePart.Kind.TIME,
			]
		)
	)
	assert_array(seconds).is_equal([0.0, 1.5, 3.0, 10.0])


func test_the_score_is_all_its_parts_together() -> void:
	var shot: ShotRecording = _shot(
		[_wall(0), _wall(1), _wall(2), _wall(3), _wall(4)], [ShotFlight.new(1.0, 1.0, Vector3.ZERO)]
	)

	# A hole in one off five walls, a second in the air and 14 seconds.
	assert_int(_rules.score_of(_level, 1, 14.0, shot).total()).is_equal(2620)


func test_a_flight_is_told_in_the_tenths_it_was_paid_for() -> void:
	var shot: ShotRecording = _shot([], [ShotFlight.new(1.0, 0.27, Vector3.ZERO)])

	var part: ScorePart = _rules.score_of(_level, 2, 20.0, shot).parts[1]

	assert_float(part.amount).is_equal_approx(0.2, 0.0001)


func test_a_clumsy_play_is_worth_the_least() -> void:
	assert_int(_rules.score_of(_level, 12, 90.0, _shot()).total()).is_equal(_config.least)


func test_a_level_without_a_recorded_shot_still_has_a_score() -> void:
	assert_int(_rules.score_of(_level, 2, 20.0, null).total()).is_equal(1000)


func test_the_best_shot_is_the_one_whose_bumps_and_air_are_worth_the_most() -> void:
	var plain: ShotRecording = _shot()
	var bumped: ShotRecording = _shot([_wall(0)])
	var stylish: ShotRecording = _shot([_wall(0)], [ShotFlight.new(1.0, 0.2, Vector3.ZERO)])

	assert_object(_rules.best_of([plain, stylish, bumped])).is_same(stylish)


func test_of_two_shots_worth_the_same_the_later_one_is_the_best() -> void:
	var first: ShotRecording = _shot()
	var last: ShotRecording = _shot()

	assert_object(_rules.best_of([first, last])).is_same(last)


func test_no_shots_have_no_best_one() -> void:
	assert_object(_rules.best_of([])).is_null()


func _score(seconds: float) -> LevelScore:
	return _rules.score_of(_level, 2, seconds, _shot())


## A shot of ten seconds.
func _shot(bumps: Array[ShotBump] = [], flights: Array[ShotFlight] = []) -> ShotRecording:
	var recording := ShotRecording.new()
	recording.add_point(0.0, Vector3.ZERO)
	recording.add_point(10.0, Vector3.RIGHT)
	recording.bumps = bumps
	recording.flights = flights
	return recording


## A bump on a wall of its own, [param index] seconds after the shot.
func _wall(index: int) -> ShotBump:
	return ShotBump.new(index, Vector3(0.0, 0.0, index), NORTH)


func _bump_points(shot: ShotRecording) -> Array[int]:
	var points: Array[int] = []
	for part: ScorePart in _rules.score_of(_level, 2, 20.0, shot).parts:
		if part.kind == ScorePart.Kind.BUMP:
			points.append(part.points)
	return points


func _points_of(score: LevelScore, kind: ScorePart.Kind) -> int:
	var points: int = 0
	for part: ScorePart in score.parts:
		if part.kind == kind:
			points += part.points
	return points
