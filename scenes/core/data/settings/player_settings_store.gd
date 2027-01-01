class_name PlayerSettingsStore
extends TextStore
## The settings of a player on the disk: [PlayerSettings] keeps one as its store. What a file says
## is [PlayerSettingsFormat]'s business. SAVE-04, ARC-42.

## The largest file that is read, in bytes: far more than the settings need.
const MAX_FILE_BYTES: int = 1 << 12


func _init() -> void:
	super(PlayerSettingsFormat.new(), MAX_FILE_BYTES)
