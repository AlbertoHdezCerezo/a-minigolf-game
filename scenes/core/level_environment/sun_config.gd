class_name SunConfig
extends EditableConfig
## The sun of a level: where it stands and the shadows it casts. It adds no light of its own:
## its direction picks which walls take the biome's lit tone, and its shadows show in the
## biome's shadow tone (AmbientConfig). SCN-05, ART-01, ARC-10.

## Direction the sun stands in, turned around the vertical axis: 0° is towards +Z, 90° towards
## +X. Fixed in the world: it does not turn with the view.
@export_range(-180.0, 180.0, 0.5, "suffix:°") var direction_degrees: float = 90.0
## Height of the sun above the horizon.
@export_range(0.0, 90.0, 0.5, "suffix:°") var elevation_degrees: float = 45.0
## How much of the biome's shadow tone the shadows show: 0 hides them.
@export_range(0.0, 1.0, 0.01) var shadow_strength: float = 1.0
## Softness of the shadows' edges.
@export_range(0.0, 10.0, 0.05) var shadow_blur: float = 1.0
