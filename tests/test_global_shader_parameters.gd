extends GdUnitTestSuite
## Global shader parameters: every one a shader reads is declared in the project settings, and
## every declared one has an owner that writes it. No shader reads one yet: the first check
## guards the surface shaders to come (#18). ARC-16.

const SHADER_FOLDERS: Array[String] = ["res://scenes/", "res://utils/"]
const SHADER_EXTENSIONS: Array[String] = ["gdshader", "gdshaderinc"]
const SETTING_PREFIX: String = "shader_globals/"
const GLOBAL_UNIFORM_PATTERN: String = "(?m)^\\s*global\\s+uniform\\s+\\w+\\s+(\\w+)"


func test_every_global_parameter_a_shader_reads_is_declared() -> void:
	var declared: Array[StringName] = _declared_parameters()
	var read: Array[StringName] = _parameters_read_by_shaders()

	for parameter: StringName in read:
		(
			assert_bool(declared.has(parameter))
			. override_failure_message("%s is not declared in the project settings" % parameter)
			. is_true()
		)


func test_every_declared_global_parameter_is_written_by_someone() -> void:
	var written: Array[StringName] = BiomePalette.PARAMETERS
	var declared: Array[StringName] = _declared_parameters()

	assert_array(declared).is_not_empty()
	for parameter: StringName in declared:
		(
			assert_bool(written.has(parameter))
			. override_failure_message("%s is written by no one" % parameter)
			. is_true()
		)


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
	for folder: String in SHADER_FOLDERS:
		for path: String in _shader_files(folder):
			for found: RegExMatch in pattern.search_all(FileAccess.get_file_as_string(path)):
				read.append(StringName(found.get_string(1)))
	return read


func _shader_files(folder: String) -> Array[String]:
	var files: Array[String] = []
	for directory: String in DirAccess.get_directories_at(folder):
		files.append_array(_shader_files(folder.path_join(directory)))
	for file: String in DirAccess.get_files_at(folder):
		if file.get_extension() in SHADER_EXTENSIONS:
			files.append(folder.path_join(file))
	return files
