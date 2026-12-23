extends SceneTree
## Runs level commands without a window, for tools/level.sh: one command a line from the
## file named after "--". It prints each command with its reply, and ends with 1 when a
## command failed or the file could not be read.

const TILESET: String = "res://resources/core/tilesets/course_tiles.tres"


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() != 1:
		printerr("Give one file of level commands.")
		quit(1)
		return
	quit(run_file(args[0]))


## Runs the commands in the file at [param path], printing each with its reply. Returns 0
## when every command was done, 1 otherwise.
static func run_file(path: String) -> int:
	if not FileAccess.file_exists(path):
		printerr("There is no file at %s." % path)
		return 1
	var tileset: CourseTileset = load(TILESET)
	var commands := LevelCommandLine.new(LevelEditorSession.new(tileset))
	var lines: PackedStringArray = FileAccess.get_file_as_string(path).split("\n")
	var failed: int = 0
	for shown: String in commands.run_all(lines):
		print(shown)
		if LevelCommandLine.is_error(shown):
			failed += 1
	return 1 if failed > 0 else 0
