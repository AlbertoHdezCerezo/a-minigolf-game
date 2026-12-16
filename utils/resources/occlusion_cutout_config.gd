class_name OcclusionCutoutConfig
extends EditableConfig
## The size and look of one occlusion cutout, read by OcclusionCutout. SCN-07.

@export_group("Cut")
## Radius of the circle cut through what stands in front of the target.
@export_range(0.0, 1.0, 0.005, "suffix:m") var radius: float = 0.15
## Width of the cut's soft, dithered edge.
@export_range(0.0, 0.2, 0.001, "suffix:m") var edge: float = 0.01

@export_group("Ring")
## Width of the thin ring around the cut.
@export_range(0.0, 0.05, 0.0005, "suffix:m") var ring_width: float = 0.004
## Opacity of the ring.
@export_range(0.0, 1.0, 0.01) var ring_opacity: float = 0.6
## Colour of the ring.
@export var ring_color: Color = Color.WHITE
