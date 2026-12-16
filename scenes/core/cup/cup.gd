class_name Cup
extends Node3D
## The cup the ball drops into, with its flag. The course cuts a pocket of this radius and depth
## into the green under it, so a slow ball loses its support and falls in while a fast one
## crosses and catches the far rim. BALL-05, ARC-05.

## The cup's radius; the baker cuts the pocket to match.
@export_range(0.01, 0.2, 0.001, "suffix:m") var radius: float = 0.036
## How deep the pocket goes below the green.
@export_range(0.01, 0.3, 0.001, "suffix:m") var depth: float = 0.06


## Whether `point` is inside the cup: within its rim, below the green and above its bottom.
func holds(point: Vector3) -> bool:
	var local: Vector3 = to_local(point)
	var is_inside_rim: bool = Vector2(local.x, local.z).length() < radius
	return is_inside_rim and local.y < 0.0 and local.y > -depth
