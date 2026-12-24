class_name LevelStore
extends RefCounted
## Level files on the disk: loads one and saves one. What a level file says is [LevelFile]'s
## business; this only reads and writes its text.
##
## [codeblock]
## var file: LevelFile = LevelStore.load_level("res://resources/core/levels/first_tiles.json")
## if file.level == null:
##     push_error(file.error)
## [/codeblock]

## The largest file that is read, in bytes: a level of the most tiles is well under it.
const MAX_FILE_BYTES: int = 1 << 20


## Reads the level saved at [param path]. The result holds the level, or the reason it was
## refused: no file, a file too large, or a text that is not a level.
static func load_level(path: String) -> LevelFile:
	if not FileAccess.file_exists(path):
		return _refused("There is no level file at %s." % path)
	var source: FileAccess = FileAccess.open(path, FileAccess.READ)
	if source == null or source.get_length() > MAX_FILE_BYTES:
		return _refused("The level file at %s cannot be read, or is too large." % path)
	return LevelFile.parse(source.get_as_text())


## Saves [param level] at [param path], making its folder if needed. A level that could not
## be read back (too many tiles, a cell too far out) is not saved: ERR_INVALID_DATA. The file
## is written beside the old one and then takes its place, so a failed save loses nothing.
static func save_level(level: LevelData, path: String) -> Error:
	var text: String = LevelFile.to_text(level)
	if LevelFile.parse(text).level == null:
		return ERR_INVALID_DATA
	var error: Error = DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if error != OK:
		return error
	var draft: String = path + ".tmp"
	var file: FileAccess = FileAccess.open(draft, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(text)
	error = file.get_error()
	file.close()
	if error != OK:
		return error
	error = DirAccess.rename_absolute(draft, path)
	if error != OK:
		DirAccess.remove_absolute(draft)
	return error


static func _refused(reason: String) -> LevelFile:
	var file := LevelFile.new()
	file.error = reason
	return file
