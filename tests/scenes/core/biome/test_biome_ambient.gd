extends GdUnitTestSuite
## BiomeAmbient: it gives the sky shader the light from above and below, and switches the
## ambient light off when the biome has none. SCN-05, ART-01, DBG-01.

const BIOME_SCENE: PackedScene = preload("res://scenes/core/biome/biome.tscn")

var _ambient: BiomeAmbient
var _material: ShaderMaterial
# Read through a variable: GDScript folds a property read straight off a constant when it
# compiles, and would never see the change.
var _environment: Environment = BiomeAmbient.ENVIRONMENT
var _biome: BiomeConfig


func before_test() -> void:
	var scene: Node = auto_free(BIOME_SCENE.instantiate())
	add_child(scene)
	_ambient = scene.get_node(^"Ambient")
	_material = BiomeAmbient.ENVIRONMENT.sky.sky_material as ShaderMaterial
	_biome = BiomeConfig.new()
	_biome.ambient = AmbientConfig.new()


func test_apply_gives_the_shader_the_light_from_above_and_below() -> void:
	_biome.ambient.above_color = Color.RED
	_biome.ambient.below_color = Color.BLUE

	_ambient.apply(_biome)

	assert_that(_material.get_shader_parameter(BiomeAmbient.ABOVE_COLOR)).is_equal(Color.RED)
	assert_that(_material.get_shader_parameter(BiomeAmbient.BELOW_COLOR)).is_equal(Color.BLUE)


func test_the_shader_has_a_uniform_for_each_colour() -> void:
	var uniforms: Array[String] = []
	for uniform: Dictionary in _material.shader.get_shader_uniform_list():
		uniforms.append(uniform["name"])

	assert_array(uniforms).contains([BiomeAmbient.ABOVE_COLOR, BiomeAmbient.BELOW_COLOR])


func test_a_live_edit_shows_at_once() -> void:
	_ambient.apply(_biome)

	_biome.ambient.set_value(&"above_color", Color.WHITE)

	assert_that(_material.get_shader_parameter(BiomeAmbient.ABOVE_COLOR)).is_equal(Color.WHITE)


func test_a_biome_without_ambient_light_switches_it_off() -> void:
	_ambient.apply(_biome)

	_ambient.apply(BiomeConfig.new())

	assert_int(_environment.ambient_light_source).is_equal(Environment.AMBIENT_SOURCE_DISABLED)


func test_ambient_light_that_comes_back_is_lit_by_the_sky_again() -> void:
	_ambient.apply(BiomeConfig.new())

	_ambient.apply(_biome)

	assert_int(_environment.ambient_light_source).is_equal(Environment.AMBIENT_SOURCE_SKY)
