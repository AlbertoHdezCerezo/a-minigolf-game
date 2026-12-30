class_name LevelResult
extends RefCounted
## How a level ended: the shots and the time it took, and whether it was completed or failed,
## and what it was worth. RULE-05, RULE-08.

## In place of the score of a result from before there were any.
const _NO_SCORE: String = "-"

## The shots taken.
var shots: int
## The time played, in seconds.
var seconds: float
## Whether the level was completed; if not, it was failed.
var is_completed: bool
## What a completed level was worth; 0 when it failed (RULE-08).
var score: int


func _init(
	shots_taken: int = 0, seconds_played: float = 0.0, completed: bool = false, points: int = 0
) -> void:
	shots = shots_taken
	seconds = seconds_played
	is_completed = completed
	score = points


## Returns its score as it is written in a list of results.
func written_score() -> String:
	return NumberText.of(score) if score > 0 else _NO_SCORE
