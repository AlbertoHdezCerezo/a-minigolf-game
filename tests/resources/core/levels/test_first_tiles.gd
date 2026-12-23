extends GdUnitTestSuite
## The first hole built from tiles: its file is a level with a tee and a cup, every tile is
## one the tile library knows, and the hole can be finished, shot by shot, from the tee to the cup.

const PATH: String = "res://resources/core/levels/first_tiles.json"
const TILES: CourseTileLibrary = preload("res://resources/core/tile_libraries/course_tiles.tres")
const LEVEL_SCENE: PackedScene = preload("res://scenes/core/level/level.tscn")
## How much faster than real time the shots run; the steps per second go up with it, so a
## step stays 1/60 s.
const TIME_SCALE: int = 20
const STEPS_PER_SECOND: int = 60
const MAX_STEPS: int = 1500
const MAX_SHOTS: int = 25
const TILE: float = 0.25
## The way to the cup, flat on the ground (x, z): along the lane into the bank, up the ramp
## onto the deck, round the post, to the cup.
const WAY: Array[Vector2] = [
	Vector2(0.0, 0.0),
	Vector2(4 * TILE, 0.0),
	Vector2(4 * TILE, -3 * TILE),
	Vector2(3 * TILE, -4 * TILE),
	Vector2(4 * TILE, -5 * TILE),
]
## Close enough to a point of the way to aim at the next one.
const REACHED: float = 0.08
## What the ball loses rolling a metre, and climbing the ramp, in speed squared.
const ROLLING_LOSS: float = 1.25
const CLIMB_LOSS: float = 1.0
## The deck starts north of this line.
const DECK_EDGE: float = -2.5 * TILE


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


func test_the_hole_can_be_finished() -> void:
	Engine.time_scale = TIME_SCALE
	Engine.physics_ticks_per_second = STEPS_PER_SECOND * TIME_SCALE
	var level: Level = auto_free(LEVEL_SCENE.instantiate())
	level.level_path = PATH
	add_child(level)
	var holed: Array[bool] = []
	var falls: Array[bool] = []
	level.course.cup.ball_entered.connect(func(_ball: Ball) -> void: holed.append(true))
	level.ball_fell_out.connect(func() -> void: falls.append(true))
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
	assert_array(falls).is_empty()


## The shot a careful player takes from [param position]: at the next point of the way, hard
## enough to stop there.
func _shot_from(position: Vector3) -> Vector3:
	var flat := Vector2(position.x, position.z)
	var target: Vector2 = _next_point(flat)
	var towards: Vector2 = target - flat
	var speed_squared: float = towards.length() * ROLLING_LOSS
	if flat.y > DECK_EDGE and target.y < DECK_EDGE:
		speed_squared += CLIMB_LOSS
	var direction: Vector2 = towards.normalized()
	return Vector3(direction.x, 0.0, direction.y) * sqrt(speed_squared)


## The point of the way to aim at from [param flat]: the end of the stretch it is on, or the
## point after it when that end is reached.
func _next_point(flat: Vector2) -> Vector2:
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
	return WAY[next]


func _until_rest(ball: Ball) -> void:
	for step: int in MAX_STEPS:
		await get_tree().physics_frame
		if ball.is_at_rest:
			return
	fail("The ball did not come to rest within %d steps." % MAX_STEPS)
