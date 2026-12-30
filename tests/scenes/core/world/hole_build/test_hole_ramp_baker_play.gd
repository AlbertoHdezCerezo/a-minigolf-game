extends GdUnitTestSuite
## A flexible ramp baked into a hole, played without a screen: the ball rolls up it, down it
## and round its bend, and over the joins with its tiles without catching on them. TILE-14.

const LIBRARY: CourseTileLibrary = preload("res://resources/core/tile_libraries/course_tiles.tres")
const BALL_SCENE: PackedScene = preload("res://scenes/core/world/ball/ball.tscn")
## How much faster than real time the shots run; a physics step stays 1/60 s.
const TIME_SCALE: int = 20
const STEPS_PER_SECOND: int = 60
## Long enough for any shot of these tests to finish.
const MAX_STEPS: int = 1500
const TILE: float = 0.25
const STEP: float = 0.0625
## The ball settles a hair into or above the floor; a hop lifts it further than this.
const HOP_TOLERANCE: float = 0.002
## Sideways drift a straight roll may pick up over the joins of a whole lane, in metres.
const DRIFT_TOLERANCE: float = 0.01

var _ball: Ball
var _wall_hits: int = 0
var _landings: int = 0


func before_test() -> void:
	Engine.time_scale = TIME_SCALE
	Engine.physics_ticks_per_second = STEPS_PER_SECOND * TIME_SCALE
	_wall_hits = 0
	_landings = 0


func after_test() -> void:
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = STEPS_PER_SECOND


func test_the_ball_climbs_a_flexible_ramp_onto_a_higher_deck() -> void:
	var hole: HoleData = _lane(2)
	for layer: int in 3:
		hole.layers.append(HoleLayer.new())
	for x: int in range(6, 12):
		hole.set_tile(3, Vector2i(x, 0), HoleTile.new(&"floor"))
	hole.ramps.append(
		HoleRamp.new(
			HoleRampEnd.new(0, Rect2i(1, 0, 1, 1), GridSide.EAST),
			HoleRampEnd.new(3, Rect2i(6, 0, 1, 1), GridSide.WEST)
		)
	)
	await _play(hole)

	_shoot(Vector3.ZERO, Vector3.RIGHT * 2.3)
	await _step_until_rest()

	assert_float(_ball.global_position.x).is_greater(6 * TILE)
	assert_float(_ball.global_position.y).is_equal_approx(
		3 * STEP + _ball.config.radius, HOP_TOLERANCE
	)
	assert_float(_ball.global_position.z).is_equal_approx(0.0, DRIFT_TOLERANCE)
	assert_int(_wall_hits).is_equal(0)


func test_the_ball_rolls_onto_a_flexible_ramp_of_any_width_without_a_hop(
	side: int, width: float, _test_parameters := [[1, 0.5], [1, 0.75], [3, 2.0], [3, 3.0]]
) -> void:
	# Two decks a step apart, each `side` tiles wide, and a ramp that is level at both ends:
	# only the joins are in the ball's way.
	var hole := HoleData.new()
	hole.layers.append(HoleLayer.new())
	for z: int in side:
		for x: int in [0, 1]:
			hole.set_tile(0, Vector2i(x, z), HoleTile.new(&"floor"))
		for x: int in range(6, 12):
			hole.set_tile(1, Vector2i(x, z), HoleTile.new(&"floor"))
	var ramp := HoleRamp.new(
		HoleRampEnd.new(0, Rect2i(1, 0, 1, side), GridSide.EAST),
		HoleRampEnd.new(1, Rect2i(6, 0, 1, side), GridSide.WEST),
		0.5,
		1.0,
		width
	)
	hole.ramps.append(ramp)
	await _play(hole)
	var middle: float = (side - 1) * 0.5 * TILE

	_shoot(Vector3(0.0, 0.0, middle), Vector3.RIGHT * 1.8)
	await _step_until_rest()

	assert_float(_ball.global_position.x).is_greater(6 * TILE)
	assert_float(_ball.global_position.z).is_equal_approx(middle, DRIFT_TOLERANCE)
	assert_int(_landings).is_equal(0)


func test_a_slow_ball_rolls_off_a_deck_down_a_narrow_flexible_ramp() -> void:
	var hole: HoleData = _lane(2)
	hole.tile_at(0, Vector2i(0, 0)).walls = GridSide.WEST
	for layer: int in 3:
		hole.layers.append(HoleLayer.new())
	for x: int in range(6, 9):
		hole.set_tile(3, Vector2i(x, 0), HoleTile.new(&"floor"))
	var ramp := HoleRamp.new(
		HoleRampEnd.new(0, Rect2i(1, 0, 1, 1), GridSide.EAST),
		HoleRampEnd.new(3, Rect2i(6, 0, 1, 1), GridSide.WEST),
		0.5,
		0.0,
		0.75
	)
	hole.ramps.append(ramp)
	await _play(hole)

	# From just above the ramp, at walking pace: the lip must not hold it.
	_shoot(Vector3(6.3 * TILE, 3 * STEP, 0.0), Vector3.LEFT * 0.5)
	await _step_until_rest()

	assert_float(_ball.global_position.x).is_less(1.5 * TILE)
	assert_float(_ball.global_position.y).is_equal_approx(_ball.config.radius, HOP_TOLERANCE)


func test_the_ball_follows_the_bend_of_a_flexible_ramp_between_its_walls() -> void:
	var hole: HoleData = _lane(2)
	hole.layers.append(HoleLayer.new())
	hole.layers.append(HoleLayer.new())
	# A deck to the south-east, two steps up, joined on its north side.
	for y: int in range(4, 9):
		hole.set_tile(2, Vector2i(5, y), HoleTile.new(&"floor", 0, GridSide.EAST | GridSide.WEST))
	hole.ramps.append(
		HoleRamp.new(
			HoleRampEnd.new(0, Rect2i(1, 0, 1, 1), GridSide.EAST),
			HoleRampEnd.new(2, Rect2i(5, 4, 1, 1), GridSide.NORTH)
		)
	)
	await _play(hole)

	_shoot(Vector3.ZERO, Vector3.RIGHT * 2.4)
	await _step_until_rest()

	# It left the first lane heading east and is now on the deck, having turned south.
	assert_float(_ball.global_position.z).is_greater(3.5 * TILE)
	assert_float(_ball.global_position.x).is_between(4.5 * TILE, 5.5 * TILE)
	assert_float(_ball.global_position.y).is_equal_approx(
		2 * STEP + _ball.config.radius, HOP_TOLERANCE
	)
	assert_int(_wall_hits).is_greater(0)


## A lane of floor tiles on layer 0, from the origin towards the east.
func _lane(length: int) -> HoleData:
	var hole := HoleData.new()
	for x: int in length:
		hole.set_tile(0, Vector2i(x, 0), HoleTile.new(&"floor"))
	return hole


func _play(hole: HoleData) -> void:
	var build: HoleBuild = TileHoleBuilder.new(LIBRARY).bake(hole)
	add_child(build)
	auto_free(build)
	_ball = BALL_SCENE.instantiate()
	_ball.config = BallConfig.new()
	add_child(_ball)
	auto_free(_ball)
	_ball.wall_hit.connect(func(_collision: Collision3D) -> void: _wall_hits += 1)
	_ball.landed.connect(func(_collision: Collision3D) -> void: _landings += 1)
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


func _step_until_rest() -> void:
	for step: int in MAX_STEPS:
		if not await _step_while_moving():
			return
	fail("The ball did not come to rest within %d steps." % MAX_STEPS)
