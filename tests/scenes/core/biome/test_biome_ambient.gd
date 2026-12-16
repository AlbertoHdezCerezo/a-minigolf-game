extends GdUnitTestSuite
## BiomeAmbient: it gives the world shaders the tones and the light's direction, and plain
## white tones when the biome has no ambient light. SCN-05, ART-01, ARC-16.

const BIOME_SCENE: PackedScene = preload("res://scenes/core/biome/biome.tscn")
const Parameters = preload("res://scenes/core/biome/biome_shader_parameters.gd")
const TOLERANCE: float = 0.0001

var _ambient: BiomeAmbient
var _biome: BiomeConfig


func before_test() -> void:
	var scene: Node = auto_free(BIOME_SCENE.instantiate())
	add_child(scene)
	_ambient = scene.get_node(^"Ambient")
	_biome = BiomeConfig.new()
	_biome.ambient = AmbientConfig.new()


func test_apply_gives_the_shaders_the_three_tones() -> void:
	_biome.ambient.top_tint = Color.RED
	_biome.ambient.light_side_tint = Color.GREEN
	_biome.ambient.shade_side_tint = Color.BLUE

	_ambient.apply(_biome)

	assert_that(Parameters.read(Parameters.AMBIENT_TOP_TINT)).is_equal(Color.RED)
	assert_that(Parameters.read(Parameters.AMBIENT_LIGHT_SIDE_TINT)).is_equal(Color.GREEN)
	assert_that(Parameters.read(Parameters.AMBIENT_SHADE_SIDE_TINT)).is_equal(Color.BLUE)


func test_apply_gives_the_shaders_the_direction_the_light_comes_from() -> void:
	_biome.ambient.light_direction_degrees = 90.0

	_ambient.apply(_biome)

	# 90° is from +X: x is the world's X, y the world's Z.
	var direction: Vector2 = Parameters.read(Parameters.AMBIENT_LIGHT_DIRECTION)
	assert_bool(direction.is_equal_approx(Vector2(1.0, 0.0))).is_true()


func test_light_from_0_degrees_comes_from_plus_z() -> void:
	var direction: Vector2 = BiomeAmbient.light_direction(0.0)

	assert_float(direction.x).is_equal_approx(0.0, TOLERANCE)
	assert_float(direction.y).is_equal_approx(1.0, TOLERANCE)


func test_the_lights_direction_agrees_with_the_suns_at_the_same_angle() -> void:
	var sun: Node3D = auto_free(Node3D.new())
	sun.rotation_degrees = Vector3(-45.0, 30.0, 0.0)

	var direction: Vector2 = BiomeAmbient.light_direction(30.0)

	# A light shines along its -Z axis, so it comes from +Z.
	var from: Vector3 = sun.basis.z
	var flat_from: Vector2 = Vector2(from.x, from.z).normalized()
	assert_bool(direction.is_equal_approx(flat_from)).is_true()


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
