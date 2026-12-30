class_name Journey
extends GameMode
## The game's own course, as the player goes through it: which course it is, the level the player
## stands at, and what a CourseLoop starts with to go on from there or to begin again. It plays
## nothing: it is told how the levels go, and keeps it in the Progress it is given. A level reached
## that is gone, or cannot be read, leaves the journey at its first level, with none under way.
## MODE-01, MODE-02, MODE-04, SAVE-01, ARC-30.
##
## [codeblock]
## var journey := Journey.new(Progress.new())
## course_loop.start(journey.resume())
## [/codeblock]

## The file of its course.
const COURSE: String = "res://resources/core/courses/journey.json"
## What its progress is known by.
const ID: StringName = &"journey"
## The notebook its levels end on.
const _NOTEBOOK: NotebookData = preload("res://resources/core/notebooks/journey.tres")

var _progress: Progress
var _levels := LevelLibrary.new()


## The journey through the course at [param course_path], as [param progress] remembers it.
func _init(progress: Progress, course_path: String = COURSE) -> void:
	_progress = progress
	var parsed: Parsed = Course.store.load_from(course_path)
	if parsed.value == null:
		push_error("Journey: %s is not a course. %s" % [course_path, parsed.error])
	_course = parsed.value if parsed.value != null else Course.new()


## Whether the player is on the way: false before the first shot of one and after its end.
func is_under_way() -> bool:
	return _reached() != null


## Returns the level it stands at: the one reached, or the first when none is under way. Null when
## the course has none that can be read.
func level() -> Level:
	var reached: LevelProgress = _reached()
	var stands_at: CourseLevel = (
		_course.find(reached.course_level) if reached != null else _course.first()
	)
	return _level_of(stands_at) if stands_at != null else null


## Returns what a CourseLoop starts with to go on from where the journey stands.
func resume() -> Dictionary:
	var data: Dictionary = {CourseLoop.COURSE: _course, CourseLoop.NOTEBOOK: _NOTEBOOK}
	var reached: LevelProgress = _reached()
	if reached != null:
		data[CourseLoop.COURSE_LEVEL] = reached.course_level
		data[CourseLoop.LEVEL_PROGRESS] = reached
	return data


## Drops the journey under way. Records stay, and so do the levels already open in Single Hole.
func reset() -> void:
	_progress.course_reset(ID)


## Begins a new journey in place of the one under way, and returns what a CourseLoop starts with
## to play it from its first level.
func start() -> Dictionary:
	reset()
	return resume()


## Returns the ids of the levels of its course, each once, in the course's order.
func level_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for course_level: CourseLevel in _course.levels:
		if course_level.level not in ids:
			ids.append(course_level.level)
	return ids


## Keeps how [param played] stands now, with the ball ready for the next shot.
func level_progressed(played: CourseLevel, level_progress: LevelProgress) -> void:
	_progress.course_level_progressed(ID, played, level_progress)


## Keeps that [param played] ended with [param result]. A level completed is open for good.
func level_ended(played: CourseLevel, result: LevelResult) -> void:
	# Unlocked first: once the journey has gone on, it does not come back to this level.
	if result.is_completed:
		_progress.unlock(played.level)
	_progress.course_level_ended(ID, _course, played, result)


## Keeps the new result of [param played], which was over. The journey goes on from
## [param way_on].
func level_replayed(played: CourseLevel, result: LevelResult, way_on: LevelResult) -> void:
	if result.is_completed:
		_progress.unlock(played.level)
	_progress.course_level_replayed(ID, _course, played, result, way_on)


## Returns how the level the player is at stands, or null when no journey is under way or its level
## cannot be played any more.
func _reached() -> LevelProgress:
	var reached: LevelProgress = _progress.of_course(ID).current()
	if reached == null:
		return null
	var course_level: CourseLevel = _course.find(reached.course_level)
	return reached if course_level != null and _level_of(course_level) != null else null


func _level_of(course_level: CourseLevel) -> Level:
	return _levels.read(course_level.level).value
