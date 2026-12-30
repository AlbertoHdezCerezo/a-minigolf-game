class_name TimeLimit
extends GameConstraint
## Broken when the time of the hole passes the limit, also while the ball rolls. RULE-04.

## The longest the level may take, in seconds.
var seconds: float


func _init(most_seconds: float = 1.0) -> void:
	seconds = most_seconds


func is_broken(state: LevelGameState) -> bool:
	return state.elapsed > seconds
