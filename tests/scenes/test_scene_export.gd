extends GdUnitTestSuite
## Every scene still has all its nodes once it is exported. The export builds each scene and packs
## it again, and that drops what a scene adds or changes inside an instance of another scene,
## unless it marks that instance as [code][editable path="…"][/code]. Running from the project
## shows no sign of it.

const FOLDERS: Array[String] = ["res://scenes", "res://lib", "res://utils"]


func test_every_scene_keeps_its_nodes_when_packed_again() -> void:
	var paths: Array[String] = []
	for folder: String in FOLDERS:
		paths.append_array(_scenes(folder))

	assert_array(paths).is_not_empty()
	for path: String in paths:
		var lost: Array[String] = _lost_nodes(path)
		(
			assert_array(lost)
			. override_failure_message(
				"%s loses %s: mark the instance they are in as editable" % [path, lost]
			)
			. is_empty()
		)


## Returns the nodes the scene at [param path] adds or changes that it no longer does once it is
## packed again.
func _lost_nodes(path: String) -> Array[String]:
	var scene: PackedScene = load(path) as PackedScene
	var built: Node = scene.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	auto_free(built)
	var packed := PackedScene.new()
	assert_int(packed.pack(built)).is_equal(OK)
	var kept: Array[String] = _saved_nodes(packed)
	return _saved_nodes(scene).filter(func(node: String) -> bool: return node not in kept)


## Returns the path of every node [param scene] says something of.
func _saved_nodes(scene: PackedScene) -> Array[String]:
	var nodes: Array[String] = []
	var state: SceneState = scene.get_state()
	for index: int in state.get_node_count():
		nodes.append(str(state.get_node_path(index)).trim_prefix("./"))
	return nodes


func _scenes(folder: String) -> Array[String]:
	var scenes: Array[String] = []
	for directory: String in DirAccess.get_directories_at(folder):
		scenes.append_array(_scenes(folder.path_join(directory)))
	for file: String in DirAccess.get_files_at(folder):
		if file.get_extension() == "tscn":
			scenes.append(folder.path_join(file))
	return scenes
