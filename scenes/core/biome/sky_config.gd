class_name SkyConfig
extends EditableConfig
## The colours of a biome's sky, the background behind the hole: a blend through three
## colours, and the colour of the disc that can lie over it. How the blend runs over the
## screen is the biome's SkyShapeConfig. SCN-05, ART-01, REF-01.

## Colour at the top of the screen.
@export var top_color: Color = Color("#3A3647")
## Colour of the band between the top and the bottom.
@export var center_color: Color = Color("#42405A")
## Colour at the bottom of the screen.
@export var bottom_color: Color = Color("#3A3647")
## Colour of the disc, when the sky's shape has one.
@export var disc_color: Color = Color("#F7F0DA")
