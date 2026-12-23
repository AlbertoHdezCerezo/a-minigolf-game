class_name LevelStore
extends RefCounted
## Where the editor keeps levels: one file per level, named after the level, in a folder of
## the person's own. The levels the game ships with are in the project and are never
## written to: saving one of them makes the person's own copy.

## The folder the game's own levels ship in.
const SHIPPED_DIRECTORY: String = "res://resources/core/levels"
## The folder the editor saves levels in.
const SAVED_DIRECTORY: String = "user://levels"
const EXTENSION: String = "json"
## The file name of a level that has no name yet.
const UNTITLED: String = "untitled"
const MAX_FILE_NAME_LENGTH: int = 64

var _saved_directory: String


func _init(saved_directory: String = SAVED_DIRECTORY) -> void:
	_saved_directory = saved_directory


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


## Saves [param level] in its file, whether or not it can be played yet.
func save(level: LevelData) -> Error:
	return LevelFile.write(level, path_of(level.name))
