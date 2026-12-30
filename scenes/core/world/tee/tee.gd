class_name Tee
extends Node3D
## Where the ball starts and comes back to: a chalk ring drawn on the floor of the tee deck,
## just wider than the ball. It stands on the floor, so the ball rests one radius above it.
## FLOW-01, FLOW-03, ARC-05.


## Where the centre of a ball of `radius` rests on the tee.
func ball_position(radius: float) -> Vector3:
	return global_position + global_basis.y * radius
