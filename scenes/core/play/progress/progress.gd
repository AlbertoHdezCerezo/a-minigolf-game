class_name Progress
extends RefCounted
## What the game remembers on the device: how the run of each course goes, and the record of each
## level. It is told what happened, asks the course what follows, and saves it at once, one file
## for each. A file that cannot be read counts as no progress; it is set aside before a new one
## takes its place. SAVE-01, SAVE-02, SAVE-03, MODE-04, ARC-32.
##
## [codeblock]
## var progress := Progress.new()
## var reached: LevelProgress = progress.of_course(&"journey").current
## var record: LevelRecord = progress.of_level(&"tower_stair")
## [/codeblock]

## Where the player's progress is.
const SAVED_DIRECTORY: String = "user://progress"

const _COURSES: String = "courses"
const _LEVELS: String = "levels"

var _course_files: FileLibrary
var _level_files: FileLibrary
## What was read or changed so far, by id, so a save that fails loses nothing until the game closes.
var _courses: Dictionary[StringName, CourseProgress] = {}
var _records: Dictionary[StringName, LevelRecord] = {}
## The paths of the files that could not be read, to set aside before they are written over.
var _refused: Dictionary[String, bool] = {}


## The progress saved in [param directory].
func _init(directory: String = SAVED_DIRECTORY) -> void:
	_course_files = FileLibrary.new(
		CourseProgress.store, PackedStringArray([directory.path_join(_COURSES)])
	)
	_level_files = FileLibrary.new(
		LevelRecord.store, PackedStringArray([directory.path_join(_LEVELS)])
	)


## Returns how the run of the course [param id] goes: one with no levels before the first.
func of_course(id: StringName) -> CourseProgress:
	if not _courses.has(id):
		var saved: Variant = _read(_course_files, id)
		_courses[id] = saved if saved != null else CourseProgress.new()
		# The file is known by its course, and does not say it again.
		_courses[id].results.course = id
	return _courses[id]


## Returns the record of the level [param id], or null when it was never played.
func of_level(id: StringName) -> LevelRecord:
	if not _records.has(id):
		var saved: LevelRecord = _read(_level_files, id)
		if saved == null:
			return null
		_records[id] = saved
	return _records[id]


## The ball came to lie ready for a shot at [param played], in the course [param id]: the level
## now stands as [param level_progress] says.
func course_level_progressed(
	id: StringName, played: CourseLevel, level_progress: LevelProgress
) -> void:
	of_course(id).level_progressed(played.id, level_progress)
	_save(_course_files, id, of_course(id))


## [param played] ended with [param result], in [param course], known as [param id]: the run goes
## on to the level the course says follows, and the result goes to the record of the level. Neither
## keeps its replay (ARC-41).
func course_level_ended(
	id: StringName, course: Course, played: CourseLevel, result: LevelResult
) -> void:
	# The record goes first: a game closed between the two plays the end of the level again,
	# and never goes on without its result.
	level_ended(played.level, result)
	var next: CourseLevel = course.next_after(played, result)
	of_course(id).level_ended(played.id, result.without_replay(), _id_of(next))
	_save(_course_files, id, of_course(id))


## [param played] was over in the run of [param course], known as [param id], was played again and
## ended with [param result]: the run goes on from [param way_on], and the result goes to the record
## of the level.
func course_level_replayed(
	id: StringName,
	course: Course,
	played: CourseLevel,
	result: LevelResult,
	way_on: LevelResult,
) -> void:
	level_ended(played.level, result)
	var next: CourseLevel = course.next_after(played, way_on)
	of_course(id).level_replayed(played.id, way_on.without_replay(), _id_of(next))
	_save(_course_files, id, of_course(id))


## The level [param id] ended with [param result], in any game mode: the result goes to its record.
func level_ended(id: StringName, result: LevelResult) -> void:
	_record_to_change(id).add(result.without_replay())
	_save(_level_files, id, of_level(id))


## Drops the run of the course [param id]. The records of its levels, and what is unlocked, stay.
func course_reset(id: StringName) -> void:
	# Read first: a file that cannot be read is set aside before it is written over.
	of_course(id)
	_courses[id] = CourseProgress.new()
	_courses[id].results.course = id
	_save(_course_files, id, of_course(id))


## Opens the level [param id] for good (MODE-04).
func unlock(id: StringName) -> void:
	_record_to_change(id).is_unlocked = true
	_save(_level_files, id, of_level(id))


func _id_of(course_level: CourseLevel) -> StringName:
	return course_level.id if course_level != null else &""


func _record_to_change(id: StringName) -> LevelRecord:
	if of_level(id) == null:
		_records[id] = LevelRecord.new()
	return _records[id]


## Returns what [param files] has saved as [param id], or null.
func _read(files: FileLibrary, id: StringName) -> Variant:
	if not files.is_saved(id):
		return null
	var parsed: Parsed = files.read(id)
	if parsed.value == null:
		_refused[files.path_of(id)] = true
		push_warning("Progress: %s is left out. %s" % [files.path_of(id), parsed.error])
	return parsed.value


## Saves [param value] as [param id]. A file there that could not be read is set aside first.
func _save(files: FileLibrary, id: StringName, value: Variant) -> void:
	var error: Error = OK
	var refused: String = files.path_of(id)
	if _refused.has(refused):
		error = files.set_aside(id)
		# One that could not be set aside stays refused: the next save must not write over it.
		if error == OK:
			_refused.erase(refused)
	if error == OK:
		error = files.save(id, value)
	if error != OK:
		push_error("Progress: '%s' was not saved: %s." % [id, error_string(error)])
