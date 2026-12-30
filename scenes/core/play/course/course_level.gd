class_name CourseLevel
extends RefCounted
## One place in a course: the level it plays, and the ways that lead to it. The same level can
## be played in several places. CRS-01.

## What the course knows this place by.
var id: StringName
## The id of the level it plays.
var level: StringName
## The ways that lead here, one for each course level it can come from. The first course level
## has none.
var ways_in: Array[CourseTransition]


func _init(
	own_id: StringName = &"", level_id: StringName = &"", ways: Array[CourseTransition] = []
) -> void:
	id = own_id
	level = level_id
	ways_in = ways


## Returns the way here from the course level with the id [param from], or null.
func way_from(from: StringName) -> CourseTransition:
	for way: CourseTransition in ways_in:
		if way.from == from:
			return way
	return null
