extends GdUnitTestSuite
## LevelGameLoop started with a level: the loop plays that level in place of the hole its
## Level was made with, the new hole's cup is the one that counts, and the HUD's ink reads
## over the new hole's sky. LVL-01, FLOW-02, HUD-01, ARC-14.

const LEVEL_GAME_LOOP: PackedScene = preload(
	"res://scenes/core/level_game_loop/level_game_loop.tscn"
)
## How much faster than real time the shots run; the steps per second go up with it, so a
## step stays 1/60 s (#21).
const TIME_SCALE: int = 20
const STEPS_PER_SECOND: int = 60
## Long enough for the shot of these tests to finish.
const MAX_STEPS: int = 1200
const TOLERANCE: float = 0.0001
## Enough to roll two tiles into the cup, and no more.
const SHOT: float = 0.84
## A biome with a dark sky; the loop's own hole has a light one.
const DARK_BIOME: StringName = &"garden_at_dusk"

var _loop: LevelGameLoop
var _level: Level
var _other: LevelData


func before_test() -> void:
	Engine.time_scale = TIME_SCALE
	Engine.physics_ticks_per_second = STEPS_PER_SECOND * TIME_SCALE
	_loop = LEVEL_GAME_LOOP.instantiate()
	add_child(_loop)
	auto_free(_loop)
	_level = _loop.get_node("%Level")
	_other = LevelData.new()
	_other.biome = DARK_BIOME
	_other.set_tile(0, Vector2i(8, 0), LevelTile.new(&"tee"))
	_other.set_tile(0, Vector2i(9, 0), LevelTile.new(&"floor"))
	_other.set_tile(0, Vector2i(10, 0), LevelTile.new(&"cup", 0, GridSide.EAST))
	_loop.controller.enabled = true
	_loop.start({LevelGameLoop.LEVEL: _other})
	# Shapes added to the tree answer queries after a physics frame (#21).
	await get_tree().physics_frame


func after_test() -> void:
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = STEPS_PER_SECOND


func test_the_loop_plays_the_level_and_its_cup_is_the_one_that_counts() -> void:
	_level.ball.shoot(Vector3.RIGHT * SHOT)
	for i: int in MAX_STEPS:
		await get_tree().physics_frame
		if _level.ball.is_at_rest:
			break

	assert_float(_level.course.tee.global_position.x).is_equal_approx(2.0, TOLERANCE)
	assert_int(_loop.get_status()).is_equal(LevelGameState.Status.HOLED)


func test_the_huds_ink_reads_over_the_sky_of_the_level() -> void:
	var hud: LevelGameHud = _loop.get_node("%LevelGameHud")
	var shots: Control = hud.get_node("%Shots")

	assert_object(shots.modulate).is_equal(hud.config.light_ink)
