class_name SkyConfig
extends EditableConfig
## The sky of a biome: the background behind the hole, a vertical gradient through three
## colours. SCN-05, ART-01, REF-01.

## Colour at the top of the screen.
@export var top_color: Color = Color("#3A3647")
## Colour of the band between the top and the bottom.
@export var center_color: Color = Color("#42405A")
## Colour at the bottom of the screen.
@export var bottom_color: Color = Color("#3A3647")
## Height of the centre band on the screen: 0 at the bottom, 1 at the top.
@export_range(0.05, 0.95, 0.01) var center_height: float = 0.5
