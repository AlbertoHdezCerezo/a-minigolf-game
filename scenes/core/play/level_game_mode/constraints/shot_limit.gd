class_name ShotLimit
extends GameConstraint
## Broken when the ball comes to rest outside the cup after the last shot allowed. RULE-04.

## The most shots the level may take.
var shots: int


func _init(most_shots: int = 1) -> void:
	shots = most_shots


func is_broken(state: LevelGameState) -> bool:
	return state.shots >= shots and state.status == LevelGameState.Status.READY
