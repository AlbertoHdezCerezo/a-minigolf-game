extends GdUnitTestSuite
## A course baked from tiles, played without a screen: the ball rolls across the joins of
## tiles, up a ramp, along a wall that runs from tile to tile, through a gate and into the
## cup, without catching on a seam.

const LIBRARY: CourseTileLibrary = preload("res://resources/core/tile_libraries/course_tiles.tres")
const BALL_SCENE: PackedScene = preload("res://scenes/core/ball/ball.tscn")
## How much faster than real time the shots run; a physics step stays 1/60 s.
const TIME_SCALE: int = 20
const STEPS_PER_SECOND: int = 60
## Long enough for any shot of these tests to finish.
const MAX_STEPS: int = 1500
const TILE: float = 0.25
const STEP: float = 0.0625
const WALL: float = 0.034
## The ball settles a hair into or above the floor; a hop lifts it further than this.
const HOP_TOLERANCE: float = 0.002
## Sideways drift a straight roll may pick up over the joins of a whole lane, in metres.
const DRIFT_TOLERANCE: float = 0.01

var _ball: Ball
var _course: Course
var _wall_hits: int = 0
var _landings: int = 0
var _is_in_cup: bool = false


func before_test() -> void:
	Engine.time_scale = TIME_SCALE
	Engine.physics_ticks_per_second = STEPS_PER_SECOND * TIME_SCALE
	_wall_hits = 0
	_landings = 0
	_is_in_cup = false


func after_test() -> void:
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = STEPS_PER_SECOND


func test_the_ball_rolls_straight_across_the_joins_of_a_lane() -> void:
	await _play(_lane(8))
	# One value in a list, so the step callback can change it.
	var highest: Array[float] = [-INF]

	_shoot(Vector3(0.0, 0.0, 0.03), Vector3.RIGHT * 1.2)
	await _step_until_rest(func() -> void: highest[0] = maxf(highest[0], _ball.global_position.y))

	assert_float(_ball.global_position.x).is_greater(4 * TILE)
	assert_float(_ball.global_position.z).is_equal_approx(0.03, DRIFT_TOLERANCE)
	assert_float(highest[0]).is_less(_ball.config.radius + HOP_TOLERANCE)
	assert_int(_wall_hits).is_equal(0)


func test_the_ball_rolls_straight_along_the_seam_between_two_rows() -> void:
	var level: LevelData = _lane(8)
	for x: int in 8:
		level.set_tile(0, Vector2i(x, 1), LevelTile.new(&"floor"))
	await _play(level)

	# Right on the line where the two rows meet.
	_shoot(Vector3(0.0, 0.0, TILE * 0.5), Vector3.RIGHT * 1.2)
	await _step_until_rest()

	assert_float(_ball.global_position.x).is_greater(4 * TILE)
	assert_float(_ball.global_position.z).is_equal_approx(TILE * 0.5, DRIFT_TOLERANCE)


func test_the_ball_slides_along_a_wall_that_runs_from_tile_to_tile() -> void:
	var level: LevelData = _lane(8)
	for x: int in 8:
		level.tile_at(0, Vector2i(x, 0)).walls = GridSide.NORTH
	await _play(level)
	var against_the_wall: float = -TILE * 0.5 + WALL + _ball.config.radius

	# Pressed lightly into the wall all the way: a seam between two tiles would kick it back.
	_shoot(Vector3(0.0, 0.0, against_the_wall + 0.001), Vector3(1.2, 0.0, -0.05))
	var furthest: Array[float] = [against_the_wall]
	await _step_until_rest(func() -> void: furthest[0] = maxf(furthest[0], _ball.global_position.z))

	assert_float(_ball.global_position.x).is_greater(4 * TILE)
	assert_float(furthest[0]).is_less(against_the_wall + 0.02)


func test_the_ball_climbs_a_ramp_onto_the_next_deck() -> void:
	var level: LevelData = _lane(2)
	level.layers.append(LevelLayer.new())
	level.set_tile(0, Vector2i(2, 0), LevelTile.new(&"ramp_1"))
	for x: int in range(3, 9):
		level.set_tile(1, Vector2i(x, 0), LevelTile.new(&"floor"))
	await _play(level)

	_shoot(Vector3.ZERO, Vector3.RIGHT * 1.6)
	await _step_until_rest()

	assert_float(_ball.global_position.x).is_greater(2.5 * TILE)
	assert_float(_ball.global_position.y).is_equal_approx(STEP + _ball.config.radius, HOP_TOLERANCE)
	assert_float(_ball.global_position.z).is_equal_approx(0.0, DRIFT_TOLERANCE)


func test_the_ball_rolls_down_a_ramp_without_leaving_the_floor() -> void:
	var level := LevelData.new()
	level.layers.append(LevelLayer.new())
	level.set_tile(1, Vector2i(0, 0), LevelTile.new(&"floor"))
	# Turned half round, the ramp climbs towards the west: it comes down towards the east.
	level.set_tile(0, Vector2i(2, 0), LevelTile.new(&"ramp_long", 2))
	for x: int in range(3, 10):
		level.set_tile(0, Vector2i(x, 0), LevelTile.new(&"floor"))
	await _play(level)

	_shoot(Vector3(0.0, STEP, 0.0), Vector3.RIGHT * 0.6)
	await _step_until_rest()

	assert_float(_ball.global_position.x).is_greater(3 * TILE)
	assert_float(_ball.global_position.y).is_equal_approx(_ball.config.radius, HOP_TOLERANCE)
	assert_int(_landings).is_equal(0)


func test_the_ball_passes_through_the_opening_of_a_gate() -> void:
	var level: LevelData = _lane(6)
	level.set_tile(0, Vector2i(2, 0), LevelTile.new(&"gate"))
	await _play(level)

	_shoot(Vector3.ZERO, Vector3.RIGHT * 1.1)
	await _step_until_rest()

	assert_float(_ball.global_position.x).is_greater(3 * TILE)
	assert_int(_wall_hits).is_equal(0)


func test_the_ball_bounces_back_from_a_post_of_a_gate() -> void:
	var level: LevelData = _lane(6)
	level.set_tile(0, Vector2i(2, 0), LevelTile.new(&"gate"))
	await _play(level)

	_shoot(Vector3(0.0, 0.0, 0.09), Vector3.RIGHT * 1.1)
	await _step_until_rest()

	assert_float(_ball.global_position.x).is_less(2 * TILE)
	assert_int(_wall_hits).is_greater(0)


func test_a_bank_corner_sends_the_ball_round_the_turn() -> void:
	var level := LevelData.new()
	for x: int in range(-3, 0):
		level.set_tile(0, Vector2i(x, 0), LevelTile.new(&"floor"))
	level.set_tile(0, Vector2i.ZERO, LevelTile.new(&"bank_corner"))
	for y: int in range(-6, 0):
		var walls: int = GridSide.WEST | GridSide.EAST
		level.set_tile(0, Vector2i(0, y), LevelTile.new(&"floor", 0, walls))
	await _play(level)

	# From the west into the corner: the bank faces north-west and sends it north.
	_shoot(Vector3(-3 * TILE, 0.0, 0.0), Vector3.RIGHT * 1.6)
	await _step_until_rest()

	assert_float(_ball.global_position.z).is_less(-TILE)
	assert_float(_ball.global_position.x).is_equal_approx(0.0, TILE * 0.5)


func test_a_slow_ball_drops_into_the_cup() -> void:
	var level: LevelData = _lane(3)
	level.set_tile(0, Vector2i(3, 0), LevelTile.new(&"cup", 0, GridSide.EAST))
	await _play(level)

	_shoot(Vector3(2 * TILE, 0.0, 0.0), Vector3.RIGHT * 0.65)
	await _step_until_rest()

	assert_bool(_is_in_cup).is_true()
	assert_bool(_course.cup.holds(_ball.global_position)).is_true()


## A lane of floor tiles on layer 0, from the origin towards the east.
func _lane(length: int) -> LevelData:
	var level := LevelData.new()
	for x: int in length:
		level.set_tile(0, Vector2i(x, 0), LevelTile.new(&"floor"))
	return level


func _play(level: LevelData) -> void:
	_course = TileCourseBaker.new(LIBRARY).bake(level)
	add_child(_course)
	auto_free(_course)
	_ball = BALL_SCENE.instantiate()
	_ball.config = BallConfig.new()
	add_child(_ball)
	auto_free(_ball)
	_ball.wall_hit.connect(func(_collision: Collision3D) -> void: _wall_hits += 1)
	_ball.landed.connect(func(_collision: Collision3D) -> void: _landings += 1)
	if _course.cup != null:
		_course.cup.ball_entered.connect(func(_entered: Ball) -> void: _is_in_cup = true)
	await get_tree().physics_frame


## Shoots from the floor at `from`, a point on the floor.
func _shoot(from: Vector3, velocity: Vector3) -> void:
	_ball.place_at(from + Vector3.UP * _ball.config.radius)
	_ball.shoot(velocity)


func _step_while_moving() -> bool:
	if _ball.is_at_rest:
		return false
	await get_tree().physics_frame
	return true


## Steps until the ball rests, calling [param each_step] after every step it still moves.
func _step_until_rest(each_step: Callable = Callable()) -> void:
	for step: int in MAX_STEPS:
		if not await _step_while_moving():
			return
		if each_step.is_valid():
			each_step.call()
	fail("The ball did not come to rest within %d steps." % MAX_STEPS)
