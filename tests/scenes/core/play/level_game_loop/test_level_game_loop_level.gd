extends GdUnitTestSuite
## LevelGameLoop started with a level: it plays the level's hole in the level's own biome, wind
## and limits, with the usual sun; another level on the same hole, and a hole without a level,
## are not touched by it; a level whose hole is not there changes nothing. LVL-06, LVL-08,
## RULE-06, ARC-27.

const LEVEL_GAME_LOOP: PackedScene = preload(
	"res://scenes/core/play/level_game_loop/level_game_loop.tscn"
)
const Parameters = preload("res://scenes/core/world/biome/biome_shader_parameters.gd")
## How much faster than real time the shots run; the steps per second go up with it, so a
## step stays 1/60 s (#21).
const TIME_SCALE: int = 20
const STEPS_PER_SECOND: int = 60
const MAX_STEPS: int = 1200
const TOLERANCE: float = 0.0001
const HOLE: StringName = &"tower_stair"
const HOLE_PATH: String = "res://resources/core/holes/tower_stair.json"
const BIOME: StringName = &"garden_at_dusk"
const WIND: float = 0.25
## Stops beside the tee.
const SHORT: float = 0.1

var _loop: LevelGameLoop
var _hole: Hole
var _usual: LevelEnvironmentConfig
var _windy: Level
var _outcomes: Array[StringName] = []


func before_test() -> void:
	Engine.time_scale = TIME_SCALE
	Engine.physics_ticks_per_second = STEPS_PER_SECOND * TIME_SCALE
	_loop = LEVEL_GAME_LOOP.instantiate()
	add_child(_loop)
	auto_free(_loop)
	_hole = _loop.hole
	_usual = _hole.environment
	_windy = Level.new()
	_windy.hole = HOLE
	_windy.biome = BIOME
	_windy.environment = LevelEnvironmentConfig.new()
	_windy.environment.wind = WindConfig.new()
	_windy.environment.wind.strength = WIND
	_windy.mode.constraints = [ShotLimit.new(1)]
	_outcomes = []
	_loop.ended.connect(
		func(outcome: StringName, _data: Dictionary) -> void: _outcomes.append(outcome)
	)


func after_test() -> void:
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = STEPS_PER_SECOND


func test_a_level_is_played_in_its_own_biome_and_wind_with_the_usual_sun() -> void:
	_loop.start({LevelGameLoop.LEVEL: _windy})

	assert_str(_hole.data.name).is_equal(_hole_of_the_game().name)
	assert_str(_hole.biome.resource_name).is_equal(_name_of_biome(BIOME))
	assert_float(Parameters.read(Parameters.WIND_STRENGTH)).is_equal_approx(WIND, TOLERANCE)
	assert_object(_hole.environment.sun).is_same(_usual.sun)


func test_a_level_is_played_under_its_own_limits() -> void:
	_loop.start({LevelGameLoop.LEVEL: _windy})
	await get_tree().physics_frame

	await _shoot_short()

	assert_array(_outcomes).is_equal([LevelGameLoop.FAILED])


func test_another_level_on_the_same_hole_is_played_its_own_way() -> void:
	var plain := Level.new()
	plain.hole = HOLE
	_loop.start({LevelGameLoop.LEVEL: _windy})

	_loop.start({LevelGameLoop.LEVEL: plain})
	await get_tree().physics_frame
	await _shoot_short()

	assert_str(_hole.data.biome).is_equal(_hole_of_the_game().biome)
	assert_object(_hole.environment).is_same(_usual)
	assert_array(_outcomes).is_empty()


func test_a_hole_after_a_level_is_played_in_its_own_biome_and_the_usual_environment() -> void:
	_loop.start({LevelGameLoop.LEVEL: _windy})

	_loop.start({LevelGameLoop.HOLE: HOLE_PATH})

	assert_str(_hole.data.biome).is_equal(_hole_of_the_game().biome)
	assert_object(_hole.environment).is_same(_usual)


func test_a_level_started_again_stays_as_it_was() -> void:
	_loop.start({LevelGameLoop.LEVEL: _windy})
	await get_tree().physics_frame
	await _shoot_short()

	_loop.start()
	await _shoot_short()

	assert_float(_hole.environment.wind.strength).is_equal_approx(WIND, TOLERANCE)
	assert_array(_outcomes).is_equal([LevelGameLoop.FAILED, LevelGameLoop.FAILED])


func test_a_level_whose_hole_is_not_there_leaves_everything_in_place() -> void:
	_loop.start({LevelGameLoop.LEVEL: _windy})
	var in_place: HoleData = _hole.data
	var lost := Level.new()
	lost.id = &"lost"
	lost.hole = &"nowhere"

	await (
		assert_error(func() -> void: _loop.start({LevelGameLoop.LEVEL: lost}))
		. is_push_error(
			"LevelGameLoop: 'nowhere', the hole of level 'lost', cannot be read. There is no file at ."
		)
	)

	assert_object(_hole.data).is_same(in_place)
	assert_float(_hole.environment.wind.strength).is_equal_approx(WIND, TOLERANCE)


func test_a_level_that_was_refused_leaves_everything_in_place() -> void:
	_loop.start({LevelGameLoop.LEVEL: _windy})
	var in_place: HoleData = _hole.data

	await (
		assert_error(func() -> void: _loop.start({LevelGameLoop.LEVEL: null}))
		. is_push_error("LevelGameLoop: there is no level to play.")
	)

	assert_object(_hole.data).is_same(in_place)


func _hole_of_the_game() -> HoleData:
	return HoleData.store.load_from(HOLE_PATH).value


func _name_of_biome(id: StringName) -> String:
	var biome: BiomeConfig = BiomeLibrary.new().read(id).value
	return biome.resource_name


## Shoots, and waits until the ball rests and the loop has had a step to act on it.
func _shoot_short() -> void:
	_hole.ball.shoot(Vector3.RIGHT * SHORT)
	for i: int in MAX_STEPS:
		await get_tree().physics_frame
		if _hole.ball.is_at_rest:
			await get_tree().physics_frame
			await get_tree().physics_frame
			return
	fail("The ball did not come to rest within %d steps." % MAX_STEPS)
