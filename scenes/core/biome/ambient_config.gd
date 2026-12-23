class_name AmbientConfig
extends EditableConfig
## The painted light of a biome: where it comes from. A side takes a colour between its
## material's lit and shade colours (see PaletteConfig) by the angle between the way it faces
## and this light, as in Monument Valley: no lamp is computed. SCN-05, ART-01, REF-01.

## Direction the light comes from in the world, turned around the vertical axis: 0° is from
## +Z, 90° from +X. It is fixed in the world and stands 22.5° off the grid, so the four sides
## of a block take four different colours, in even steps.
@export_range(-180.0, 180.0, 0.5, "suffix:°") var light_direction_degrees: float = -22.5
