extends GdUnitTestSuite
## BiomeShaderParameters: it gives a value to the shaders under one of its names, remembers
## it, and its names agree with the project settings and with the shaders. Only the biome
## and the level's environment write its parameters, and only through it; the other owners of
## global shader parameters are named here. ARC-16.

const Parameters = preload("res://scenes/core/world/biome/biome_shader_parameters.gd")
const SCRIPT_FOLDERS: Array[String] = ["res://scenes/", "res://utils/"]
const SHADER_EXTENSIONS: Array[String] = ["gdshader", "gdshaderinc"]
const SETTING_PREFIX: String = "shader_globals/"
const GLOBAL_UNIFORM_PATTERN: String = "(?m)^\\s*global\\s+uniform\\s+(?:highp\\s+)?\\w+\\s+(\\w+)"
const RAW_WRITE: String = "global_shader_parameter_set"
const GATE: String = "res://scenes/core/world/biome/biome_shader_parameters.gd"
## The other scripts that may write global shader parameters: each one writes only its own.
const OTHER_WRITERS: Array[String] = ["res://lib/occlusion/occlusion_cutout_parameters.gd"]


func test_write_remembers_the_value_it_gave_to_the_shaders() -> void:
	Parameters.write(Parameters.DEPTH_DISTANCE, 3.5)

	assert_float(Parameters.read(Parameters.DEPTH_DISTANCE)).is_equal(3.5)


func test_every_parameter_is_declared_in_the_project() -> void:
	var declared: Array[StringName] = _declared_parameters()

	for parameter: StringName in Parameters.ALL:
		(
			assert_bool(declared.has(parameter))
			. override_failure_message("%s is not declared in the project settings" % parameter)
			. is_true()
		)


func test_every_declared_parameter_has_an_owner() -> void:
	var owned: Array[StringName] = _owned_parameters()

	for parameter: StringName in _declared_parameters():
		(
			assert_bool(owned.has(parameter))
			. override_failure_message("%s is declared but written by no one" % parameter)
			. is_true()
		)


func test_every_parameter_a_shader_reads_has_an_owner() -> void:
	var owned: Array[StringName] = _owned_parameters()
	var read: Array[StringName] = _parameters_read_by_shaders()

	assert_array(read).is_not_empty()
	for parameter: StringName in read:
		(
			assert_bool(owned.has(parameter))
			. override_failure_message("a shader reads %s, which no one writes" % parameter)
			. is_true()
		)


func test_no_parameter_is_listed_twice() -> void:
	var seen: Array[StringName] = []
	for parameter: StringName in Parameters.ALL:
		assert_bool(seen.has(parameter)).is_false()
		seen.append(parameter)


func test_the_biome_shares_no_parameter_with_another_owner() -> void:
	for parameter: StringName in OcclusionCutoutParameters.NAMES:
		assert_bool(Parameters.ALL.has(parameter)).is_false()


func test_no_unnamed_script_writes_a_global_shader_parameter() -> void:
	for folder: String in SCRIPT_FOLDERS:
		for path: String in _files(folder, ["gd"]):
			if path == GATE or path in OTHER_WRITERS:
				continue
			(
				assert_bool(FileAccess.get_file_as_string(path).contains(RAW_WRITE))
				. override_failure_message("%s writes past BiomeShaderParameters" % path)
				. is_false()
			)


func _owned_parameters() -> Array[StringName]:
	var owned: Array[StringName] = Parameters.ALL.duplicate()
	owned.append_array(OcclusionCutoutParameters.NAMES)
	return owned


func _declared_parameters() -> Array[StringName]:
	var declared: Array[StringName] = []
	for property: Dictionary in ProjectSettings.get_property_list():
		var name: String = property["name"]
		if name.begins_with(SETTING_PREFIX):
			declared.append(StringName(name.trim_prefix(SETTING_PREFIX)))
	return declared


func _parameters_read_by_shaders() -> Array[StringName]:
	var pattern: RegEx = RegEx.create_from_string(GLOBAL_UNIFORM_PATTERN)
	var read: Array[StringName] = []
	for folder: String in SCRIPT_FOLDERS:
		for path: String in _files(folder, SHADER_EXTENSIONS):
			for found: RegExMatch in pattern.search_all(FileAccess.get_file_as_string(path)):
				read.append(StringName(found.get_string(1)))
	return read


func _files(folder: String, extensions: Array[String]) -> Array[String]:
	var files: Array[String] = []
	for directory: String in DirAccess.get_directories_at(folder):
		files.append_array(_files(folder.path_join(directory), extensions))
	for file: String in DirAccess.get_files_at(folder):
		if file.get_extension() in extensions:
			files.append(folder.path_join(file))
	return files
