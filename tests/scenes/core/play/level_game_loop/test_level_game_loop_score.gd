extends GdUnitTestSuite
## LevelGameLoop's score and replay: a completed level ends with the score of its shots, its time
## and its best shot; a failed one ends with none, and its last shot; a level started again forgets
## the shots before. Either way its result carries the replay of every shot that counts, also the
## one a time limit cut short, and of one gone on with. RULE-05, RULE-08, RULE-09, ARC-39, ARC-41.

const LEVEL_GAME_LOOP: PackedScene = preload(
	"res://scenes/core/play/level_game_loop/level_game_loop.tscn"
)
const TIME_SCALE: int = 20
const STEPS_PER_SECOND: int = 60
const MAX_STEPS: int = 1200
const INTO_THE_CUP: float = 1.0
const SHORT: float = 0.1
## Into the wall beside the tee.
const INTO_THE_WALL: Vector3 = Vector3(0.1, 0.0, 0.8)

var _loop: LevelGameLoop
var _outcome: StringName
var _data: Dictionary = {}


func before_test() -> void:
	Engine.time_scale = TIME_SCALE
	Engine.physics_ticks_per_second = STEPS_PER_SECOND * TIME_SCALE
	_outcome = &""
	_data = {}
	_loop = auto_free(LEVEL_GAME_LOOP.instantiate())
	add_child(_loop)
	_loop.controller.enabled = true
	_loop.hole_out_delay = 0.0
	_loop.ended.connect(_on_loop_ended)


func after_test() -> void:
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = STEPS_PER_SECOND


func test_a_completed_level_ends_with_its_score_and_its_shot() -> void:
	await _play_the_lane([])
	await _shoot(Vector3.RIGHT * INTO_THE_CUP)
	await _until_it_ends()

	assert_str(_outcome).is_equal(LevelGameLoop.COMPLETED)
	var result: LevelResult = _data[LevelGameLoop.RESULT]
	var score: LevelScore = _data[LevelGameLoop.SCORE]
	var shot: ShotRecording = _data[LevelGameLoop.SHOT]
	assert_int(result.score).is_equal(score.total())
	assert_int(result.score).is_greater(1000)
	assert_int(shot.points.size()).is_greater(1)
	assert_str(result.replay.hole_fingerprint).is_equal(_loop.hole.data.fingerprint())
	assert_array(result.replay.shots).is_equal([shot])


func test_the_shot_with_the_most_style_is_the_one_shown() -> void:
	await _play_the_lane([])
	await _shoot(INTO_THE_WALL)
	await _aim_from_the_tee()
	await _shoot(Vector3.RIGHT * INTO_THE_CUP)
	await _until_it_ends()

	var shot: ShotRecording = _data[LevelGameLoop.SHOT]
	assert_array(shot.bumps).is_not_empty()
	var result: LevelResult = _data[LevelGameLoop.RESULT]
	assert_int(result.shots).is_equal(2)
	assert_int(result.replay.shots.size()).is_equal(2)
	assert_object(result.replay.shots[0]).is_same(shot)


func test_a_failed_level_ends_with_no_score_and_its_last_shot() -> void:
	await _play_the_lane([ShotLimit.new(2)])
	await _shoot(INTO_THE_WALL)
	await _aim_from_the_tee()
	await _shoot(Vector3.RIGHT * SHORT)
	await _until_it_ends()

	assert_str(_outcome).is_equal(LevelGameLoop.FAILED)
	var result: LevelResult = _data[LevelGameLoop.RESULT]
	assert_int(result.score).is_zero()
	assert_bool(_data.has(LevelGameLoop.SCORE)).is_false()
	var shot: ShotRecording = _data[LevelGameLoop.SHOT]
	assert_array(shot.bumps).is_empty()
	assert_int(result.replay.shots.size()).is_equal(2)
	assert_object(result.replay.shots[1]).is_same(shot)


func test_a_level_that_runs_out_of_time_mid_roll_ends_with_the_shot_so_far() -> void:
	await _play_the_lane([TimeLimit.new(0.3)])
	_loop.hole.ball.shoot(INTO_THE_WALL)
	await _until_it_ends()
	var shot: ShotRecording = _data[LevelGameLoop.SHOT]
	var points: int = shot.points.size()
	for i: int in STEPS_PER_SECOND:
		await get_tree().physics_frame

	assert_str(_outcome).is_equal(LevelGameLoop.FAILED)
	assert_int(points).is_greater(1)
	assert_int(shot.points.size()).is_equal(points)
	var result: LevelResult = _data[LevelGameLoop.RESULT]
	assert_int(result.shots).is_equal(1)
	assert_array(result.replay.shots).is_equal([shot])


func test_a_level_started_again_forgets_the_shots_before() -> void:
	await _play_the_lane([])
	await _shoot(INTO_THE_WALL)
	_loop.reset()
	await get_tree().physics_frame
	await _shoot(Vector3.RIGHT * INTO_THE_CUP)
	await _until_it_ends()

	var shot: ShotRecording = _data[LevelGameLoop.SHOT]
	assert_array(shot.bumps).is_empty()
	var result: LevelResult = _data[LevelGameLoop.RESULT]
	assert_int(result.replay.shots.size()).is_equal(1)


func test_a_level_played_again_gives_a_replay_of_its_own() -> void:
	await _play_the_lane([])
	await _shoot(INTO_THE_WALL)
	await _aim_from_the_tee()
	await _shoot(Vector3.RIGHT * INTO_THE_CUP)
	await _until_it_ends()
	var first: LevelResult = _data[LevelGameLoop.RESULT]
	_outcome = &""

	_loop.start()
	await get_tree().physics_frame
	await _shoot(Vector3.RIGHT * INTO_THE_CUP)
	await _until_it_ends()

	var second: LevelResult = _data[LevelGameLoop.RESULT]
	assert_int(second.replay.shots.size()).is_equal(1)
	assert_int(first.replay.shots.size()).is_equal(2)


func test_a_level_gone_on_with_ends_with_a_whole_replay() -> void:
	var said: Array[LevelProgress] = []
	_loop.progressed.connect(func(progress: LevelProgress) -> void: said.append(progress))
	await _play_the_lane([])
	await _shoot(INTO_THE_WALL)
	_loop.start({LevelGameLoop.PROGRESS: said[0]})
	await _aim_from_the_tee()
	await _shoot(Vector3.RIGHT * INTO_THE_CUP)
	await _until_it_ends()

	var shot: ShotRecording = _data[LevelGameLoop.SHOT]
	assert_array(shot.bumps).is_not_empty()
	var result: LevelResult = _data[LevelGameLoop.RESULT]
	assert_int(result.shots).is_equal(2)
	assert_int(result.replay.shots.size()).is_equal(2)
	assert_object(result.replay.shots[0]).is_same(shot)


## A straight lane of three tiles between two walls, open behind the tee, under [param constraints].
func _play_the_lane(constraints: Array[GameConstraint]) -> void:
	var lane := HoleData.new()
	lane.set_tile(0, Vector2i(0, 0), HoleTile.new(&"tee"))
	lane.set_tile(0, Vector2i(1, 0), HoleTile.new(&"floor"))
	lane.set_tile(0, Vector2i(2, 0), HoleTile.new(&"cup", 0, GridSide.EAST))
	for column: int in 3:
		lane.set_walls(0, Vector2i(column, 0), GridSide.NORTH | GridSide.SOUTH)
	var mode := LevelGameMode.new()
	mode.constraints = constraints
	_loop.start({LevelGameLoop.HOLE: lane, LevelGameLoop.MODE: mode})
	await get_tree().physics_frame


## Puts the ball back where the lane starts, without starting the level again.
func _aim_from_the_tee() -> void:
	var ball: Ball = _loop.hole.ball
	ball.place_at(_loop.hole.build.tee.ball_position(ball.config.radius))
	await get_tree().physics_frame
	await get_tree().physics_frame


func _shoot(velocity: Vector3) -> void:
	_loop.hole.ball.shoot(velocity)
	for i: int in MAX_STEPS:
		await get_tree().physics_frame
		if _loop.hole.ball.is_at_rest:
			return
	fail("The ball did not come to rest within %d steps." % MAX_STEPS)


func _until_it_ends() -> void:
	for i: int in STEPS_PER_SECOND:
		if not _outcome.is_empty():
			return
		await get_tree().physics_frame


func _on_loop_ended(outcome: StringName, data: Dictionary) -> void:
	_outcome = outcome
	_data = data
