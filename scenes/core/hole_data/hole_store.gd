class_name HoleStore
extends FileStore
## Hole files on the disk: [HoleData] keeps one as its store. What a hole file says is
## [HoleFormat]'s business.
##
## [codeblock]
## var parsed: Parsed = HoleData.store.load_from("res://resources/core/levels/tower_stair.json")
## if parsed.value == null:
##     push_error(parsed.error)
## [/codeblock]

## The largest file that is read, in bytes: a hole of the most tiles is well under it.
const MAX_FILE_BYTES: int = 1 << 20


func _init() -> void:
	super(HoleFormat.new(), MAX_FILE_BYTES)
