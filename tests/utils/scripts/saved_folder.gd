extends RefCounted
## A folder a test saves in, of its own, so the player's files are never touched.


## Deletes the folder at [param path] with all it holds. Only one a test made: its name starts
## with "test_".
static func remove(path: String) -> void:
	assert(path.begins_with("user://test_"), "Only the folder of a test is deleted.")
	if not DirAccess.dir_exists_absolute(path):
		return
	for folder: String in DirAccess.get_directories_at(path):
		remove(path.path_join(folder))
	for file: String in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(file))
	DirAccess.remove_absolute(path)
