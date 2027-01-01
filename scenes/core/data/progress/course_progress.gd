class_name CourseProgress
extends RefCounted
## How one run of a course goes: the results of the levels that are over, which is the way taken,
## and how the one being played stands. It knows no course: it is told which level follows. Its
## [member store] saves it. SAVE-01, ARC-32, ARC-41.

## Where the progress of courses is kept on the disk.
static var store := CourseProgressStore.new()

## The levels that are over, in the order played.
var results := CourseResult.new()
## The level the player is at; null when no run is under way.
var current: LevelProgress


## The ball came to lie ready for a shot at [param course_level], which now stands as
## [param level_progress] says.
func level_progressed(course_level: StringName, level_progress: LevelProgress) -> void:
	_go_to(course_level)
	level_progress.course_level = course_level
	current = level_progress


## [param course_level] ended with [param result], and [param next] follows: none when it is empty,
## which ends the run, and the same level when it is played again.
func level_ended(course_level: StringName, result: LevelResult, next: StringName) -> void:
	_go_to(course_level)
	if next == course_level:
		current = LevelProgress.new(course_level)
		return
	results.put(course_level, result)
	current = null if next.is_empty() else LevelProgress.new(next)


## [param course_level], which was over, was played again: the run goes back to it, and on to
## [param next] with [param way_on], also when that is the result it already went on from.
func level_replayed(course_level: StringName, way_on: LevelResult, next: StringName) -> void:
	if results.levels.has(course_level):
		current = LevelProgress.new(course_level)
	level_ended(course_level, way_on, next)


## A level other than the one the player is at starts a new run there.
func _go_to(course_level: StringName) -> void:
	if current == null or current.course_level != course_level:
		results.levels.clear()
		current = LevelProgress.new(course_level)
