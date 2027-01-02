extends GdUnitTestSuite
## The classes of the data group are plain, with no nodes. What they may use is checked with the
## other groups, in test_core_dependencies.gd. ARC-02, ARC-41.

const DATA: String = "res://scenes/core/data/"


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
