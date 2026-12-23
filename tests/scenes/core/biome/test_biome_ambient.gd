extends GdUnitTestSuite
## BiomeAmbient: it gives the world shaders the tones of the faces and of the shadows, and
## plain white tones when the biome has no ambient light. SCN-05, ART-01, ARC-16.

const BIOME_SCENE: PackedScene = preload("res://scenes/core/biome/biome.tscn")
const Parameters = preload("res://scenes/core/biome/biome_shader_parameters.gd")

var _ambient: BiomeAmbient
var _biome: BiomeConfig


func before_test() -> void:
	var scene: Node = auto_free(BIOME_SCENE.instantiate())
	add_child(scene)
	_ambient = scene.get_node(^"Ambient")
	_biome = BiomeConfig.new()
	_biome.ambient = AmbientConfig.new()


func test_apply_gives_the_shaders_the_four_tones() -> void:
	_biome.ambient.top_tint = Color.RED
	_biome.ambient.light_side_tint = Color.GREEN
	_biome.ambient.shade_side_tint = Color.BLUE
	_biome.ambient.shadow_tint = Color.BLACK

	_ambient.apply(_biome)

	assert_that(Parameters.read(Parameters.AMBIENT_TOP_TINT)).is_equal(Color.RED)
	assert_that(Parameters.read(Parameters.AMBIENT_LIGHT_SIDE_TINT)).is_equal(Color.GREEN)
	assert_that(Parameters.read(Parameters.AMBIENT_SHADE_SIDE_TINT)).is_equal(Color.BLUE)
	assert_that(Parameters.read(Parameters.AMBIENT_SHADOW_TINT)).is_equal(Color.BLACK)


func test_a_live_edit_shows_at_once() -> void:
	_ambient.apply(_biome)

	_biome.ambient.set_value(&"top_tint", Color.YELLOW)

	assert_that(Parameters.read(Parameters.AMBIENT_TOP_TINT)).is_equal(Color.YELLOW)


func test_a_biome_without_ambient_light_shows_every_surface_in_its_plain_colour() -> void:
	_ambient.apply(_biome)

	_ambient.apply(BiomeConfig.new())

	assert_that(Parameters.read(Parameters.AMBIENT_TOP_TINT)).is_equal(Color.WHITE)
	assert_that(Parameters.read(Parameters.AMBIENT_LIGHT_SIDE_TINT)).is_equal(Color.WHITE)
	assert_that(Parameters.read(Parameters.AMBIENT_SHADE_SIDE_TINT)).is_equal(Color.WHITE)
	assert_that(Parameters.read(Parameters.AMBIENT_SHADOW_TINT)).is_equal(Color.WHITE)
