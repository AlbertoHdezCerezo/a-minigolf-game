class_name BallTrailConfig
extends EditableConfig
## The look of the ball's trail on the floor, read by BallTrail. BALL-08.

## Width of the trail.
@export_range(0.0, 0.1, 0.001, "suffix:m") var width: float = 0.012
## Opacity of the trail.
@export_range(0.0, 1.0, 0.01) var opacity: float = 0.5
## Distance the ball travels between two points of the trail.
@export_range(0.001, 0.2, 0.001, "suffix:m") var point_spacing: float = 0.02
## Height of the trail above the floor, so it doesn't flicker into it.
@export_range(0.0, 0.01, 0.0001, "suffix:m") var height_offset: float = 0.001
