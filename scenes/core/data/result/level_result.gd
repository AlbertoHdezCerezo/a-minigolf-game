class_name LevelResult
extends RefCounted
## How a level ended: the shots and the time it took, whether it was completed or failed, what it
## was worth, and its replay. It does not name its level: what holds it does. RULE-05, RULE-08,
## RULE-09, ARC-41.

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
## Where the ball went; null where it is not kept, as in a record (RULE-09).
var replay: LevelReplay


func _init(
	shots_taken: int = 0, seconds_played: float = 0.0, completed: bool = false, points: int = 0
) -> void:
	shots = shots_taken
	seconds = seconds_played
	is_completed = completed
	score = points


## Returns the same result with no replay, as records and the run of a course keep it.
func without_replay() -> LevelResult:
	return LevelResult.new(shots, seconds, is_completed, score)


## Returns its score as it is written in a list of results.
func written_score() -> String:
	return NumberText.of(score) if score > 0 else _NO_SCORE
