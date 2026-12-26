class_name LevelStore
extends FileStore
## Level files on the disk: [LevelData] keeps one as its store. What a level file says is
## [LevelFormat]'s business.
##
## [codeblock]
## var parsed: Parsed = LevelData.store.load_from("res://resources/core/levels/first_tiles.json")
## if parsed.value == null:
##     push_error(parsed.error)
## [/codeblock]

## The largest file that is read, in bytes: a level of the most tiles is well under it.
const MAX_FILE_BYTES: int = 1 << 20


func _init() -> void:
	super(LevelFormat.new(), MAX_FILE_BYTES)
