class_name TimeLimit
extends GameConstraint
## Broken when the time of the hole passes the limit, also while the ball rolls. RULE-04.

const _ICON: Texture2D = preload("res://scenes/core/play/level_game_hud/icons/clock.svg")
## The seconds left when it is close.
const _CLOSE_AT: float = 8.0

## The longest the level may take, in seconds.
var seconds: float


func _init(most_seconds: float = 1.0) -> void:
	seconds = most_seconds


func is_broken(state: LevelGameState) -> bool:
	return state.elapsed > seconds


func is_close(state: LevelGameState) -> bool:
	return seconds - state.elapsed <= _CLOSE_AT


func icon() -> Texture2D:
	return _ICON


## The seconds left, counted down: a second that has begun is not over.
func text(state: LevelGameState) -> String:
	return ClockText.of(maxi(ceili(seconds) - floori(state.elapsed), 0))


func longest_text() -> String:
	return ClockText.of(ceili(seconds))


func broken_text() -> String:
	return "result.out_of_time"


## Its clock never waits for the player.
func is_running_out(state: LevelGameState) -> bool:
	return is_close(state)
