class_name FailedTransitionCondition
extends CourseLevelTransitionCondition
## Holds when the level was failed. CRS-02.


func holds_for(result: LevelResult) -> bool:
	return not result.is_completed
