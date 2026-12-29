class_name OcclusionCutoutConfig
extends EditableConfig
## The size and look of one occlusion cutout, read by OcclusionCutout. SCN-07.

@export_group("Cut")
## Radius of the opening at its widest, on the ground around the target: what stands in
## front is cut where it hides the ground this close to the target.
@export_range(0.0, 1.0, 0.005, "suffix:m") var radius: float = 0.35

@export_group("Shade")
## Tone laid over what shows through the opening, so it reads apart from what was cut.
@export var shade_color: Color = Color(0.08, 0.1, 0.22)
## How much of the tone is laid over it.
@export_range(0.0, 1.0, 0.01) var shade_opacity: float = 0.16

@export_group("Fade")
## Time the circle takes to grow fully open and to shrink fully closed.
@export_range(0.0, 1.0, 0.01, "suffix:s") var fade_time: float = 0.25
## The curve of the fade: how its speed changes on the way.
@export var fade_transition: Tween.TransitionType = Tween.TRANS_QUAD
## Where on the way the curve is at its gentlest: ease out starts fast and settles.
@export var fade_ease: Tween.EaseType = Tween.EASE_OUT

@export_group("Ring")
## Width of the ring round the opening.
@export_range(0.0, 0.05, 0.0005, "suffix:m") var ring_width: float = 0.009
## Colour of the ring.
@export var ring_color: Color = Color.WHITE
## Opacity of the ring.
@export_range(0.0, 1.0, 0.01) var ring_opacity: float = 1.0

@export_group("Glow")
## Width of the glow just inside the ring, which fades towards the target.
@export_range(0.0, 0.5, 0.005, "suffix:m") var glow_width: float = 0.07
## Colour of the glow.
@export var glow_color: Color = Color.WHITE
## Opacity of the glow where it meets the ring.
@export_range(0.0, 1.0, 0.01) var glow_opacity: float = 0.45
