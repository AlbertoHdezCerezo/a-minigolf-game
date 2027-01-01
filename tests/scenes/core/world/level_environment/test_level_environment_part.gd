extends GdUnitTestSuite
## LevelEnvironmentPart: it shows the settings it picks from an environment, shows them again
## when they change, is left out when the environment has none, and shows nothing while it is
## out of the scene. The last tests run that contract over every part of the LevelEnvironment
## scene. ARC-10, DBG-01.

const Fixture := preload(
	"res://tests/scenes/core/world/level_environment/test_level_environment_part_fixture.gd"
)
const SCENE: PackedScene = preload(
	"res://scenes/core/world/level_environment/level_environment.tscn"
)

var _part: Fixture
var _environment: LevelEnvironmentConfig


func before_test() -> void:
	_part = auto_free(Fixture.new())
	add_child(_part)
	_environment = _full_environment()


func test_apply_shows_the_settings_it_picks() -> void:
	_part.apply(_environment)

	assert_bool(_part.visible).is_true()
	assert_int(_part.refresh_count).is_equal(1)


func test_apply_leaves_the_part_out_of_an_environment_without_its_settings() -> void:
	_environment.wind = null

	_part.apply(_environment)

	assert_bool(_part.visible).is_false()
	assert_int(_part.leave_out_count).is_equal(1)
	assert_int(_part.refresh_count).is_equal(0)


func test_apply_leaves_the_part_out_of_no_environment() -> void:
	_part.apply(null)

	assert_bool(_part.visible).is_false()
	assert_int(_part.leave_out_count).is_equal(1)


func test_a_change_of_its_settings_shows_them_again() -> void:
	_part.apply(_environment)

	_environment.wind.set_value(&"strength", 0.5)

	assert_int(_part.refresh_count).is_equal(2)


func test_a_change_of_other_settings_is_ignored() -> void:
	_part.apply(_environment)

	_environment.sun.set_value(&"shadow_strength", 0.3)

	assert_int(_part.refresh_count).is_equal(1)


func test_settings_that_were_replaced_are_no_longer_listened_to() -> void:
	_part.apply(_environment)
	var old_wind: WindConfig = _environment.wind
	_environment.wind = WindConfig.new()

	_part.apply(_environment)

	assert_array(old_wind.changed.get_connections()).is_empty()


func test_a_part_that_was_left_out_shows_again() -> void:
	_part.apply(null)

	_part.apply(_environment)

	assert_bool(_part.visible).is_true()


func test_a_part_that_leaves_the_scene_is_left_out() -> void:
	_part.apply(_environment)

	remove_child(_part)

	assert_int(_part.leave_out_count).is_equal(1)
	# Back in the tree, so the framework frees it with the test and counts no orphan.
	add_child(_part)


func test_a_part_put_back_in_the_scene_shows_its_settings_again() -> void:
	_part.apply(_environment)
	remove_child(_part)

	add_child(_part)

	assert_int(_part.refresh_count).is_equal(2)


func test_a_change_while_out_of_the_scene_shows_nothing() -> void:
	_part.apply(_environment)
	remove_child(_part)

	_environment.wind.set_value(&"strength", 0.5)

	assert_int(_part.refresh_count).is_equal(1)
	add_child(_part)


func test_settings_given_before_the_part_is_in_the_scene_show_once_it_is() -> void:
	var early: Fixture = auto_free(Fixture.new())

	early.apply(_environment)
	assert_int(early.refresh_count).is_equal(0)
	add_child(early)

	assert_int(early.refresh_count).is_equal(1)


# Role tests: every part of the LevelEnvironment scene keeps the contract.


func test_every_part_of_the_scene_shows_under_a_full_environment() -> void:
	var parts: Array[LevelEnvironmentPart] = _scene_parts()

	assert_array(parts).has_size(2)
	for part: LevelEnvironmentPart in parts:
		part.apply(null)

		part.apply(_environment)

		assert_bool(part.visible).override_failure_message("%s is hidden" % part.name).is_true()


func test_every_part_of_the_scene_is_left_out_of_an_empty_environment() -> void:
	for part: LevelEnvironmentPart in _scene_parts():
		part.apply(LevelEnvironmentConfig.new())

		assert_bool(part.visible).override_failure_message("%s shows" % part.name).is_false()


func _full_environment() -> LevelEnvironmentConfig:
	var environment: LevelEnvironmentConfig = LevelEnvironmentConfig.new()
	environment.sun = SunConfig.new()
	environment.wind = WindConfig.new()
	return environment


func _scene_parts() -> Array[LevelEnvironmentPart]:
	var scene: Node = auto_free(SCENE.instantiate())
	add_child(scene)
	var parts: Array[LevelEnvironmentPart] = []
	for child: Node in scene.get_children():
		if child is LevelEnvironmentPart:
			parts.append(child as LevelEnvironmentPart)
	return parts
