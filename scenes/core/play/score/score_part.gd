class_name ScorePart
extends RefCounted
## One thing a play got points for: what it was, what it was worth, and when it happened in the
## best shot. RULE-08, ARC-39.

enum Kind {
	## The shots taken, against the par.
	SHOTS,
	## A wall the best shot hit.
	BUMP,
	## A flight of the best shot.
	FLIGHT,
	## The time played, against the target time.
	TIME,
}

var kind: Kind
var points: int
## How many shots, or how many seconds played or flown, as they were counted: whole seconds, or
## tenths of a flight. A bump is one.
var amount: float
## How long after the shot it happened: the shots at its start, the time at its end.
var seconds: float


func _init(what: Kind, worth: int, how_much: float, after: float) -> void:
	kind = what
	points = worth
	amount = how_much
	seconds = after
