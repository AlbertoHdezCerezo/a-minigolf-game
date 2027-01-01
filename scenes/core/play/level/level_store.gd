class_name LevelStore
extends TextStore
## Level files on the disk: [Level] keeps one as its store. What a level file says is
## [LevelFormat]'s business. LVL-07.

## The largest file that is read, in bytes: far more than a level needs.
const MAX_FILE_BYTES: int = 1 << 16


func _init() -> void:
	super(LevelFormat.new(), MAX_FILE_BYTES)
