class_name RaysSkyShapeConfig
extends SkyShapeConfig
## A sky whose blend runs in rays, like light coming in. Its repeats are how many rays
## there are.

@export_group("Rays")
## How wide the rays fan out: the further from 0, the nearer the point they come from. Above
## 0 the point is over the middle of the screen, below 0 under it. At 0 the rays run side by
## side.
@export_range(-3.0, 3.0, 0.01) var spread: float = 0.0


func get_kind() -> Kind:
	return Kind.RAYS


func get_curve() -> float:
	return spread
