class_name AimData
extends RefCounted
## The shot being aimed right now: what the HUD draws. The ShotController fills it in and
## reuses it from one move of the finger to the next, so a listener copies what it wants to
## keep. SHOT-01, SHOT-02, ARC-12.

## The ball's centre.
var ball_position: Vector3
## The pointer on the ball's horizontal plane.
var pointer_position: Vector3
## From the ball's centre to the pointer.
var pull: Vector3
## Where the ball will go: opposite the pull.
var direction: Vector3
## 0 to 1.
var power: float
## Past the cancel distance: releasing now shoots.
var is_armed: bool
## What the ball will be shot with.
var velocity: Vector3
