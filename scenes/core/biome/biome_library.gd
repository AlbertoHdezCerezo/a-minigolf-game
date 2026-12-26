class_name BiomeLibrary
extends RefCounted
## The biomes the game can show: the files that ship with the game and the ones saved on this
## device. A biome is known by its id, the name of its file without the extension. A saved
## biome with the id of a shipped one takes its place. An id is a [StorageId].

## Where the biomes that ship with the game are.
const SHIPPED_DIRECTORY: String = "res://resources/core/biomes"
## Where biomes made on this device are saved.
const SAVED_DIRECTORY: String = "user://biomes"
const EXTENSION: String = "json"
## The biome a level shows when it names none, or one that is not there.
const DEFAULT: StringName = &"rose_terrace"

var _directories: PackedStringArray


## A library of the biomes in [param directories], later ones first when two share an id. The
## last one is where [method save] writes.
func _init(
	directories: PackedStringArray = PackedStringArray([SHIPPED_DIRECTORY, SAVED_DIRECTORY])
) -> void:
	_directories = directories


## The ids of every biome, in alphabetical order.
func ids() -> Array[StringName]:
	var found: Array[StringName] = []
	for directory: String in _directories:
		# The folder of saved biomes is not there until one is saved.
		if not DirAccess.dir_exists_absolute(directory):
			continue
		for file: String in DirAccess.get_files_at(directory):
			var id: String = file.get_basename()
			var is_new: bool = not found.has(StringName(id))
			if file.get_extension() == EXTENSION and StorageId.is_valid(id) and is_new:
				found.append(StringName(id))
	found.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	return found


## The file of the biome [param id], or an empty path when there is none.
func path_of(id: StringName) -> String:
	if not StorageId.is_valid(id):
		return ""
	for index: int in range(_directories.size() - 1, -1, -1):
		var path: String = _directories[index].path_join("%s.%s" % [id, EXTENSION])
		if FileAccess.file_exists(path):
			return path
	return ""


## Reads the biome [param id].
func read(id: StringName) -> Parsed:
	return BiomeConfig.store.load_from(path_of(id))


## Saves [param biome] as [param id] on this device.
func save(id: StringName, biome: BiomeConfig) -> Error:
	if not StorageId.is_valid(id) or _directories.is_empty():
		return ERR_INVALID_PARAMETER
	var directory: String = _directories[_directories.size() - 1]
	return BiomeConfig.store.save_to(biome, directory.path_join("%s.%s" % [id, EXTENSION]))
