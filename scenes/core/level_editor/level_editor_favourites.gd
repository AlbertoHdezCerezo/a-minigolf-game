class_name LevelEditorFavourites
extends RefCounted
## The tiles the person marked with a star in the pencil's picker. They are the person's
## own, not the level's: they are kept in one small file between sessions, read the first
## time they are asked for and written each time one changes.
##
## [codeblock]
## var favourites := LevelEditorFavourites.new()
## favourites.toggle(&"ramp_1")
## favourites.has(&"ramp_1")  # true, and still true the next time the editor opens
## [/codeblock]

## The file the favourites are kept in.
const PATH: String = "user://level_editor/favourite_tiles.json"
## The favourites of a person who has not picked any yet: the tiles every hole needs.
const STARTING: Array[StringName] = [&"floor", &"tee", &"cup", &"ramp_1"]

## The most the file may hold: more is not a file the editor wrote.
const MAX_BYTES: int = 65536
const MAX_TILES: int = 512

## The version of the file's format: a file without one is of the first.
const VERSION: int = 1

const _VERSION: String = "version"
const _TILES: String = "tiles"

var _path: String
var _ids: Dictionary[StringName, bool] = {}
var _is_read: bool = false


func _init(path: String = PATH) -> void:
	_path = path


## Whether the tile called [param id] is a favourite.
func has(id: StringName) -> bool:
	_read()
	return _ids.has(id)


## The favourites among [param tiles], in their order.
func among(tiles: Array[CourseTile]) -> Array[CourseTile]:
	_read()
	var found: Array[CourseTile] = []
	for tile: CourseTile in tiles:
		if _ids.has(tile.id):
			found.append(tile)
	return found


## Makes the tile called [param id] a favourite, or no longer one, and keeps it. Returns
## what stopped the file being written, or OK.
func toggle(id: StringName) -> Error:
	_read()
	if _ids.has(id):
		_ids.erase(id)
	else:
		_ids[id] = true
	return _write()


func _read() -> void:
	if _is_read:
		return
	_is_read = true
	var names: Variant = null
	if FileAccess.file_exists(_path) and _size_of(_path) <= MAX_BYTES:
		var json := JSON.new()
		if json.parse(FileAccess.get_file_as_string(_path)) == OK and json.data is Dictionary:
			var data: Dictionary = json.data
			# A file of a later format is not read as this one.
			var version: Variant = data.get(_VERSION, float(VERSION))
			if (version is float or version is int) and version == VERSION:
				names = data.get(_TILES)
	if names is Array:
		var listed: Array = names
		for tile_name: Variant in listed.slice(0, MAX_TILES):
			if tile_name is String:
				var id: String = tile_name
				if LevelFile.is_id(id):
					_ids[StringName(id)] = true
	else:
		# No file yet, or one that is not ours: start from the tiles every hole needs.
		for id: StringName in STARTING:
			_ids[id] = true


func _size_of(path: String) -> int:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	return file.get_length() if file != null else 0


func _write() -> Error:
	var names: Array[String] = []
	for id: StringName in _ids:
		names.append(String(id))
	names.sort()
	return TextFile.write(_path, JSON.stringify({_VERSION: VERSION, _TILES: names}, "\t") + "\n")
