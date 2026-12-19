extends GdUnitTestSuite
## BallSparkMaterials: the materials made from a fresh config, checked by the settings they hand
## their shaders. BALL-07, DBG-01.

var _config: BallBounceParticlesConfig
var _materials: BallSparkMaterials


func before_test() -> void:
	_config = BallBounceParticlesConfig.new()
	_materials = BallSparkMaterials.new(_config)


func test_the_materials_start_on_the_configs_settings() -> void:
	var width: float = _materials.spark.get_shader_parameter(&"width")
	var flash_time: float = _materials.flash.get_shader_parameter(&"flash_time")

	assert_float(width).is_equal_approx(_config.width, 0.0001)
	assert_float(flash_time).is_equal_approx(_config.flash_time, 0.0001)


func test_changed_settings_reach_the_materials_already_made() -> void:
	_config.set_value(&"width", 0.3)
	_config.set_value(&"fade_time", 0.5)
	_config.set_value(&"flash_radius", 0.05)

	var width: float = _materials.spark.get_shader_parameter(&"width")
	var fade_time: float = _materials.spark.get_shader_parameter(&"fade_time")
	var flash_radius: float = _materials.flash.get_shader_parameter(&"flash_radius")
	assert_float(width).is_equal_approx(0.3, 0.0001)
	assert_float(fade_time).is_equal_approx(0.5, 0.0001)
	assert_float(flash_radius).is_equal_approx(0.05, 0.0001)
