class_name ArcsSkyShapeConfig
extends SkyShapeConfig
## A sky whose blend runs in arcs round a point: a dome over the hole, or a bowl under it.

@export_group("Arcs")
## How tight the arcs are: the further from 0, the nearer the point they go round. Above 0
## the point is under the middle of the screen, below 0 over it. At 0 the arcs are straight.
@export_range(-3.0, 3.0, 0.01) var curve: float = 1.0


func get_kind() -> Kind:
	return Kind.ARCS


func get_curve() -> float:
	return curve
