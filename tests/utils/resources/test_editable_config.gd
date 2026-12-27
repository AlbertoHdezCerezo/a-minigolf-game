extends GdUnitTestSuite
## EditableConfig: what the config panel lists, how an edit changes a setting and announces it,
## and the role every *Config plays. ARC-03, DBG-01, CODE-04.

const Fixture := preload("res://tests/utils/resources/test_editable_config_fixture.gd")
## Waiting for a signal that must not come: set_value emits at once, so a short wait is enough.
const NOT_EMITTED_WAIT_MS: int = 50

var _config: Fixture


func before_test() -> void:
	_config = Fixture.new()


# Incoming queries: what they return.


func test_get_editable_properties_lists_the_settings_and_their_groups_in_order() -> void:
	var names: Array[String] = []
	for property: Dictionary in _config.get_editable_properties():
		names.append(property["name"])

	assert_array(names).is_equal(
		["first", "Look", "color", "after_groups", "Parts", "Used", "part"]
	)


func test_get_display_name_is_the_class_name_without_config_in_words() -> void:
	assert_str(OcclusionCutoutConfig.new().get_display_name()).is_equal("Occlusion Cutout")


# Incoming command: its public side effect, and the outgoing commands it sends.


func test_set_value_changes_the_setting() -> void:
	_config.set_value(&"first", 2.5)

	assert_float(_config.first).is_equal_approx(2.5, 0.0001)


func test_set_value_takes_a_whole_number_for_a_decimal_setting() -> void:
	_config.set_value(&"first", 2)

	assert_float(_config.first).is_equal_approx(2.0, 0.0001)


func test_set_value_sets_a_nested_config() -> void:
	var part: EditableConfig = Fixture.new()

	_config.set_value(&"part", part)

	assert_object(_config.part).is_same(part)


func test_set_value_clears_a_nested_config() -> void:
	_config.part = Fixture.new()

	_config.set_value(&"part", null)

	assert_object(_config.part).is_null()


func test_set_value_announces_the_change() -> void:
	monitor_signals(_config)

	_config.set_value(&"first", 2.5)

	await assert_signal(_config).is_emitted(_config.changed)


func test_set_value_rejects_an_unknown_setting() -> void:
	monitor_signals(_config)

	await (
		assert_error(func() -> void: _config.set_value(&"not_exported", 9))
		. is_push_error(any_string())
	)

	assert_int(_config.not_exported).is_equal(0)
	await assert_signal(_config).wait_until(NOT_EMITTED_WAIT_MS).is_not_emitted(_config.changed)


func test_set_value_rejects_a_value_of_the_wrong_type() -> void:
	var before: float = _config.first
	monitor_signals(_config)

	await (
		assert_error(func() -> void: _config.set_value(&"first", "fast"))
		. is_push_error(any_string())
	)

	assert_float(_config.first).is_equal_approx(before, 0.0001)
	await assert_signal(_config).wait_until(NOT_EMITTED_WAIT_MS).is_not_emitted(_config.changed)


# Role test: every *Config of the game is an EditableConfig the panel can show.


func test_every_config_is_an_editable_config_with_a_name_and_settings() -> void:
	var configs: Array[String] = _config_class_names()

	assert_array(configs).is_not_empty()
	for config_class: String in configs:
		var script: GDScript = _global_class_script(config_class)
		var instance: Object = script.new()
		(
			assert_bool(instance is EditableConfig)
			. override_failure_message("%s is not an EditableConfig" % config_class)
			. is_true()
		)
		var config := instance as EditableConfig
		if config == null:
			continue
		assert_str(config.get_display_name()).is_not_empty()
		assert_array(config.get_editable_properties()).is_not_empty()


## The game's config classes: every global class named *Config in the game's folders, but the
## abstract ones. Found by name, so this suite names no core class. Add-ons have their own.
func _config_class_names() -> Array[String]:
	var names: Array[String] = []
	for entry: Dictionary in ProjectSettings.get_global_class_list():
		var name: String = entry["class"]
		var path: String = entry["path"]
		var is_game_code: bool = (
			path.begins_with("res://scenes/") or path.begins_with("res://utils/")
		)
		var is_abstract: bool = entry.get("is_abstract", false)
		if is_game_code and name.ends_with("Config") and not is_abstract:
			names.append(name)
	return names


func _global_class_script(global_name: String) -> GDScript:
	for entry: Dictionary in ProjectSettings.get_global_class_list():
		if entry["class"] == global_name:
			var path: String = entry["path"]
			return load(path)
	return null
