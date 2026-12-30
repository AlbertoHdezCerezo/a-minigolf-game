extends GdUnitTestSuite
## ShotLimit: broken once the ball rests outside the cup after the last shot allowed, and not
## while it still rolls, when it is holed or when it is lost. It reads as a ratio, and is
## close on the last shot. RULE-04, RULE-07.

const LIMIT: int = 3

var _state: LevelGameState


func before_test() -> void:
	_state = LevelGameState.new()


func test_it_is_broken_when_the_last_shot_stops_outside_the_cup(
	shots: int, is_broken: bool, _test_parameters := [[0, false], [2, false], [3, true]]
) -> void:
	for shot: int in shots:
		_state.ball_shot()
		_state.ball_stopped()

	assert_bool(ShotLimit.new(LIMIT).is_broken(_state)).is_equal(is_broken)


func test_it_is_not_broken_while_the_last_shot_rolls() -> void:
	_shoot_the_last_shot()

	assert_bool(ShotLimit.new(LIMIT).is_broken(_state)).is_false()


func test_it_is_not_broken_when_the_last_shot_is_holed() -> void:
	_shoot_the_last_shot()
	_state.ball_entered_cup()
	_state.ball_stopped()

	assert_bool(ShotLimit.new(LIMIT).is_broken(_state)).is_false()


func test_it_is_not_broken_when_the_last_shot_is_lost() -> void:
	_shoot_the_last_shot()
	_state.ball_fell_out()

	assert_bool(ShotLimit.new(LIMIT).is_broken(_state)).is_false()


func _shoot_the_last_shot() -> void:
	for shot: int in LIMIT:
		_state.ball_shot()


func test_it_reads_as_the_shots_taken_of_the_ones_allowed_and_is_close_on_the_last(
	shots: int,
	text: String,
	is_close: bool,
	_test_parameters := [[0, "0/3", false], [1, "1/3", false], [2, "2/3", true], [3, "3/3", true]],
) -> void:
	for shot: int in shots:
		_state.ball_shot()

	assert_str(ShotLimit.new(LIMIT).text(_state)).is_equal(text)
	assert_bool(ShotLimit.new(LIMIT).is_close(_state)).is_equal(is_close)
