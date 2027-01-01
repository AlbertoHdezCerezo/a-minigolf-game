class_name LevelPictureStore
extends RefCounted
## The image files of the pictures of levels. Each is named after its level and a fingerprint of
## all that decides how the level looks, so one of a level that changed is not found any more, and
## is deleted when the new one is saved. The pictures of the levels that ship are in the project.
## An exported game cannot write there, so it saves on the device. It is no FileStore, which is for
## texts. FRONT-07, ARC-35.

## Where the pictures that ship with the game are.
const SHIPPED_DIRECTORY: String = "res://resources/core/level_pictures"
## Where the ones an exported game had to draw are.
const SAVED_DIRECTORY: String = "user://level_pictures"
const EXTENSION: String = "png"
## What Godot calls the file that says how it imports another.
const _IMPORT_EXTENSION: String = "import"
## How many letters of its hash a fingerprint is.
const _FINGERPRINT_LENGTH: int = 6
## How a picture is imported: compressed for the GPU in high quality, which is BPTC on computers
## and ASTC on phones. The settings left out are Godot's own.
const _IMPORT_SETTINGS: Dictionary[String, Variant] = {
	"compress/mode": 2,
	"compress/high_quality": true,
	"detect_3d/compress_to": 0,
}
## What Godot calls the two compressions.
const _COMPRESSIONS: Array[String] = ["bptc", "astc"]

## Where the biomes are.
var biomes := BiomeLibrary.new()
## Where the holes are: a level is the same for everybody, so it has the one that ships with the
## game (LVL-06).
var holes := HoleLibrary.new(PackedStringArray([HoleLibrary.SHIPPED_DIRECTORY]))
## Whether the game runs from its project, and not exported: new pictures are saved there.
var is_in_project: bool = OS.has_feature("editor")

var _shipped_directory: String
var _saved_directory: String


func _init(shipped: String = SHIPPED_DIRECTORY, saved: String = SAVED_DIRECTORY) -> void:
	_shipped_directory = shipped
	_saved_directory = saved


## Returns what the picture of [param level] is called as the level looks now, whether it is there
## or not, or an empty text when its hole or its biome cannot be read.
func name_of(level: Level) -> String:
	var hole_mark: String = FileAccess.get_md5(holes.path_of(level.hole))
	var biome_mark: String = FileAccess.get_md5(biomes.path_of(biome_of(level)))
	if hole_mark.is_empty() or biome_mark.is_empty():
		return ""
	var parts: Dictionary = {}
	if level.environment != null:
		for name: StringName in LevelEnvironmentConfig.PARTS:
			var part: EditableConfig = level.environment.get(name)
			if part != null:
				parts[name] = ConfigValues.of(part)
	var look: String = JSON.stringify([hole_mark, biome_mark, parts])
	return "%s.%s.%s" % [level.id, look.md5_text().left(_FINGERPRINT_LENGTH), EXTENSION]


## Returns the id of the biome [param level] is played in: its own, or its hole's, or the default
## one when there is none.
func biome_of(level: Level) -> StringName:
	var id: StringName = level.biome
	if id.is_empty():
		var hole: HoleData = holes.read(level.hole).value
		id = hole.biome if hole != null else &""
	return id if biomes.has(id) else BiomeLibrary.DEFAULT


## Returns the picture called [param name], or null when there is none. Godot keeps it for as long
## as somebody has it.
func read(name: String) -> Texture2D:
	for directory: String in [_shipped_directory, _saved_directory]:
		var path: String = directory.path_join(name)
		if ResourceLoader.has_cached(path):
			return ResourceLoader.get_cached_ref(path)
		var has_image: bool = FileAccess.file_exists(path)
		var is_imported: bool = directory == _shipped_directory and _is_imported(path)
		if is_imported and (_shows_compressed() or not has_image):
			return load(path)
		if has_image:
			return _read_image(path)
	return null


## Saves [param image] as the picture of [param level] called [param name], and deletes the ones
## the level had before in the same folder.
func save(image: Image, level: Level, name: String) -> Error:
	# One under a biome of this device alone is no picture of the game's.
	var is_shipped: bool = is_in_project and not biomes.is_saved(biome_of(level))
	var directory: String = _shipped_directory if is_shipped else _saved_directory
	var error: Error = DirAccess.make_dir_recursive_absolute(directory)
	if error == OK:
		error = image.save_png(directory.path_join(name))
	if error == OK and is_shipped:
		error = _save_import_settings(directory.path_join(name))
	if error == OK:
		_delete_outdated(directory, level, name)
	return error


## One just drawn in the project only has its settings: Godot says it is there, and cannot load it.
func _is_imported(path: String) -> bool:
	var settings := ConfigFile.new()
	return (
		settings.load("%s.%s" % [path, _IMPORT_EXTENSION]) == OK
		and settings.has_section_key("remap", "type")
		and ResourceLoader.exists(path)
	)


## Whether the GPU takes an imported picture as it is. On a Mac the Compatibility renderer knows
## neither compression: Godot would unpack it, with a warning each time, to what the image is.
func _shows_compressed() -> bool:
	return _COMPRESSIONS.any(RenderingServer.has_os_feature)


## One just drawn in the project is not imported yet, and one saved on the device never is.
func _read_image(path: String) -> Texture2D:
	var image := Image.new()
	if image.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) != OK:
		push_warning("LevelPictureStore: %s is not a picture." % path)
		return null
	var picture := ImageTexture.create_from_image(image)
	picture.take_over_path(path)
	return picture


## Godot imports the picture with these settings the next time the project is opened.
func _save_import_settings(path: String) -> Error:
	var settings := ConfigFile.new()
	settings.set_value("remap", "importer", "texture")
	for setting: String in _IMPORT_SETTINGS:
		settings.set_value("params", setting, _IMPORT_SETTINGS[setting])
	return settings.save("%s.%s" % [path, _IMPORT_EXTENSION])


func _delete_outdated(directory: String, level: Level, name: String) -> void:
	for file: String in DirAccess.get_files_at(directory):
		if file.begins_with("%s." % level.id) and not file.begins_with(name):
			DirAccess.remove_absolute(directory.path_join(file))
