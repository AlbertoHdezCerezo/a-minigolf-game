extends GdUnitTestSuite
## A group of the game uses only the ones ARC-02 lets it use, and none uses the debug tools. So
## the game and the level editor stay apart, and each is exported without the other.

const CORE: String = "res://scenes/core/"
## The groups each group may use, besides itself.
const USES: Dictionary[String, Array] = {
	"game": ["menu", "play", "world", "data"],
	"menu": ["play", "world", "data"],
	"play": ["world", "data"],
	"world": ["data"],
	"data": [],
	"editor": ["world", "data"],
}
const EXTENSIONS: Array[String] = ["gd", "gdshader", "gdshaderinc", "tscn", "tres"]


func test_every_group_has_its_rule_and_its_files() -> void:
	assert_array(Array(DirAccess.get_directories_at(CORE))).contains_exactly_in_any_order(
		USES.keys()
	)
	for group: String in USES:
		assert_array(_files(CORE + group)).is_not_empty()


func test_no_group_names_a_file_of_a_group_it_may_not_use() -> void:
	var path_in_scenes := RegEx.create_from_string("res://scenes/[a-z0-9_/]*")
	for group: String in USES:
		for path: String in _files(CORE + group):
			for found: RegExMatch in path_in_scenes.search_all(FileAccess.get_file_as_string(path)):
				(
					assert_bool(_may_use(group, found.get_string()))
					. override_failure_message("%s uses %s" % [path, found.get_string()])
					. is_true()
				)


func test_no_group_names_a_class_of_a_group_it_may_not_use() -> void:
	var files_of_classes: Dictionary[String, String] = {}
	for entry: Dictionary in ProjectSettings.get_global_class_list():
		var file: String = entry["path"]
		if file.begins_with("res://scenes/"):
			files_of_classes[entry["class"]] = file
	assert_dict(files_of_classes).is_not_empty()

	var word := RegEx.create_from_string("\\b[A-Z][A-Za-z0-9]*\\b")
	for group: String in USES:
		for path: String in _files(CORE + group):
			for found: RegExMatch in word.search_all(_code_of(path)):
				var used: String = found.get_string()
				if not files_of_classes.has(used):
					continue
				(
					assert_bool(_may_use(group, files_of_classes[used]))
					. override_failure_message("%s uses %s" % [path, used])
					. is_true()
				)


func _may_use(group: String, path: String) -> bool:
	for used: String in [group] + USES[group]:
		if path.begins_with(CORE + used + "/"):
			return true
	return false


## The text of the file at [param path] without its comments and its texts, which may name
## anything.
func _code_of(path: String) -> String:
	var texts := RegEx.create_from_string("\"[^\"]*\"|'[^']*'")
	var lines := PackedStringArray()
	for line: String in FileAccess.get_file_as_string(path).split("\n"):
		lines.append(texts.sub(line, "", true).get_slice("#", 0))
	return "\n".join(lines)


func _files(folder: String) -> Array[String]:
	var files: Array[String] = []
	for directory: String in DirAccess.get_directories_at(folder):
		files.append_array(_files(folder.path_join(directory)))
	for file: String in DirAccess.get_files_at(folder):
		if file.get_extension() in EXTENSIONS:
			files.append(folder.path_join(file))
	return files
