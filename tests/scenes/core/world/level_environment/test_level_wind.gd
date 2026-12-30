extends GdUnitTestSuite
## LevelWind: it gives the flag's shader where the wind blows to and how hard, and still air
## when the level has no wind. ARC-05, ARC-10, ARC-16, DBG-01.

const SCENE: PackedScene = preload(
	"res://scenes/core/world/level_environment/level_environment.tscn"
)
const Parameters = preload("res://scenes/core/world/biome/biome_shader_parameters.gd")
const TOLERANCE: float = 0.0001

var _wind: LevelWind
var _environment: LevelEnvironmentConfig


func before_test() -> void:
	var scene: Node = auto_free(SCENE.instantiate())
	add_child(scene)
	_wind = scene.get_node(^"Wind")
	_environment = LevelEnvironmentConfig.new()
	_environment.wind = WindConfig.new()


func test_the_shaders_get_where_the_wind_blows_to() -> void:
	_environment.wind.direction_degrees = 90.0

	_wind.apply(_environment)

	# A wind from +X blows towards -X: that is the way the flag points.
	var towards: Vector3 = Parameters.read(Parameters.WIND_DIRECTION)
	assert_vector(towards).is_equal_approx(Vector3.LEFT, Vector3.ONE * TOLERANCE)


func test_the_shaders_get_how_hard_the_wind_blows() -> void:
	_environment.wind.strength = 2.5

	_wind.apply(_environment)

	assert_float(Parameters.read(Parameters.WIND_STRENGTH)).is_equal(2.5)


func test_a_live_edit_shows_at_once() -> void:
	_wind.apply(_environment)

	_environment.wind.set_value(&"strength", 0.2)

	assert_float(Parameters.read(Parameters.WIND_STRENGTH)).is_equal(0.2)


func test_a_level_without_a_wind_has_still_air() -> void:
	_wind.apply(_environment)

	_wind.apply(LevelEnvironmentConfig.new())

	assert_float(Parameters.read(Parameters.WIND_STRENGTH)).is_equal(0.0)
