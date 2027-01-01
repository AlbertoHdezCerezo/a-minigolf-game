class_name LevelPictureLibrary
extends FileLibrary
## The pictures of the levels: given a level, returns its picture, an image file that is in memory
## only while somebody shows it. Its id is the level's and a fingerprint of all that decides how
## the level looks, so the one of a level that changed is not found any more. A missing one is there
## empty, and fills in place once a [LevelPictureDrawer] has drawn it. FRONT-07, ARC-35.
##
## [codeblock]
## photo.picture = level_picture_library.picture_of(level)
## [/codeblock]

## Where the pictures that ship with the game are.
const SHIPPED_DIRECTORY: String = "res://resources/core/level_pictures"
## Where the ones drawn on this device are.
const SAVED_DIRECTORY: String = "user://level_pictures"
## How many letters of its hash a fingerprint is.
const _FINGERPRINT_LENGTH: int = 6

## Where the biomes are.
var biomes := BiomeLibrary.new()
## Where the holes are: a level is the same for everybody, so it has the one that ships with the
## game (LVL-06).
var holes := HoleLibrary.new(PackedStringArray([HoleLibrary.SHIPPED_DIRECTORY]))
## Whether the game runs from its project, and not exported: new pictures ship with the game.
var is_in_project: bool = OS.has_feature("editor")

var _images := ImageStore.new()
var _shipped_directory: String
## The missing ones, the one asked for last at the end.
var _missing: Array[Missing] = []


## A library of the pictures in [param shipped] and [param saved].
func _init(shipped: String = SHIPPED_DIRECTORY, saved: String = SAVED_DIRECTORY) -> void:
	super(_images, PackedStringArray([shipped, saved]))
	_shipped_directory = shipped


## Returns the picture of [param level], as the player first sees it: empty until it is drawn when
## it is missing, or null when its hole cannot be read.
func picture_of(level: Level) -> Texture2D:
	var id: StringName = id_of(level)
	if id.is_empty():
		push_warning("LevelPictureLibrary: '%s' has no hole to draw." % level.id)
		return null
	# The one that ships comes first: it takes less memory, and may have been made again.
	var path: String = _path_in(_shipped_directory, id)
	if not _images.has_file(path):
		path = path_of(id)
	if not path.is_empty():
		var parsed: Parsed = _images.load_from(path)
		if parsed.value != null:
			return parsed.value
		push_warning("LevelPictureLibrary: %s" % parsed.error)
	return _ask_for(level, id)


## Takes the missing picture to draw next, or returns null when there is none. The one asked for
## last comes first.
func take_missing() -> Missing:
	while not _missing.is_empty():
		var next: Missing = _missing.pop_back()
		# If its hole or its biome changed while it waited, the level has a new one to be asked for.
		if id_of(next.level) == next.id:
			return next
	return null


## Keeps [param image] as the picture of [param level], and deletes the outdated ones it had in the
## same folder. In the project it ships with the game, unless it shows a biome of this device alone.
func add_picture(level: Level, image: Image) -> Error:
	var id: StringName = id_of(level)
	var is_to_ship: bool = is_in_project and not biomes.is_saved(biome_of(level))
	var directory: String = _shipped_directory if is_to_ship else _saved_directory()
	var error: Error
	if is_to_ship:
		error = _images.save_to_import(image, _path_in(directory, id))
	else:
		error = save(id, image)
	if error == OK:
		_delete_outdated(directory, level, id)
	return error


## Returns the id of the picture of [param level] as the level looks now, whether it is there or
## not, or an empty one when its hole or its biome cannot be read.
func id_of(level: Level) -> StringName:
	var hole_mark: String = FileAccess.get_md5(holes.path_of(level.hole))
	var biome_mark: String = FileAccess.get_md5(biomes.path_of(biome_of(level)))
	if hole_mark.is_empty() or biome_mark.is_empty():
		return &""
	var parts: Dictionary = {}
	if level.environment != null:
		for name: StringName in LevelEnvironmentConfig.PARTS:
			var part: EditableConfig = level.environment.get(name)
			if part != null:
				parts[name] = ConfigValues.of(part)
	var look: String = JSON.stringify([hole_mark, biome_mark, parts])
	return StringName(_start_of_ids(level) + look.md5_text().left(_FINGERPRINT_LENGTH))


## Returns the id of the biome [param level] is played in: its own, or its hole's, or the default
## one when there is none.
func biome_of(level: Level) -> StringName:
	var id: StringName = level.biome
	if id.is_empty():
		var hole: HoleData = holes.read(level.hole).value
		id = hole.biome if hole != null else &""
	return id if biomes.has(id) else BiomeLibrary.DEFAULT


func _ask_for(level: Level, id: StringName) -> Texture2D:
	var asked: Missing
	for missing: Missing in _missing:
		if missing.id == id:
			asked = missing
	if asked == null:
		asked = Missing.new(level, id)
	_missing.erase(asked)
	_missing.append(asked)
	return asked.picture


func _delete_outdated(directory: String, level: Level, id: StringName) -> void:
	var start: String = _start_of_ids(level)
	for file: String in _images.files_in(directory):
		var other: String = file.get_basename()
		# Of another level that starts the same, the id is longer.
		var is_of_level: bool = (
			other.begins_with(start) and other.length() == start.length() + _FINGERPRINT_LENGTH
		)
		if is_of_level and other != String(id):
			_images.delete_file(directory.path_join(file))


## What comes before the fingerprint: the id of the level, or its start and a hash of it when there
## is no room for all of it.
func _start_of_ids(level: Level) -> String:
	var id: String = level.id
	var room: int = StorageId.MAX_LENGTH - _FINGERPRINT_LENGTH - 1
	if id.length() > room:
		var mark: String = "_" + id.md5_text().left(_FINGERPRINT_LENGTH)
		id = id.left(room - mark.length()) + mark
	return id + "_"


## A picture to draw: of which level, the id it will have, and the texture it fills.
class Missing:
	extends RefCounted

	var level: Level
	var id: StringName
	var picture := ImageTexture.new()

	func _init(of_level: Level, picture_id: StringName) -> void:
		level = of_level
		id = picture_id
