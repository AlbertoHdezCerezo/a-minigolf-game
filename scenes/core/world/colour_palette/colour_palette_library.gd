class_name ColourPaletteLibrary
extends RefCounted
## The palettes there are to pick from: the ones saved on this device, each a file of its
## own, and the colours of the biomes that ship with the game, read from the biome files so
## they are kept once. A palette is known by its id, a [StorageId]: the name of its file, or
## of the biome it is the colours of. Only a saved one can be changed or deleted; one with
## the id of a game's takes its place. EDIT-13.

## Where palettes made on this device are saved.
const SAVED_DIRECTORY: String = "user://palettes"
const EXTENSION: String = "json"
## The id of a palette whose name has nothing an id can keep.
const PLAIN_ID: String = "palette"

var _directory: String
var _biomes: BiomeLibrary


## A library of the palettes saved in [param directory] and of the colours of the biomes
## of [param biomes]: the game's own, unless it is given others.
func _init(directory: String = SAVED_DIRECTORY, biomes: BiomeLibrary = null) -> void:
	_directory = directory
	_biomes = biomes
	if _biomes == null:
		_biomes = BiomeLibrary.new(PackedStringArray([BiomeLibrary.SHIPPED_DIRECTORY]))


## The ids of every palette, in alphabetical order.
func ids() -> Array[StringName]:
	var found: Array[StringName] = _biomes.ids()
	# The folder of saved palettes is not there until one is saved.
	if DirAccess.dir_exists_absolute(_directory):
		for file: String in DirAccess.get_files_at(_directory):
			var id: String = file.get_basename()
			var is_new: bool = not found.has(StringName(id))
			if file.get_extension() == EXTENSION and StorageId.is_valid(id) and is_new:
				found.append(StringName(id))
	found.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	return found


## Whether the palette [param id] is one saved on this device.
func is_saved(id: StringName) -> bool:
	return StorageId.is_valid(id) and FileAccess.file_exists(_path_of(id))


## Reads the palette [param id].
func read(id: StringName) -> Parsed:
	if is_saved(id):
		return ColourPalette.store.load_from(_path_of(id))
	var biome: Parsed = _biomes.read(id)
	if biome.value == null:
		return biome
	var config: BiomeConfig = biome.value
	return Parsed.of(ColourPalette.of(config))


## Saves [param palette] as [param id] on this device.
func save(id: StringName, palette: ColourPalette) -> Error:
	if not StorageId.is_valid(id):
		return ERR_INVALID_PARAMETER
	return ColourPalette.store.save_to(palette, _path_of(id))


## Deletes the saved palette [param id]. One of the game's stays: ERR_DOES_NOT_EXIST.
func delete(id: StringName) -> Error:
	if not is_saved(id):
		return ERR_DOES_NOT_EXIST
	return DirAccess.remove_absolute(_path_of(id))


## Returns an id no palette has, nor any of [param taken], made from [param name].
func free_id(name: String, taken: Array[StringName] = []) -> StringName:
	var plain: String = ""
	for letter: String in name.to_lower():
		plain += letter if StorageId.is_valid(letter) else "_"
	plain = plain.lstrip("_").rstrip("_")
	if plain.is_empty():
		plain = PLAIN_ID
	var used: Array[StringName] = ids()
	used.append_array(taken)
	var number: int = 1
	while true:
		var ending: String = "" if number == 1 else "_%d" % number
		var id: String = plain.left(StorageId.MAX_LENGTH - ending.length()) + ending
		if StringName(id) not in used:
			return StringName(id)
		number += 1
	return &""


func _path_of(id: StringName) -> String:
	return _directory.path_join("%s.%s" % [id, EXTENSION])
