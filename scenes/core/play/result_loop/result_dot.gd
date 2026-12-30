class_name ResultDot
extends RefCounted
## One dot on the shot at the end of a level: where on its way, and when the ball gets there. What
## it says is its [ScorePart]; a failed level has none. FRONT-05, ARC-40.

## How far along the shot, from 0 to 1.
var share: float
## When it appears, in seconds since the end of the level began to show.
var time: float = 0.0
## What it was worth, or null.
var part: ScorePart


func _init(along: float, worth: ScorePart = null) -> void:
	share = along
	part = worth


## Whether it stands for time in the air.
func is_flight() -> bool:
	return part != null and part.kind == ScorePart.Kind.FLIGHT


## Whether it stands for a bump or a flight, and not for one of the ends of the shot.
func is_style() -> bool:
	return is_flight() or (part != null and part.kind == ScorePart.Kind.BUMP)
