extends GdUnitTestSuite
## LevelSun: it gives the world shaders where the sun stands and how strong its shadows are,
## has its shadows fall the same way, and tells the shaders there are no shadows when the
## level has no sun or the sun has left the scene. SCN-05, ART-01, ARC-10, ARC-16, DBG-01.

const SCENE: PackedScene = preload(
	"res://scenes/core/world/level_environment/level_environment.tscn"
)
const Parameters = preload("res://scenes/core/world/biome/biome_shader_parameters.gd")
const SETTING_PREFIX: String = "shader_globals/"
const TOLERANCE: float = 0.0001

var _scene: Node
var _sun: LevelSun
var _environment: LevelEnvironmentConfig


func before_test() -> void:
	_scene = auto_free(SCENE.instantiate())
	add_child(_scene)
	_sun = _scene.get_node(^"Sun")
	_environment = LevelEnvironmentConfig.new()
	_environment.sun = SunConfig.new()


func test_the_shaders_get_where_the_sun_stands() -> void:
	_environment.sun.direction_degrees = 90.0
	_environment.sun.elevation_degrees = 0.0

	_sun.apply(_environment)

	# 90° is towards +X.
	var towards: Vector3 = Parameters.read(Parameters.SUN_DIRECTION)
	assert_vector(towards).is_equal_approx(Vector3.RIGHT, _within())


func test_a_sun_at_0_degrees_stands_towards_plus_z() -> void:
	var towards: Vector3 = LevelSun.towards_sun(0.0, 0.0)

	assert_vector(towards).is_equal_approx(Vector3.BACK, _within())


func test_the_sun_stands_off_the_grid_so_no_two_sides_of_a_block_match() -> void:
	var sun: Vector3 = LevelSun.flat_direction(SunConfig.new().direction_degrees)
	var flat_sun := Vector2(sun.x, sun.z)

	# The angle between each side of a block and the sun, as the shader measures it.
	var angles: Array[float] = []
	for side: Vector2 in [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]:
		angles.append(rad_to_deg(absf(side.angle_to(flat_sun))))
	angles.sort()
	var steps: Array[float] = [22.5, 67.5, 112.5, 157.5]
	for index: int in steps.size():
		assert_float(angles[index]).is_equal_approx(steps[index], 0.001)


func test_a_higher_sun_stands_further_up() -> void:
	var towards: Vector3 = LevelSun.towards_sun(90.0, 30.0)

	assert_float(rad_to_deg(asin(towards.y))).is_equal_approx(30.0, 0.01)
	assert_float(towards.length()).is_equal_approx(1.0, TOLERANCE)


func test_the_shadows_fall_from_where_the_shaders_are_told() -> void:
	var build: HoleBuild = auto_free(HoleBuild.new())
	build.playing_bounds = AABB(Vector3.ZERO, Vector3.ONE)
	add_child(build)
	_environment.sun.direction_degrees = 90.0
	_environment.sun.elevation_degrees = 45.0
	_sun.apply(_environment)

	_sun.shadow.show_hole(build)

	# The sun stands towards +X, so a top 1 m up throws its shadow 1 m towards -X.
	assert_float(_sun.shadow.map.area.x).is_equal_approx(-1.0, 0.05)


func test_it_is_turned_along_its_rays_for_the_shadows_of_the_hud() -> void:
	_environment.sun.direction_degrees = 30.0
	_environment.sun.elevation_degrees = 60.0

	_sun.apply(_environment)

	var towards: Vector3 = Parameters.read(Parameters.SUN_DIRECTION)
	assert_vector(_sun.global_basis.z).is_equal_approx(towards, _within())


func test_there_is_no_light_to_add_to_the_painted_colours() -> void:
	assert_array(_scene.find_children("*", "Light3D", true, false)).is_empty()


func test_the_shaders_get_how_strong_the_shadows_are() -> void:
	_environment.sun.shadow_strength = 0.5

	_sun.apply(_environment)

	assert_float(Parameters.read(Parameters.SUN_SHADOW_STRENGTH)).is_equal(0.5)


func test_a_live_edit_shows_at_once() -> void:
	_sun.apply(_environment)

	_environment.sun.set_value(&"direction_degrees", 0.0)
	_environment.sun.set_value(&"shadow_strength", 0.1)

	var towards: Vector3 = Parameters.read(Parameters.SUN_DIRECTION)
	assert_float(towards.x).is_equal_approx(0.0, TOLERANCE)
	assert_float(towards.z).is_greater(0.0)
	assert_float(Parameters.read(Parameters.SUN_SHADOW_STRENGTH)).is_equal(0.1)


func test_a_level_without_a_sun_has_no_cast_shadows() -> void:
	_sun.apply(_environment)

	_sun.apply(LevelEnvironmentConfig.new())

	assert_float(Parameters.read(Parameters.SUN_SHADOW_STRENGTH)).is_equal(0.0)


func test_a_sun_that_leaves_the_scene_takes_its_shadows_with_it() -> void:
	_sun.apply(_environment)

	remove_child(_scene)

	assert_float(Parameters.read(Parameters.SUN_SHADOW_STRENGTH)).is_equal(0.0)
	# Back in the tree, so the framework frees it with the test and counts no orphan.
	add_child(_scene)


func test_a_sun_put_back_in_the_scene_casts_its_shadows_again() -> void:
	_sun.apply(_environment)
	remove_child(_scene)

	add_child(_scene)

	assert_float(Parameters.read(Parameters.SUN_SHADOW_STRENGTH)).is_equal(1.0)


func test_a_scene_without_a_sun_has_no_cast_shadows() -> void:
	var declared: Variant = ProjectSettings.get_setting(
		SETTING_PREFIX + Parameters.SUN_SHADOW_STRENGTH
	)

	assert_float(declared["value"]).is_equal(0.0)


func _within() -> Vector3:
	return Vector3.ONE * TOLERANCE
