class_name BallMotionData
extends RefCounted
## Where the ball is and how it moves. BallPhysics reads and updates it every physics step.
## BALL-02, BALL-04, BALL-10, ARC-08.

## The ball's centre.
var position: Vector3 = Vector3.ZERO
## The ball's velocity, in m/s.
var velocity: Vector3 = Vector3.ZERO
## True while the ball rolls on the ground, false while it flies or bounces.
var is_grounded: bool = false
## The normal of the ground under the ball, while it is grounded.
var ground_normal: Vector3 = Vector3.UP
## Where the ball was when it last started counting towards rest.
var still_point: Vector3 = Vector3.ZERO
## How long the ball has stayed close to still_point.
var still_time: float = 0.0
## True once the ball has stayed still long enough: only then can it be shot (BALL-10).
var is_at_rest: bool = true


## Puts the ball at `point`, still and at rest on the ground there.
func rest_at(point: Vector3) -> void:
	position = point
	velocity = Vector3.ZERO
	is_grounded = true
	ground_normal = Vector3.UP
	still_point = point
	still_time = 0.0
	is_at_rest = true


## Sends the ball off with `shot_velocity`.
func launch(shot_velocity: Vector3) -> void:
	velocity = shot_velocity
	still_point = position
	still_time = 0.0
	is_at_rest = false
