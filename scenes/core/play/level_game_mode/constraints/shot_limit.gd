class_name ShotLimit
extends GameConstraint
## Broken when the ball comes to rest outside the cup after the last shot allowed. RULE-04.

const _ICON: Texture2D = preload("res://scenes/core/play/level_game_hud/icons/shot.svg")
## The shots left when it is close: the last one.
const _CLOSE_AT: int = 1

## The most shots the level may take.
var shots: int


func _init(most_shots: int = 1) -> void:
	shots = most_shots


func is_broken(state: LevelGameState) -> bool:
	return state.shots >= shots and state.status == LevelGameState.Status.READY


func is_close(state: LevelGameState) -> bool:
	return shots - state.shots <= _CLOSE_AT


func icon() -> Texture2D:
	return _ICON


func text(state: LevelGameState) -> String:
	return "%d/%d" % [state.shots, shots]


func longest_text() -> String:
	return "%d/%d" % [shots, shots]


func broken_text() -> String:
	return "result.out_of_shots"
