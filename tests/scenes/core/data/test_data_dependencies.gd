extends GdUnitTestSuite
## The data group is the last one: its classes are plain, with no nodes, and use no class of
## another group of the game. ARC-02, ARC-41.

const DATA: String = "res://scenes/core/data/"
const GAME: String = "res://scenes/core/"


func test_no_class_of_the_data_names_one_of_another_group() -> void:
	var others: Array[String] = []
	var data: Array[String] = []
	for entry: Dictionary in ProjectSettings.get_global_class_list():
		var path: String = entry["path"]
		if path.begins_with(DATA):
			data.append(path)
		elif path.begins_with(GAME):
			others.append(entry["class"])
	assert_array(data).is_not_empty()
	assert_array(others).is_not_empty()

	var word := RegEx.create_from_string("\\b[A-Z][A-Za-z0-9]+\\b")
	for path: String in data:
		for found: RegExMatch in word.search_all(_code_of(path)):
			(
				assert_bool(others.has(found.get_string()))
				. override_failure_message("%s uses %s" % [path, found.get_string()])
				. is_false()
			)


func test_no_class_of_the_data_names_a_file_of_another_part_of_the_game() -> void:
	var path_in_scenes := RegEx.create_from_string("res://scenes/[a-z_/]*")
	var checked: int = 0
	for entry: Dictionary in ProjectSettings.get_global_class_list():
		var path: String = entry["path"]
		if not path.begins_with(DATA):
			continue
		checked += 1
		for found: RegExMatch in path_in_scenes.search_all(FileAccess.get_file_as_string(path)):
			(
				assert_bool(found.get_string().begins_with(DATA))
				. override_failure_message("%s uses %s" % [path, found.get_string()])
				. is_true()
			)
	assert_int(checked).is_greater(0)


func test_every_class_of_the_data_is_plain() -> void:
	for entry: Dictionary in ProjectSettings.get_global_class_list():
		var path: String = entry["path"]
		if not path.begins_with(DATA):
			continue
		var script: GDScript = load(path)
		(
			assert_bool(ClassDB.is_parent_class(script.get_instance_base_type(), &"Node"))
			. override_failure_message("%s is a node" % path)
			. is_false()
		)


## The text of the script at [param path] without its comments and its texts, which may name
## anything.
func _code_of(path: String) -> String:
	var texts := RegEx.create_from_string("\"[^\"]*\"|'[^']*'")
	var lines := PackedStringArray()
	for line: String in FileAccess.get_file_as_string(path).split("\n"):
		lines.append(texts.sub(line, "", true).get_slice("#", 0))
	return "\n".join(lines)
