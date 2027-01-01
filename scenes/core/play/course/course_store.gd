class_name CourseStore
extends TextStore
## Course files on the disk: [Course] keeps one as its store. What a course file says is
## [CourseFormat]'s business. CRS-04.

## The largest file that is read, in bytes: far more than a course needs.
const MAX_FILE_BYTES: int = 1 << 20


func _init() -> void:
	super(CourseFormat.new(), MAX_FILE_BYTES)
