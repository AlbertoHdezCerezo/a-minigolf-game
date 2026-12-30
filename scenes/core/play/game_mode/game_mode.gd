@abstract class_name GameMode
extends RefCounted
## What the player plays levels as part of: it knows which course to hand to a CourseLoop, and what
## to keep when a level ends. It plays nothing: it is told how the levels go. MODE-01, ARC-30.

## The course it is played as; null before there is one.
var _course: Course


## Whether what [param course_loop] has in place is this mode's, and not that of another.
func is_played_by(course_loop: CourseLoop) -> bool:
	return _course != null and course_loop.course == _course


## The ball lies ready for the next shot at [param _played], which now stands as
## [param _level_progress] says. A mode that keeps no run does nothing with it.
func level_progressed(_played: CourseLevel, _level_progress: LevelProgress) -> void:
	pass


## [param played] ended with [param result].
@abstract func level_ended(played: CourseLevel, result: LevelResult) -> void


## [param played] was over, was played again and ended with [param result]. The course goes on from
## [param way_on], this result or an earlier one. A mode that keeps no run takes it as any other.
func level_replayed(played: CourseLevel, result: LevelResult, _way_on: LevelResult) -> void:
	level_ended(played, result)
