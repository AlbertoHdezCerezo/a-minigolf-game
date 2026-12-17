extends GdUnitTestSuite
## The shared building blocks know nothing about the game: no file in utils/ refers to a
## scene of the game or to its resources. ARC-02.

const UTILS: String = "res://utils/"
const GAME_FOLDERS: Array[String] = ["res://scenes", "res://resources"]
const EXTENSIONS: Array[String] = ["gd", "gdshader", "gdshaderinc", "tscn", "tres"]


func test_no_file_in_utils_refers_to_the_game() -> void:
	var files: Array[String] = _files(UTILS)

	assert_array(files).is_not_empty()
	for path: String in files:
		var text: String = FileAccess.get_file_as_string(path)
		for folder: String in GAME_FOLDERS:
			(
				assert_bool(text.contains(folder))
				. override_failure_message("%s refers to %s" % [path, folder])
				. is_false()
			)


func _files(folder: String) -> Array[String]:
	var files: Array[String] = []
	for directory: String in DirAccess.get_directories_at(folder):
		files.append_array(_files(folder.path_join(directory)))
	for file: String in DirAccess.get_files_at(folder):
		if file.get_extension() in EXTENSIONS:
			files.append(folder.path_join(file))
	return files
