class_name BallImpactData
extends RefCounted
## One impact of the ball: where, against what, and how hard. Ball reuses a single one for every
## impact it signals, so a listener reads it at once and keeps no reference. BALL-03, BALL-04,
## ARC-08.

## Where the ball touched the surface.
var point: Vector3 = Vector3.ZERO
## The surface's normal at the impact, pointing towards the ball.
var normal: Vector3 = Vector3.UP
## Speed into the surface, in m/s: sets loudness and burst size.
var speed: float = 0.0
## True for the ground after a flight, false for a wall.
var is_landing: bool = false
