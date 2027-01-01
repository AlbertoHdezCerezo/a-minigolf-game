class_name ShotBump
extends RefCounted
## One hit of a shot against a wall: when, where the ball was, and which way the wall faces.
## RULE-08, ARC-39.

## How long after the shot.
var seconds: float
## Where the ball was.
var place: Vector3
## The wall's normal, towards the ball.
var normal: Vector3


func _init(after: float, ball_place: Vector3, wall_normal: Vector3) -> void:
	seconds = after
	place = ball_place
	normal = wall_normal
