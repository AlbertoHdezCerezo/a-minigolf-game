class_name SunConfig
extends EditableConfig
## The sun of a level: where it stands and the shadows it casts. It adds no light of its own:
## its direction picks which sides take the biome's lit colours (PaletteConfig), and its
## shadows show in the biome's shadow tone (AmbientConfig). SCN-05, ART-01, ARC-10.

## Direction the sun stands in, turned around the vertical axis: 0° is towards +Z, 90° towards
## +X. Fixed in the world: it does not turn with the view. By default it stands 22.5° off the
## grid, so the four sides of a block take four different colours, in even steps.
@export_range(-180.0, 180.0, 0.5, "suffix:°") var direction_degrees: float = -22.5
## Height of the sun above the horizon.
@export_range(0.0, 90.0, 0.5, "suffix:°") var elevation_degrees: float = 45.0
## How much of the biome's shadow tone the shadows show: 0 hides them.
@export_range(0.0, 1.0, 0.01) var shadow_strength: float = 1.0
## Softness of the shadows' edges: 0 keeps them hard, and shows the steps of the shadow
## map; a little smooths the steps away and still reads as a flat shadow.
@export_range(0.0, 10.0, 0.05) var shadow_blur: float = 0.5
