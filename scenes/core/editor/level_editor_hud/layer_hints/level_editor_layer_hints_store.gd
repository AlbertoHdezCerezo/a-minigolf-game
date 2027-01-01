class_name LevelEditorLayerHintsStore
extends TextStore
## The hints of the layers on the disk: [LevelEditorLayerHints] keeps one as its store. What a
## file says is [LevelEditorLayerHintsFormat]'s business. EDIT-05.

## The largest file that is read, in bytes: far more than the hints need.
const MAX_FILE_BYTES: int = 1 << 10


func _init() -> void:
	super(LevelEditorLayerHintsFormat.new(), MAX_FILE_BYTES)
