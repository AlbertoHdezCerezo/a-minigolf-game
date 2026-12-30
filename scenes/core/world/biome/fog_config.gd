class_name FogConfig
extends EditableConfig
## The fog of a biome, which fades the blocks under the hole into the sky behind them, so the
## hole floats. It has no colour of its own: at every point of the screen it takes the sky's.
## SCN-06, REF-03.

## How much the fog hides at its bottom: 0 hides nothing.
@export_range(0.0, 1.0, 0.01) var strength: float = 1.0
## World height where the fog starts. Keep it above the bottom: below it, the fog becomes
## a hard edge.
@export_range(-50.0, 50.0, 0.01, "suffix:m") var top: float = -2.0
## World height where the fog is complete.
@export_range(-50.0, 50.0, 0.01, "suffix:m") var bottom: float = -10.0
