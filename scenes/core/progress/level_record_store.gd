class_name LevelRecordStore
extends FileStore
## The records of levels on the disk: [LevelRecord] keeps one as its store. What a file says is
## [LevelRecordFormat]'s business. SAVE-03, ARC-32.

## The largest file that is read, in bytes: far more than a record needs.
const MAX_FILE_BYTES: int = 1 << 12


func _init() -> void:
	super(LevelRecordFormat.new(), MAX_FILE_BYTES)
