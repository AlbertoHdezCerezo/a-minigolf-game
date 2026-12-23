class_name BiomeLibrary
extends RefCounted
## The biomes the game can show: the files that ship with the game and the ones saved on this
## device. A biome is known by its id, the name of its file without the extension. A saved
## biome with the id of a shipped one takes its place.

## Where the biomes that ship with the game are.
const SHIPPED_DIRECTORY: String = "res://resources/core/biomes"
## Where biomes made on this device are saved.
const SAVED_DIRECTORY: String = "user://biomes"
const EXTENSION: String = "json"
## The biome a level shows when it names none, or one that is not there.
const DEFAULT: StringName = &"rose_terrace"
const MAX_ID_LENGTH: int = 64

const _ID_PATTERN: String = "^[a-z0-9_]+\\z"

static var _id_format: RegEx = RegEx.create_from_string(_ID_PATTERN)

var _directories: PackedStringArray


## A library of the biomes in [param directories], later ones first when two share an id. The
## last one is where [method save] writes.
func _init(
	directories: PackedStringArray = PackedStringArray([SHIPPED_DIRECTORY, SAVED_DIRECTORY])
) -> void:
	_directories = directories


## Whether [param text] can be the id of a biome: lower-case letters, digits and underscores.
static func is_id(text: String) -> bool:
	return text.length() <= MAX_ID_LENGTH and _id_format.search(text) != null


## The ids of every biome, in alphabetical order.
func ids() -> Array[StringName]:
	var found: Array[StringName] = []
	for directory: String in _directories:
		# The folder of saved biomes is not there until one is saved.
		if not DirAccess.dir_exists_absolute(directory):
			continue
		for file: String in DirAccess.get_files_at(directory):
			var id: String = file.get_basename()
			if file.get_extension() == EXTENSION and is_id(id) and not found.has(StringName(id)):
				found.append(StringName(id))
	found.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	return found


## The file of the biome [param id], or an empty path when there is none.
func path_of(id: StringName) -> String:
	if not is_id(id):
		return ""
	for index: int in range(_directories.size() - 1, -1, -1):
		var path: String = _directories[index].path_join("%s.%s" % [id, EXTENSION])
		if FileAccess.file_exists(path):
			return path
	return ""


## Whether the biome [param id] is one saved on this device, which can be changed and
## deleted, and not one the game ships with.
func is_saved(id: StringName) -> bool:
	var path: String = path_of(id)
	return not path.is_empty() and path.get_base_dir() == _saved_directory()


## The name of the biome [param id] for a person to read: the one in its file, or its id
## in words when the file has none or cannot be read.
func name_of(id: StringName) -> String:
	var file: BiomeFile = read(id)
	if file.biome != null and not file.biome.resource_name.is_empty():
		return file.biome.resource_name
	return String(id).capitalize()


## An id no biome has yet, starting from [param wanted]: "custom", "custom_2"...
func free_id(wanted: StringName) -> StringName:
	var candidate: String = wanted
	var number: int = 1
	while not path_of(candidate).is_empty():
		number += 1
		candidate = "%s_%d" % [wanted, number]
	return StringName(candidate)


## Deletes the file of the biome [param id]. Only a biome saved on this device can be
## deleted: ERR_UNAUTHORIZED for any other.
func delete(id: StringName) -> Error:
	if not is_saved(id):
		return ERR_UNAUTHORIZED
	return DirAccess.remove_absolute(path_of(id))


## Reads the biome [param id].
func read(id: StringName) -> BiomeFile:
	return BiomeFile.read(path_of(id))


## Saves [param biome] as [param id] on this device.
func save(id: StringName, biome: BiomeConfig) -> Error:
	if not is_id(id) or _directories.is_empty():
		return ERR_INVALID_PARAMETER
	return BiomeFile.write(biome, _saved_directory().path_join("%s.%s" % [id, EXTENSION]))


func _saved_directory() -> String:
	return _directories[_directories.size() - 1] if not _directories.is_empty() else ""
