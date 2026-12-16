class_name ShotHudConfig
extends EditableConfig
## The look of the shot HUD: cancel circle, drag line and dot, direction arrow and power arc,
## read by ShotHud. Sizes are in metres on the ball's plane. SHOT-04, SHOT-05, SHOT-06, SHOT-07.

@export_group("General")
## Colour of every part of the HUD: its own, not the biome's (ART-01).
@export var color: Color = Color.WHITE
## Whether the HUD casts shadows on the hole.
@export var casts_shadows: bool = false
## Height of the HUD above the floor under the ball.
@export_range(0.0, 0.05, 0.0005, "suffix:m") var height_offset: float = 0.002
## Time the HUD takes to appear.
@export_range(0.0, 1.0, 0.01, "suffix:s") var fade_in_time: float = 0.12
## Time the HUD takes to disappear.
@export_range(0.0, 1.0, 0.01, "suffix:s") var fade_out_time: float = 0.2

@export_group("Cancel circle")
## Width of the circle's line.
@export_range(0.0, 0.05, 0.0005, "suffix:m") var circle_width: float = 0.004
## Opacity of the circle while a release would cancel the shot.
@export_range(0.0, 1.0, 0.01) var circle_opacity_idle: float = 0.4
## Opacity of the circle once a release would shoot.
@export_range(0.0, 1.0, 0.01) var circle_opacity_armed: float = 1.0

@export_group("Drag line and dot")
## Width of the dashed line from the ball to the finger.
@export_range(0.0, 0.05, 0.0005, "suffix:m") var line_width: float = 0.004
## Length of one dash.
@export_range(0.001, 0.1, 0.001, "suffix:m") var dash_length: float = 0.015
## Gap between two dashes.
@export_range(0.0, 0.1, 0.001, "suffix:m") var dash_gap: float = 0.01
## Speed at which the dashes flow along the line.
@export_range(-1.0, 1.0, 0.005, "suffix:m/s") var dash_flow_speed: float = 0.05
## Opacity of the line.
@export_range(0.0, 1.0, 0.01) var line_opacity: float = 0.8
## Radius of the dot under the finger.
@export_range(0.0, 0.05, 0.0005, "suffix:m") var dot_radius: float = 0.008

@export_group("Arrow")
## Width of the arrow's shaft.
@export_range(0.0, 0.05, 0.0005, "suffix:m") var arrow_width: float = 0.008
## Width of the arrow's head.
@export_range(0.0, 0.2, 0.001, "suffix:m") var arrow_head_width: float = 0.03
## Length of the arrow's head.
@export_range(0.0, 0.2, 0.001, "suffix:m") var arrow_head_length: float = 0.03
## Length of the arrow at the lowest power.
@export_range(0.0, 1.0, 0.005, "suffix:m") var arrow_min_length: float = 0.06
## Length of the arrow at full power.
@export_range(0.0, 2.0, 0.005, "suffix:m") var arrow_max_length: float = 0.4

@export_group("Power arc")
## Width of the power arc.
@export_range(0.0, 0.05, 0.0005, "suffix:m") var arc_width: float = 0.006
## Opacity of the arc's track, the part not yet filled by power.
@export_range(0.0, 1.0, 0.01) var arc_track_opacity: float = 0.25
