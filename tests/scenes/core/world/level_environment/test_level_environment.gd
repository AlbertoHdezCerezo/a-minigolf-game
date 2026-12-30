extends GdUnitTestSuite
## LevelEnvironment: it hands a LevelEnvironmentConfig to its parts, hands it again when one of
## its parts is swapped, and stops listening to an environment it no longer shows. SCN-05,
## ART-01, ARC-10, DBG-01.

const SCENE: PackedScene = preload(
	"res://scenes/core/world/level_environment/level_environment.tscn"
)
const Parameters = preload("res://scenes/core/world/biome/biome_shader_parameters.gd")
const TOLERANCE: float = 0.0001

var _environment: LevelEnvironment
var _config: LevelEnvironmentConfig
var _sun: Node3D
var _wind: Node3D


func before_test() -> void:
	_config = LevelEnvironmentConfig.new()
	_config.sun = SunConfig.new()
	_config.wind = WindConfig.new()
	_environment = auto_free(SCENE.instantiate())
	add_child(_environment)
	_sun = _environment.get_node(^"Sun")
	_wind = _environment.get_node(^"Wind")
	_environment.apply(_config)


func test_the_scene_shows_the_games_environment_on_its_own() -> void:
	var environment: LevelEnvironment = auto_free(SCENE.instantiate())

	add_child(environment)

	assert_object(environment.config).is_not_null()
	assert_object(environment.config.sun).is_not_null()
	assert_object(environment.config.wind).is_not_null()
	# The one environment in the tree is the one of the test again.
	environment.apply(null)


func test_apply_shows_the_environment_it_is_given() -> void:
	var other: LevelEnvironmentConfig = LevelEnvironmentConfig.new()
	other.wind = WindConfig.new()
	other.wind.strength = 0.25

	_environment.apply(other)

	assert_object(_environment.config).is_same(other)
	assert_float(Parameters.read(Parameters.WIND_STRENGTH)).is_equal_approx(0.25, TOLERANCE)


func test_swapping_a_part_of_the_environment_shows_the_new_part() -> void:
	var fainter: SunConfig = SunConfig.new()
	fainter.shadow_strength = 0.5

	_config.set_value(&"sun", fainter)

	assert_float(Parameters.read(Parameters.SUN_SHADOW_STRENGTH)).is_equal_approx(0.5, TOLERANCE)


func test_taking_a_part_out_of_the_environment_leaves_it_out() -> void:
	_config.set_value(&"wind", null)

	assert_bool(_wind.visible).is_false()
	assert_bool(_sun.visible).is_true()


func test_applying_no_environment_leaves_every_part_out() -> void:
	_environment.apply(null)

	assert_bool(_sun.visible).is_false()
	assert_bool(_wind.visible).is_false()


func test_an_environment_that_was_replaced_is_no_longer_listened_to() -> void:
	_environment.apply(LevelEnvironmentConfig.new())

	assert_array(_config.changed.get_connections()).is_empty()
	assert_array(_config.sun.changed.get_connections()).is_empty()
	assert_array(_config.wind.changed.get_connections()).is_empty()


func test_an_environment_applied_before_it_is_in_the_scene_is_shown_once_it_is() -> void:
	_environment.apply(null)
	var early: LevelEnvironment = auto_free(SCENE.instantiate())
	_config.wind.strength = 2.0

	early.apply(_config)
	add_child(early)

	assert_float(Parameters.read(Parameters.WIND_STRENGTH)).is_equal_approx(2.0, TOLERANCE)
