class_name LevelStore
extends RefCounted
## Where the editor keeps levels: one file per level, named after the level, in a folder of
## the person's own. The levels the game ships with are in the project and are never
## written to or deleted: saving one of them makes the person's own copy, which is then the
## one listed.

## The folder the game's own levels ship in.
const SHIPPED_DIRECTORY: String = "res://resources/core/levels"
## The folder the editor saves levels in.
const SAVED_DIRECTORY: String = "user://levels"
const EXTENSION: String = "json"
## The file name of a level that has no name yet.
const UNTITLED: String = "untitled"
const MAX_FILE_NAME_LENGTH: int = 64

## The name a new level starts with.
const NEW_NAME: String = "New level"
## What a copy's name ends with.
const COPY_ENDING: String = " copy"
## How many numbers are tried for a free name: "Bridge 2", "Bridge 3"...
const MAX_NUMBERED: int = 999

var _saved_directory: String
var _shipped_directory: String


func _init(
	saved_directory: String = SAVED_DIRECTORY, shipped_directory: String = SHIPPED_DIRECTORY
) -> void:
	_saved_directory = saved_directory
	_shipped_directory = shipped_directory


## The name of the file of a level called [param level_name], without its extension: lower
## case, its letters and digits kept, everything else one underscore.
static func file_name_of(level_name: String) -> String:
	var file_name: String = ""
	for character: String in level_name.strip_edges().to_lower():
		var is_kept: bool = (
			(character >= "a" and character <= "z") or (character >= "0" and character <= "9")
		)
		if is_kept:
			file_name += character
		elif not file_name.ends_with("_"):
			file_name += "_"
	file_name = file_name.trim_prefix("_").trim_suffix("_").left(MAX_FILE_NAME_LENGTH)
	return file_name if not file_name.is_empty() else UNTITLED


## The file a level called [param level_name] is saved in.
func path_of(level_name: String) -> String:
	return "%s/%s.%s" % [_saved_directory, file_name_of(level_name), EXTENSION]


## Why a save failed, in words for the person.
static func reason_of(error: Error) -> String:
	match error:
		ERR_ALREADY_EXISTS:
			return "another level has this name"
		ERR_INVALID_DATA:
			return "the level is too large for a level file"
		_:
			return error_string(error)


## Saves [param level] in the file named after it, whether or not it can be played yet.
## [param own_path] is the file the level was opened from. The file of another level is
## never written over: ERR_ALREADY_EXISTS when the name leads to one.
func save(level: LevelData, own_path: String = "") -> Error:
	var path: String = path_of(level.name)
	if path != own_path and FileAccess.file_exists(path):
		return ERR_ALREADY_EXISTS
	return LevelFile.write(level, path)


## The person's own copy of the level in the file at [param path], when they saved one, or
## [param path] itself.
func own_copy_of(path: String) -> String:
	var own: String = _saved_directory.path_join(path.get_file())
	return own if FileAccess.file_exists(own) else path


## Every level there is, the person's own first, each group by name. A file that is not a
## level is left out.
func list() -> Array[Entry]:
	var entries: Array[Entry] = []
	var seen: Dictionary[String, bool] = {}
	for directory: String in [_saved_directory, _shipped_directory]:
		if not DirAccess.dir_exists_absolute(directory):
			continue
		var found: Array[Entry] = []
		for file: String in DirAccess.get_files_at(directory):
			if file.get_extension() != EXTENSION or seen.has(file):
				continue
			var path: String = directory.path_join(file)
			var read: LevelFile = LevelFile.read(path)
			if read.level == null:
				continue
			seen[file] = true
			var entry := Entry.new()
			entry.path = path
			entry.level = read.level
			entry.is_shipped = directory == _shipped_directory
			entry.saved_at = FileAccess.get_modified_time(path)
			found.append(entry)
		found.sort_custom(_is_named_before)
		entries.append_array(found)
	return entries


## A name no level and no file has yet, starting from [param wanted]: "Bridge",
## "Bridge 2"... [param ending] stays at the end of the name, before the number.
func free_name(wanted: String = NEW_NAME, ending: String = "") -> String:
	var taken: Dictionary[String, bool] = {}
	for entry: Entry in list():
		taken[file_name_of(entry.level.name)] = true
	var candidate: String = _fitted(wanted, ending)
	for number: int in range(2, MAX_NUMBERED + 2):
		var is_free: bool = (
			not taken.has(file_name_of(candidate))
			and not FileAccess.file_exists(path_of(candidate))
		)
		if is_free:
			break
		candidate = _fitted(wanted, "%s %d" % [ending, number])
	return candidate


## Saves a copy of the level in the file at [param path] under a name of its own. Returns
## the copy, or null when the file is not a level or the copy could not be saved.
func duplicate(path: String) -> LevelData:
	var read: LevelFile = LevelFile.read(path)
	if read.level == null:
		return null
	read.level.name = free_name(read.level.name, COPY_ENDING)
	return read.level if save(read.level) == OK else null


## Deletes the level file at [param path]. Only the person's own levels can be deleted:
## ERR_UNAUTHORIZED for any other file.
func delete(path: String) -> Error:
	var is_own: bool = (
		path.get_base_dir() == _saved_directory
		and path.get_extension() == EXTENSION
		and not path.get_file().contains("..")
	)
	if not is_own:
		return ERR_UNAUTHORIZED
	return DirAccess.remove_absolute(path)


## [param text] with [param ending] after it, as long as a level's name can be: a long
## text gives up its end, so the ending always fits.
static func _fitted(text: String, ending: String) -> String:
	return text.left(LevelFile.MAX_NAME_LENGTH - ending.length()).strip_edges() + ending


func _is_named_before(a: Entry, b: Entry) -> bool:
	return a.level.name.naturalnocasecmp_to(b.level.name) < 0


## One level of the store.
class Entry:
	extends RefCounted
	## The file the level is in.
	var path: String
	## The level as read from its file.
	var level: LevelData
	## Whether the level ships with the game: it cannot be deleted.
	var is_shipped: bool
	## When the file was last written, in seconds since 1970.
	var saved_at: int
