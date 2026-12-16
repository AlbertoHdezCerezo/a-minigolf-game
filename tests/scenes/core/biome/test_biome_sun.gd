extends GdUnitTestSuite
## BiomeSun: it places the light, fixed in the world, gives it the softness of the shadows and
## the world shaders the shadow's tone and strength, and switches both off when the biome has
## no sun. SCN-05, ART-01, ARC-16, DBG-01.

const BIOME_SCENE: PackedScene = preload("res://scenes/core/biome/biome.tscn")
const Parameters = preload("res://scenes/core/biome/biome_shader_parameters.gd")
const SETTING_PREFIX: String = "shader_globals/"
const TOLERANCE: float = 0.0001

var _sun: BiomeSun
var _light: DirectionalLight3D
var _biome: BiomeConfig


func before_test() -> void:
	var scene: Node = auto_free(BIOME_SCENE.instantiate())
	add_child(scene)
	_sun = scene.get_node(^"Sun")
	_light = scene.get_node(^"Sun/Light")
	_biome = BiomeConfig.new()
	_biome.sun = SunConfig.new()


func test_apply_gives_the_light_the_softness_of_the_shadows() -> void:
	_biome.sun.shadow_blur = 2.0

	_sun.apply(_biome)

	assert_float(_light.shadow_blur).is_equal_approx(2.0, TOLERANCE)


func test_the_light_itself_stays_plain_so_only_its_shadows_show() -> void:
	_sun.apply(_biome)

	assert_bool(_light.light_color.is_equal_approx(Color.WHITE)).is_true()
	assert_float(_light.light_energy).is_equal_approx(1.0, TOLERANCE)
	assert_float(_light.shadow_opacity).is_equal_approx(1.0, TOLERANCE)
	assert_bool(_light.shadow_enabled).is_true()


func test_apply_gives_the_shaders_the_tone_and_strength_of_the_shadows() -> void:
	_biome.sun.shadow_tint = Color.RED
	_biome.sun.shadow_strength = 0.5

	_sun.apply(_biome)

	assert_that(Parameters.read(Parameters.SUN_SHADOW_TINT)).is_equal(Color.RED)
	assert_float(Parameters.read(Parameters.SUN_SHADOW_STRENGTH)).is_equal(0.5)


func test_the_sun_stands_at_its_elevation_above_the_horizon() -> void:
	_biome.sun.elevation_degrees = 30.0

	_sun.apply(_biome)

	# The light shines along its -Z axis: its downward slope is the sun's elevation.
	var direction: Vector3 = -_light.global_basis.z
	assert_float(rad_to_deg(asin(-direction.y))).is_equal_approx(30.0, 0.01)


func test_the_sun_shines_from_its_direction_in_the_world() -> void:
	_biome.sun.direction_degrees = 0.0

	_sun.apply(_biome)

	# At 0° the sun is over +Z, so its light travels towards -Z.
	var direction: Vector3 = -_light.global_basis.z
	assert_float(direction.z).is_less(0.0)
	assert_float(direction.x).is_equal_approx(0.0, TOLERANCE)


func test_a_live_edit_shows_at_once() -> void:
	_sun.apply(_biome)

	_biome.sun.set_value(&"shadow_blur", 0.1)

	assert_float(_light.shadow_blur).is_equal_approx(0.1, TOLERANCE)


func test_a_biome_without_a_sun_switches_the_light_off() -> void:
	_sun.apply(BiomeConfig.new())

	assert_bool(_light.is_visible_in_tree()).is_false()


func test_a_biome_without_a_sun_tells_the_shaders_there_are_no_shadows() -> void:
	_sun.apply(_biome)

	_sun.apply(BiomeConfig.new())

	assert_float(Parameters.read(Parameters.SUN_SHADOW_STRENGTH)).is_equal(0.0)


func test_a_scene_without_a_biome_has_no_shadows() -> void:
	var declared: Variant = ProjectSettings.get_setting(
		SETTING_PREFIX + Parameters.SUN_SHADOW_STRENGTH
	)

	assert_float(declared["value"]).is_equal(0.0)
