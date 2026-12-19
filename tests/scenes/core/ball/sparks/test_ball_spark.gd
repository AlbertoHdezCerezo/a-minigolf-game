extends GdUnitTestSuite
## BallSpark: one drop made by hand, checked by whether it shows and what it hands its shader.
## The look itself is the shader's. BALL-07.

var _spark: BallSpark


func before_test() -> void:
	var config: BallBounceParticlesConfig = BallBounceParticlesConfig.new()
	_spark = auto_free(BallSpark.new(BallSparkMaterials.new(config)))
	add_child(_spark)


func test_a_drop_is_made_hidden() -> void:
	assert_bool(_spark.visible).is_false()


func test_a_shown_drop_hands_its_layout_and_the_walls_normal_to_the_shader() -> void:
	var layout: BallSparkLayout = BallSparkLayout.new(0, 1)
	layout.fan_angle = 0.3
	layout.length = 0.04
	layout.travel = 0.02
	_spark.set_age(0.2)

	_spark.show_as(layout, Vector3.LEFT)

	assert_bool(_spark.visible).is_true()
	assert_vector(_spark.get_instance_shader_parameter(&"hit_normal")).is_equal(Vector3.LEFT)
	assert_float(_spark.get_instance_shader_parameter(&"fan_angle")).is_equal_approx(0.3, 0.0001)
	assert_float(_spark.get_instance_shader_parameter(&"length_m")).is_equal_approx(0.04, 0.0001)
	assert_float(_spark.get_instance_shader_parameter(&"travel")).is_equal_approx(0.02, 0.0001)
	assert_float(_spark.get_instance_shader_parameter(&"age")).is_equal(0.0)


func test_a_drops_age_reaches_the_shader() -> void:
	_spark.set_age(0.25)

	assert_float(_spark.get_instance_shader_parameter(&"age")).is_equal_approx(0.25, 0.0001)
