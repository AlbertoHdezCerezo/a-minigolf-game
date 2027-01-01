class_name CourseProgressStore
extends FileStore
## The progress of courses on the disk: [CourseProgress] keeps one as its store. What a file says
## is [CourseProgressFormat]'s business. SAVE-03, ARC-32.

## The largest file that is read, in bytes: one of the most levels is well under it.
const MAX_FILE_BYTES: int = 1 << 20


func _init() -> void:
	super(CourseProgressFormat.new(), MAX_FILE_BYTES)
