class_name ShotsAtMostTransitionCondition
extends CourseLevelTransitionCondition
## Holds when the level was completed in at most so many shots. CRS-02.

## The most shots the level may have taken.
var shots: int


func _init(most_shots: int = 1) -> void:
	shots = most_shots


func holds_for(result: LevelResult) -> bool:
	return result.is_completed and result.shots <= shots
