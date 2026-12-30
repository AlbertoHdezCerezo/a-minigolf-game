class_name ShotRecording
extends RefCounted
## What happened in one shot: where the ball went and when, the walls it hit and the times it
## flew. It says nothing of what any of it is worth. RULE-08, ARC-39.

## Where the ball was, from the shot to its rest: often enough to draw its way, and at every bump
## and at both ends of every flight.
var points: PackedVector3Array = PackedVector3Array()
## When it was at each of [member points], in seconds after the shot.
var times: PackedFloat32Array = PackedFloat32Array()
## The walls it hit, in order.
var bumps: Array[ShotBump] = []
## The times it left the ground, in order.
var flights: Array[ShotFlight] = []


## The ball was at [param place], [param seconds] after the shot. Of two places for the same
## moment the later stays, as when the ball hits a wall right after a point was written down.
func add_point(seconds: float, place: Vector3) -> void:
	# The times are kept with fewer decimals than `seconds` has.
	if not times.is_empty() and is_equal_approx(seconds, times[-1]):
		points[-1] = place
		return
	points.append(place)
	times.append(seconds)
