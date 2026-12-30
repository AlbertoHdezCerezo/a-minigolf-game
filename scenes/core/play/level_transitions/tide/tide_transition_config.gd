class_name TideTransitionConfig
extends EditableConfig
## How deep the holes sink between two levels, and how long each move takes. FLOW-07, ARC-34,
## CODE-04.

@export_group("Out")
## How long the hole takes to sink.
@export_range(0.01, 3.0, 0.01, "suffix:s") var sink_time: float = 0.7
## How long the HUD takes to leave, from the start.
@export_range(0.01, 3.0, 0.01, "suffix:s") var hud_out_time: float = 0.3
## How far the fog closes over the walls of the hole, so the flag and the ball are gone too.
@export_range(0.0, 2.0, 0.01, "suffix:m") var clearance: float = 0.25

@export_group("In")
## How long the sky takes to turn into the next one.
@export_range(0.01, 3.0, 0.01, "suffix:s") var sky_time: float = 0.45
## How long the next hole takes to rise.
@export_range(0.01, 3.0, 0.01, "suffix:s") var rise_time: float = 0.86
## How long the HUD waits, and how long it takes to come.
@export var hud_in: Vector2 = Vector2(0.4, 0.46)
