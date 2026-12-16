class_name TrajectoryPreviewConfig
extends EditableConfig
## The trajectory preview: whether it shows, how much of the path, and the line's look, read
## by TrajectoryPreview. Debug builds only. DBG-03.

@export_group("Path")
## Whether the preview shows while aiming.
@export var enabled: bool = false
## Longest stretch of path shown.
@export_range(0.0, 50.0, 0.1, "suffix:m") var max_length: float = 5.0
## Bounces shown before the line stops; 0 shows the full path to where the ball stops.
@export_range(0, 20, 1) var max_bounces: int = 0
## Physics steps simulated per frame while the path is being worked out.
@export_range(1, 2000, 1) var steps_per_frame: int = 120
## Whether the line stays after the shot, to compare it with where the ball went.
@export var keep_after_shot: bool = false

@export_group("Look")
## Width of the line.
@export_range(0.0, 0.05, 0.0005, "suffix:m") var width: float = 0.004
## Opacity of the line where the ball rolls.
@export_range(0.0, 1.0, 0.01) var opacity: float = 0.7
## Opacity of the line where the ball flies.
@export_range(0.0, 1.0, 0.01) var air_opacity: float = 0.4
## Length of one dash.
@export_range(0.001, 0.2, 0.001, "suffix:m") var dash_length: float = 0.02
## Gap between two dashes.
@export_range(0.0, 0.2, 0.001, "suffix:m") var dash_gap: float = 0.015
## Speed at which the dashes flow along the line.
@export_range(-2.0, 2.0, 0.01, "suffix:m/s") var flow_speed: float = 0.1
## Length over which the end of the line fades out.
@export_range(0.0, 1.0, 0.005, "suffix:m") var end_fade: float = 0.1
