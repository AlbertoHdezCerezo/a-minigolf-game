extends GdUnitTestSuite
## BallSparkFlash: one flash made by hand. The look itself is the shader's. BALL-07.

var _flash: BallSparkFlash
var _materials: BallSparkMaterials


func before_test() -> void:
	_materials = BallSparkMaterials.new(BallBounceParticlesConfig.new())
	_flash = auto_free(BallSparkFlash.new(_materials))
	add_child(_flash)


func test_a_flash_is_made_hidden_with_the_flash_material() -> void:
	assert_bool(_flash.visible).is_false()
	assert_object(_flash.material_override).is_same(_materials.flash)


func test_a_flashs_age_reaches_the_shader() -> void:
	_flash.set_age(0.05)

	assert_float(_flash.get_instance_shader_parameter(&"age")).is_equal_approx(0.05, 0.0001)
