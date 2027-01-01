extends GdUnitTestSuite
## LevelGameLoop's progress: it says how the level stands when a shot comes to rest and when the
## ball goes back to the tee, and nothing when the level is over; started with that, the ball, the
## shots and the time are where they were, unless the hole or its limits have changed; and the time
## waits while the player cannot play. It takes the replay so far along, which starts again with the
## level, and only its best shot once it is too long to save. SAVE-01, RULE-09, FLOW-05.

const LEVEL_GAME_LOOP: PackedScene = preload(
	"res://scenes/core/play/level_game_loop/level_game_loop.tscn"
)
## How much faster than real time the shots run; the steps per second go up with it, so a
## step stays 1/60 s (#21).
const TIME_SCALE: int = 20
const STEPS_PER_SECOND: int = 60
const MAX_STEPS: int = 1200
const WITHIN: Vector3 = Vector3.ONE * 0.001
## Stops beside the tee.
const SHORT: float = 0.1
## On the lane: into its cup, and the other way off its open end.
const INTO_THE_CUP: float = 1.0

var _loop: LevelGameLoop
var _said: Array[LevelProgress] = []


func before_test() -> void:
	Engine.time_scale = TIME_SCALE
	Engine.physics_ticks_per_second = STEPS_PER_SECOND * TIME_SCALE
	_said = []
	_loop = await _new_loop()
	_loop.start()
	_loop.progressed.connect(func(progress: LevelProgress) -> void: _said.append(progress))
	await get_tree().physics_frame


func after_test() -> void:
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = STEPS_PER_SECOND


func test_a_shot_that_comes_to_rest_says_how_the_level_stands() -> void:
	await _shoot_short()

	assert_int(_said.size()).is_equal(1)
	assert_int(_said[0].shots).is_equal(1)
	assert_float(_said[0].seconds).is_greater(0.0)
	assert_vector(_said[0].ball_position).is_equal_approx(_loop.hole.ball.global_position, WITHIN)


func test_a_reset_says_the_level_starts_again_only_when_it_was_played() -> void:
	_ask_for_a_reset()
	assert_array(_said).is_empty()

	await _shoot_short()
	_ask_for_a_reset()

	assert_int(_said.size()).is_equal(2)
	assert_int(_said[1].shots).is_equal(0)
	assert_vector(_said[1].ball_position).is_equal_approx(_on_the_tee(_loop), WITHIN)


func test_a_level_goes_on_from_its_progress() -> void:
	await _shoot_short()
	var other: LevelGameLoop = await _new_loop()
	other.start({LevelGameLoop.PROGRESS: _said[0]})
	var after: Array[LevelProgress] = []
	other.progressed.connect(func(progress: LevelProgress) -> void: after.append(progress))
	await get_tree().physics_frame

	assert_vector(other.hole.ball.global_position).is_equal_approx(_said[0].ball_position, WITHIN)
	assert_bool(other.hole.ball.is_at_rest).is_true()

	await _shoot(other, Vector3.FORWARD * SHORT)

	assert_int(after[0].replay.shots.size()).is_equal(2)
	assert_int(after[0].shots).is_equal(2)
	assert_float(after[0].seconds).is_greater(_said[0].seconds)


func test_the_progress_takes_the_replay_so_far_along() -> void:
	await _shoot_short()
	await _shoot_short()

	var replay: LevelReplay = _said[1].replay
	assert_str(replay.hole_fingerprint).is_equal(_loop.hole.data.fingerprint())
	assert_int(replay.shots.size()).is_equal(2)
	assert_vector(replay.shots[1].points[-1]).is_equal_approx(_said[1].ball_position, WITHIN)


func test_a_level_that_starts_again_starts_its_replay_again() -> void:
	await _shoot_short()
	_ask_for_a_reset()
	await get_tree().physics_frame
	await _shoot_short()

	assert_object(_said[1].replay).is_null()
	assert_int(_said[2].replay.shots.size()).is_equal(1)
	assert_int(_said[0].replay.shots.size()).is_equal(1)


func test_what_was_said_stays_as_it_was_when_more_is_played() -> void:
	await _shoot_short()
	await _shoot_short()

	assert_int(_said[0].replay.shots.size()).is_equal(1)
	assert_int(_said[1].replay.shots.size()).is_equal(2)


func test_a_replay_too_long_to_save_leaves_its_best_shot() -> void:
	await _shoot_short()
	var long := LevelReplay.new(_said[0].replay.hole_fingerprint)
	for i: int in LevelProgress.MAX_REPLAY_SHOTS:
		long.shots.append(ShotRecording.new())
	var bumped := ShotRecording.new()
	bumped.bumps = [ShotBump.new(0.1, Vector3.ZERO, Vector3.LEFT)]
	long.shots[3] = bumped
	_said[0].replay = long
	var other: LevelGameLoop = await _new_loop()
	other.start({LevelGameLoop.PROGRESS: _said[0]})
	var after: Array[LevelProgress] = []
	other.progressed.connect(func(progress: LevelProgress) -> void: after.append(progress))
	await get_tree().physics_frame

	await _shoot(other, Vector3.FORWARD * SHORT)

	assert_array(after[0].replay.shots).is_equal([bumped])
	assert_int(after[0].shots).is_equal(2)


func test_a_level_whose_hole_changed_starts_from_the_tee() -> void:
	await _shoot_short()
	_said[0].replay.hole_fingerprint = "another"
	var other: LevelGameLoop = await _new_loop()
	other.start({LevelGameLoop.PROGRESS: _said[0]})

	assert_vector(other.hole.ball.global_position).is_equal_approx(_on_the_tee(other), WITHIN)


func test_a_lost_ball_says_the_level_starts_again() -> void:
	await _play_the_lane([])
	await _shoot(_loop, Vector3.LEFT * INTO_THE_CUP)

	assert_int(_said.size()).is_equal(1)
	assert_int(_said[0].shots).is_equal(0)


func test_a_shot_that_fails_the_level_leaves_nothing_to_go_on_from() -> void:
	await _play_the_lane([ShotLimit.new(1)])
	await _shoot(_loop, Vector3.RIGHT * SHORT)

	assert_array(_said).is_empty()


func test_a_holed_ball_leaves_nothing_to_go_on_from_until_a_reset() -> void:
	await _play_the_lane([])
	await _shoot(_loop, Vector3.RIGHT * INTO_THE_CUP)
	assert_int(_loop.get_status()).is_equal(LevelGameState.Status.HOLED)
	assert_array(_said).is_empty()

	_ask_for_a_reset()

	assert_int(_said.size()).is_equal(1)
	assert_int(_said[0].shots).is_equal(0)


func test_a_level_whose_limits_are_broken_already_starts_from_the_tee() -> void:
	await _play_the_lane([])
	await _shoot(_loop, Vector3.RIGHT * SHORT)
	var ends: Array[StringName] = []
	_loop.ended.connect(func(outcome: StringName, _data: Dictionary) -> void: ends.append(outcome))
	var mode := LevelGameMode.new()
	mode.constraints = [ShotLimit.new(1)]
	_loop.start({LevelGameLoop.MODE: mode, LevelGameLoop.PROGRESS: _said[0]})
	await get_tree().physics_frame
	await get_tree().physics_frame

	assert_array(ends).is_empty()
	assert_vector(_loop.hole.ball.global_position).is_equal_approx(_on_the_tee(_loop), WITHIN)


func test_the_time_waits_while_the_player_cannot_play() -> void:
	await _shoot_short()
	_loop.controller.enabled = false
	for i: int in STEPS_PER_SECOND:
		await get_tree().physics_frame
	_loop.controller.enabled = true
	await _shoot_short()

	# The second roll is as long as the first; the wait between them does not count.
	assert_float(_said[1].seconds).is_less(_said[0].seconds * 2.0 + 0.5)


func _new_loop() -> LevelGameLoop:
	var loop: LevelGameLoop = auto_free(LEVEL_GAME_LOOP.instantiate())
	add_child(loop)
	loop.controller.enabled = true
	await get_tree().physics_frame
	return loop


func _on_the_tee(loop: LevelGameLoop) -> Vector3:
	return loop.hole.build.tee.ball_position(loop.hole.ball.config.radius)


func _ask_for_a_reset() -> void:
	var controller: LevelGameController = _loop.controller
	controller.reset_requested.emit()


## A straight lane of three tiles, open behind the tee, under [param constraints].
func _play_the_lane(constraints: Array[GameConstraint]) -> void:
	var lane := HoleData.new()
	lane.set_tile(0, Vector2i(0, 0), HoleTile.new(&"tee"))
	lane.set_tile(0, Vector2i(1, 0), HoleTile.new(&"floor"))
	lane.set_tile(0, Vector2i(2, 0), HoleTile.new(&"cup", 0, GridSide.EAST))
	var mode := LevelGameMode.new()
	mode.constraints = constraints
	_loop.start({LevelGameLoop.HOLE: lane, LevelGameLoop.MODE: mode})
	await get_tree().physics_frame


func _shoot_short() -> void:
	await _shoot(_loop, Vector3.FORWARD * SHORT)


func _shoot(loop: LevelGameLoop, velocity: Vector3) -> void:
	loop.hole.ball.shoot(velocity)
	await _step_until_rest(loop)


## Steps until the ball is at rest. A ball that never comes to rest fails the test.
func _step_until_rest(loop: LevelGameLoop) -> void:
	for i: int in MAX_STEPS:
		await get_tree().physics_frame
		if loop.hole.ball.is_at_rest:
			return
	fail("The ball did not come to rest within %d steps." % MAX_STEPS)
