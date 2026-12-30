class_name ShotFlight
extends RefCounted
## One time a shot left the ground: when, for how long, and where it came down. RULE-08, ARC-39.

## How long after the shot it left the ground.
var seconds: float
## How long it flew.
var duration: float
## Where the ball was when it touched the ground again.
var landing: Vector3


func _init(after: float, lasted: float, ball_place: Vector3) -> void:
	seconds = after
	duration = lasted
	landing = ball_place
