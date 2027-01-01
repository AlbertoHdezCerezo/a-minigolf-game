class_name SkyShapeStore
extends TextStore
## Sky design files on the disk: [SkyShapeConfig] keeps one as its store. What such a file
## says is [SkyShapeFormat]'s business.
## EDIT-13.

## The largest file that is read, in bytes: a real one is a hundredth of it.
const MAX_FILE_BYTES: int = 1 << 16


func _init() -> void:
	super(SkyShapeFormat.new(), MAX_FILE_BYTES)
