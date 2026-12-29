class_name LevelResult
extends RefCounted
## How a level ended: the shots and the time it took, and whether it was completed or failed.
## RULE-05.

## The shots taken.
var shots: int
## The time played, in seconds.
var seconds: float
## Whether the level was completed; if not, it was failed.
var is_completed: bool


func _init(shots_taken: int = 0, seconds_played: float = 0.0, completed: bool = false) -> void:
	shots = shots_taken
	seconds = seconds_played
	is_completed = completed
