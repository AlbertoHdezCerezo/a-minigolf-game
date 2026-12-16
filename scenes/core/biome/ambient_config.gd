class_name AmbientConfig
extends EditableConfig
## The ambient light of a biome, painted rather than computed: every face takes a tone from
## the way it points, as in Monument Valley. A tone multiplies the surface's own colour, so
## white leaves it as it is. SCN-05, ART-01, REF-01.

## Tone of the faces that point up.
@export var top_tint: Color = Color.WHITE
## Tone of the walls that face the light.
@export var light_side_tint: Color = Color("#C4C5F5")
## Tone of the walls that face away from the light, and of faces that point down.
@export var shade_side_tint: Color = Color("#99A0E9")
## Direction the light comes from in the world, turned around the vertical axis: 0° is from
## +Z, 90° from +X. It decides which walls are the light side.
@export_range(-180.0, 180.0, 0.5, "suffix:°") var light_direction_degrees: float = 90.0
