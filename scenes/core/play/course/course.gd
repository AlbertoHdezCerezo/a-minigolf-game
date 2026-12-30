class_name Course
extends RefCounted
## The order levels are played in: course levels, and the ways from one to the next, which can
## split and join again. It says what follows a level, given how that level ended; it does not
## know which way a player took. Its [member store] saves it. CRS-01, CRS-02, CRS-03, ARC-28.
##
## [codeblock]
## var next: CourseLevel = course.next_after(played, LevelResult.new(2, 14.5, true))
## [/codeblock]
##
## Nothing checks for ways that lead back to an earlier level: such a course may never end.

## Where courses are kept on the disk.
static var store := CourseStore.new()

## The name people read.
var name: String = ""
## The course levels. Their order says which way is tried first when several are open.
var levels: Array[CourseLevel] = []


## Returns a course of nothing but the level [param level], which ends once it is completed.
static func of_one(level: StringName) -> Course:
	var course := Course.new()
	course.levels = [CourseLevel.new(level, level)]
	return course


## Returns the course level the course starts with: the first that no way leads to, or null
## when there is none.
func first() -> CourseLevel:
	for course_level: CourseLevel in levels:
		if course_level.ways_in.is_empty():
			return course_level
	return null


## Returns the course level with the id [param id], or null.
func find(id: StringName) -> CourseLevel:
	for course_level: CourseLevel in levels:
		if course_level.id == id:
			return course_level
	return null


## Returns the course levels with a way to [param course_level], in the course's order.
func levels_before(course_level: CourseLevel) -> Array[CourseLevel]:
	return levels.filter(
		func(other: CourseLevel) -> bool: return course_level.way_from(other.id) != null
	)


## Returns the course levels that can follow [param course_level], in the course's order.
func levels_after(course_level: CourseLevel) -> Array[CourseLevel]:
	return levels.filter(
		func(other: CourseLevel) -> bool: return other.way_from(course_level.id) != null
	)


## Returns the course level to play once [param played] ended with [param result]: the first
## whose way is open. When none is, a failed level is played again, and a completed one ends
## the course: null.
func next_after(played: CourseLevel, result: LevelResult) -> CourseLevel:
	for candidate: CourseLevel in levels_after(played):
		if candidate.way_from(played.id).is_open_after(result):
			return candidate
	return null if result.is_completed else played


## Returns the result the course goes on from once [param played], which had ended with
## [param before], was played again and ended with [param now]: the later one, unless it failed or
## closes a way the other had opened.
func result_to_go_on_from(
	played: CourseLevel, before: LevelResult, now: LevelResult
) -> LevelResult:
	if not now.is_completed:
		return before
	var closes_a_way: bool = (
		before.is_completed
		and next_after(played, before) != null
		and next_after(played, now) == null
	)
	return before if closes_a_way else now
