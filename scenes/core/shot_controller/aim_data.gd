class_name AimData
extends RefCounted
## The shot being aimed right now: what the HUD draws. It holds the ball, the pull and the
## shot's config, and works the rest out from them, so its values always agree. The
## ShotController fills it in and reuses it from one move of the finger to the next, so a
## listener copies what it wants to keep. SHOT-01, SHOT-02, ARC-12.

## The ball's centre.
var ball_position: Vector3
## From the ball's centre to the pointer, on the ball's horizontal plane.
var pull: Vector3
## Distances, power curve and speed of the shot.
var config: ShotConfig

## The pointer on the ball's horizontal plane.
var pointer_position: Vector3:
	get:
		return ball_position + pull
## Where the ball will go: opposite the pull.
var direction: Vector3:
	get:
		return -pull.normalized()
## Past the cancel distance: releasing now shoots.
var is_armed: bool:
	get:
		return ShotController.is_armed_at(pull.length(), config)
## 0 to 1.
var power: float:
	get:
		return ShotController.power_at(pull.length(), config)
## What the ball will be shot with.
var velocity: Vector3:
	get:
		return ShotController.launch_velocity(direction, power, config)
