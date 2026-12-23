class_name SunConfig
extends EditableConfig
## The sun of a biome: where it stands and the shadows it casts on the floors. It adds no
## light of its own: the tones of the faces come from the AmbientConfig. SCN-05, ART-01.

@export_group("Angle")
## Height of the sun above the horizon.
@export_range(0.0, 90.0, 0.5, "suffix:°") var elevation_degrees: float = 45.0
## Direction the sun shines from in the world, turned around the vertical axis: 0° is from
## +Z, 90° from +X. Fixed in the world: it does not turn with the view. By default it stands
## where the painted light comes from (see AmbientConfig), so shadows fall away from the
## lit sides.
@export_range(-180.0, 180.0, 0.5, "suffix:°") var direction_degrees: float = -22.5

@export_group("Shadows")
## Tone of a floor in the sun's shadow. It multiplies the floor's colour.
@export var shadow_tint: Color = Color("#6C73A6")
## How much of that tone the shadows show: 0 hides them.
@export_range(0.0, 1.0, 0.01) var shadow_strength: float = 1.0
## Softness of the shadows' edges: 0 keeps them hard.
@export_range(0.0, 10.0, 0.05) var shadow_blur: float = 0.0
