class_name FogConfig
extends EditableConfig
## The fog of a biome, which fades the blocks under the hole into the sky. SCN-06.

## Colour of the fog, close to the sky's so the blocks fade into it.
@export var color: Color = Color("#3A3647")
## World height where the fog starts.
@export_range(-50.0, 50.0, 0.01, "suffix:m") var top: float = 0.0
## World height where the fog is complete.
@export_range(-50.0, 50.0, 0.01, "suffix:m") var bottom: float = -2.0
