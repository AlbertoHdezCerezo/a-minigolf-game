extends GdUnitTestSuite
## The Tower Stair built from tiles: its file is a level with a tee and a cup, every tile is
## one the tile library knows, and the hole can be finished, shot by shot, from the tee down
## the stair, up the climb and over the gap onto the island green. LVL-01, LVL-04.

const PATH: String = "res://resources/core/levels/tower_stair.json"
const TILES: CourseTileLibrary = preload("res://resources/core/tile_libraries/course_tiles.tres")
const LEVEL_SCENE: PackedScene = preload("res://scenes/core/level/level.tscn")
## How much faster than real time the shots run; the steps per second go up with it, so a
## step stays 1/60 s.
const TIME_SCALE: int = 20
const STEPS_PER_SECOND: int = 60
const MAX_STEPS: int = 2400
## The way takes about seven shots; a few more leave room for a jump that falls short and
## starts again from the tee.
const MAX_SHOTS: int = 16
const TILE: float = 0.25
## The way to the cup, flat on the ground (x, z): west along the top, south down the side,
## east along the bottom, north up the climb, and west off the kicker onto the island.
const WAY: Array[Vector2] = [
	Vector2(4 * TILE, 0.0),
	Vector2(0.0, 0.0),
	Vector2(0.0, 4 * TILE),
	Vector2(4 * TILE, 4 * TILE),
	Vector2(4 * TILE, TILE),
	Vector2(TILE, TILE),
]
## What a shot along each stretch of the way needs besides the rolling, in speed squared:
## nothing downhill, the climb, and nothing for the putts on the last one.
const EXTRA: Array[float] = [0.0, 0.0, 0.0, 2.6, 0.0]
## The shot that carries the ball off the kicker, over the gap and onto the island. Like the
## numbers around it, it is measured on the ball's physics as they are: retune it with them.
const JUMP_SPEED: float = 2.0
## Close enough to a point of the way to aim at the next one.
const REACHED: float = 0.05
## What the ball loses rolling a metre, in speed squared.
const ROLLING_LOSS: float = 1.25
## A fall into the gap: from how high over the water, how fast sideways, and the steps it
## takes at most.
const FALL: float = 0.1
const NUDGE: float = 0.1
const FALL_STEPS: int = 30


func after_test() -> void:
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = STEPS_PER_SECOND


func test_the_file_is_a_level_of_tiles_the_library_knows_with_a_tee_and_a_cup() -> void:
	var parsed: Parsed = LevelData.store.load_from(PATH)

	assert_str(parsed.error).is_empty()
	var level: LevelData = parsed.value
	var markers: Array[CourseTile.Marker] = []
	for layer: LevelLayer in level.layers:
		for cell: Vector2i in layer.tiles:
			var tile: CourseTile = TILES.find(layer.tiles[cell].tile)
			assert_object(tile).is_not_null()
			markers.append(tile.marker)
	assert_int(markers.count(CourseTile.Marker.TEE)).is_equal(1)
	assert_int(markers.count(CourseTile.Marker.CUP)).is_equal(1)
	assert_bool(BiomeLibrary.new().path_of(level.biome).is_empty()).is_false()


func test_a_ball_that_falls_short_of_the_island_lands_in_the_water() -> void:
	var level: Level = auto_free(LEVEL_SCENE.instantiate())
	add_child(level)
	level.open_file(PATH)
	level.ball_fell_out.connect(level.reset)
	var water: Water = level.course.waters[0]
	var falls: Array[bool] = []
	water.ball_fell_in.connect(func(_ball: Ball) -> void: falls.append(true))
	var over_the_gap := Vector3(2 * TILE, water.height() + FALL, TILE)

	level.ball.place_at(level.course.to_global(over_the_gap))
	level.ball.shoot(Vector3.LEFT * NUDGE)
	for step: int in FALL_STEPS:
		await get_tree().physics_frame

	assert_int(falls.size()).is_equal(1)


func test_the_hole_can_be_finished() -> void:
	Engine.time_scale = TIME_SCALE
	Engine.physics_ticks_per_second = STEPS_PER_SECOND * TIME_SCALE
	var level: Level = auto_free(LEVEL_SCENE.instantiate())
	add_child(level)
	level.open_file(PATH)
	var holed: Array[bool] = []
	level.course.cup.ball_entered.connect(func(_ball: Ball) -> void: holed.append(true))
	level.ball_fell_out.connect(level.reset)
	await get_tree().physics_frame

	var shots: int = 0
	while holed.is_empty() and shots < MAX_SHOTS:
		shots += 1
		level.ball.shoot(_shot_from(level.ball.global_position))
		await _until_rest(level.ball)

	(
		assert_bool(holed.is_empty())
		. override_failure_message(
			(
				"The ball was not holed in %d shots; it rests at %s."
				% [shots, level.ball.global_position]
			)
		)
		. is_false()
	)


## The shot a careful player takes from [param position]: at the next point of the way, hard
## enough to get there. Before the gap the player first lines the ball up, then jumps.
func _shot_from(position: Vector3) -> Vector3:
	var flat := Vector2(position.x, position.z)
	var next: int = _next_point(flat)
	var target: Vector2 = WAY[next]
	var is_before_the_gap: bool = next == WAY.size() - 1 and flat.distance_to(target) > TILE
	if is_before_the_gap and flat.distance_to(WAY[next - 1]) > REACHED:
		target = WAY[next - 1]
		is_before_the_gap = false
	var towards: Vector2 = target - flat
	# A ball close to its target is past the climb: it only needs the putt.
	var extra: float = EXTRA[next - 1] if towards.length() > TILE else 0.0
	var speed: float = sqrt(towards.length() * ROLLING_LOSS + extra)
	if is_before_the_gap:
		speed = JUMP_SPEED
	var direction: Vector2 = towards.normalized()
	return Vector3(direction.x, 0.0, direction.y) * speed


## The point of the way to aim at from [param flat]: the end of the stretch it is on, or the
## point after it when that end is reached.
func _next_point(flat: Vector2) -> int:
	var closest: int = 0
	var closest_distance: float = INF
	for index: int in WAY.size() - 1:
		var on_stretch: Vector2 = Geometry2D.get_closest_point_to_segment(
			flat, WAY[index], WAY[index + 1]
		)
		if flat.distance_to(on_stretch) < closest_distance:
			closest_distance = flat.distance_to(on_stretch)
			closest = index
	var next: int = closest + 1
	if flat.distance_to(WAY[next]) < REACHED and next + 1 < WAY.size():
		next += 1
	return next


func _until_rest(ball: Ball) -> void:
	for step: int in MAX_STEPS:
		await get_tree().physics_frame
		if ball.is_at_rest:
			return
	fail("The ball did not come to rest within %d steps." % MAX_STEPS)
