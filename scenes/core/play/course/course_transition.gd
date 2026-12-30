class_name CourseTransition
extends RefCounted
## One way into a course level: the course level it comes from, and the conditions to take
## it. CRS-01, CRS-02.

## The id of the course level before.
var from: StringName
## What the result of the course level before must be. All must hold; with none, the way is
## open after a completed level.
var conditions: Array[CourseLevelTransitionCondition]


func _init(from_id: StringName = &"", asked: Array[CourseLevelTransitionCondition] = []) -> void:
	from = from_id
	conditions = asked


## Whether this way can be taken once the course level before ended with [param result].
func is_open_after(result: LevelResult) -> bool:
	if conditions.is_empty():
		return result.is_completed
	return conditions.all(
		func(condition: CourseLevelTransitionCondition) -> bool: return condition.holds_for(result)
	)
