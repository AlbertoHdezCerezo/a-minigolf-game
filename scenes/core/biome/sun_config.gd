class_name SunConfig
extends EditableConfig
## The sun of a biome: its light, its angle and its shadows. SCN-05, ART-01.

@export_group("Light")
## Colour of the sunlight.
@export var color: Color = Color("#FFF09A")
## Strength of the sunlight.
@export_range(0.0, 4.0, 0.01) var energy: float = 1.0

@export_group("Angle")
## Height of the sun above the horizon.
@export_range(0.0, 90.0, 0.5, "suffix:°") var elevation_degrees: float = 45.0
## Angle of the sun from the view's direction, towards the right of the screen.
@export_range(-180.0, 180.0, 0.5, "suffix:°") var side_degrees: float = 45.0
## Whether the sun turns with the camera, so it always lights from the same side of the screen.
@export var follows_view: bool = true

@export_group("Shadows")
## Opacity of the shadows the sun casts.
@export_range(0.0, 1.0, 0.01) var shadow_opacity: float = 0.8
## Softness of the shadows' edges.
@export_range(0.0, 10.0, 0.05) var shadow_blur: float = 1.0
