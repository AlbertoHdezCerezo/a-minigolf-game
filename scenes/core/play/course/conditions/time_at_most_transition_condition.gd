class_name TimeAtMostTransitionCondition
extends CourseLevelTransitionCondition
## Holds when the level was completed in at most so much time. CRS-02.

## The longest the level may have taken, in seconds.
var seconds: float


func _init(most_seconds: float = 1.0) -> void:
	seconds = most_seconds


func holds_for(result: LevelResult) -> bool:
	return result.is_completed and result.seconds <= seconds
