extends GdUnitTestSuite
## BallSparkMaterials: the material made from a fresh config, checked by the settings it hands
## its shader. BALL-07, DBG-01.

var _config: BallBounceParticlesConfig
var _materials: BallSparkMaterials


func before_test() -> void:
	_config = BallBounceParticlesConfig.new()
	_materials = BallSparkMaterials.new(_config)


func test_the_material_starts_on_the_configs_settings() -> void:
	var width: float = _materials.spark.get_shader_parameter(&"width")
	var fade_time: float = _materials.spark.get_shader_parameter(&"fade_time")

	assert_float(width).is_equal_approx(_config.width, 0.0001)
	assert_float(fade_time).is_equal_approx(_config.fade_time, 0.0001)


func test_changed_settings_reach_the_material_already_made() -> void:
	_config.set_value(&"width", 0.3)
	_config.set_value(&"fade_time", 0.5)

	var width: float = _materials.spark.get_shader_parameter(&"width")
	var fade_time: float = _materials.spark.get_shader_parameter(&"fade_time")
	assert_float(width).is_equal_approx(0.3, 0.0001)
	assert_float(fade_time).is_equal_approx(0.5, 0.0001)
