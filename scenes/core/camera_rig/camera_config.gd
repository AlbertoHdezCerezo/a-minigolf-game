class_name CameraConfig
extends EditableConfig
## The raised isometric camera: angles, turning, settling and framing, read by CameraRig.
## SCN-02, SCN-03, SCN-04.

## How far the camera looks down, from the horizon.
@export_range(0.0, 90.0, 0.5, "suffix:°") var elevation_degrees: float = 45.0
## The first of the four rest views, around the vertical axis.
@export_range(-180.0, 180.0, 0.5, "suffix:°") var start_yaw_degrees: float = 45.0
## How far the view turns for a drag across the whole screen width.
@export_range(0.0, 720.0, 1.0, "suffix:°") var turn_degrees_per_screen_width: float = 180.0
## Time the view takes to settle on a rest view after a turn.
@export_range(0.0, 2.0, 0.01, "suffix:s") var settle_time: float = 0.35
## Curve of the settle.
@export var settle_transition: Tween.TransitionType = Tween.TRANS_CUBIC
## Easing of the settle.
@export var settle_ease: Tween.EaseType = Tween.EASE_OUT
## How far ahead a flick's speed is carried when picking the rest view to settle on.
@export_range(0.0, 1.0, 0.01, "suffix:s") var flick_lookahead_time: float = 0.15
## Space left around the hole, as a share of the screen.
@export_range(0.0, 0.5, 0.005) var frame_margin: float = 0.08
## Depth the camera sees, centred on the hole. Keep it just deep enough for the hole and the
## blocks under it: the sun's shadows band when it is much deeper.
@export_range(1.0, 100.0, 0.5, "suffix:m") var view_depth: float = 16.0
