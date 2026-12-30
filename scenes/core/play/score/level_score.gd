class_name LevelScore
extends RefCounted
## What a completed level was worth, part by part, in the order of its best shot: the shots first,
## then its bumps and flights, and the time last. The parts simply add up. RULE-08, ARC-39.

var parts: Array[ScorePart] = []


## Returns what [param some_parts] are worth together.
static func sum_of(some_parts: Array[ScorePart]) -> int:
	var points: int = 0
	for part: ScorePart in some_parts:
		points += part.points
	return points


## Returns the score: all its parts together.
func total() -> int:
	return sum_of(parts)
