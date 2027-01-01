class_name CourseResult
extends RefCounted
## How a course went: the result of each course level that is over, in the order they were played,
## which is the way taken. It does not know which level follows which: it is told. SAVE-01, ARC-41.

## The course it is the result of.
var course: StringName
## The results, by the id of the course level, in the order played.
var levels: Dictionary[StringName, LevelResult] = {}


func _init(course_id: StringName = &"") -> void:
	course = course_id


## Keeps [param result] as how [param course_level] ended, as the last one played. Played before,
## it and what came after it go first: the way on from there is taken again.
func put(course_level: StringName, result: LevelResult) -> void:
	var played: Array[StringName] = levels.keys()
	var place: int = played.find(course_level)
	if place >= 0:
		for later: StringName in played.slice(place):
			levels.erase(later)
	levels[course_level] = result
