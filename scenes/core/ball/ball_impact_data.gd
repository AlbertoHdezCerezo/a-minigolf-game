class_name BallImpactData
extends RefCounted
## One impact of the ball during a physics step: where, against what, and how hard. BallPhysics
## fills them from a small pool; Ball passes them to its sounds and particles. BALL-03, BALL-04,
## ARC-08.

## Where the ball touched the surface.
var point: Vector3 = Vector3.ZERO
## The surface's normal at the impact, pointing towards the ball.
var normal: Vector3 = Vector3.UP
## Speed into the surface, in m/s: sets loudness and burst size.
var speed: float = 0.0
## True for the ground after a flight, false for a wall or a lip, such as the cup's rim.
var is_landing: bool = false
