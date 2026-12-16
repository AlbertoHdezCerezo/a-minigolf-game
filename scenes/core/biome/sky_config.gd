class_name SkyConfig
extends EditableConfig
## The sky of a biome: the background gradient and the cool ambient fill from above and below.
## SCN-05, ART-01.

@export_group("Background")
## Colour of the gradient at the top and bottom of the screen.
@export var edge_color: Color = Color("#3A3647")
## Colour of the gradient in the middle of the screen.
@export var center_color: Color = Color("#42405A")

@export_group("Ambient fill")
## Ambient light coming from above.
@export var fill_sky_color: Color = Color("#D3D5E4")
## Ambient light coming from below.
@export var fill_ground_color: Color = Color("#5C62D1")
