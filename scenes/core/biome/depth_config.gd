class_name DepthConfig
extends EditableConfig
## The depth of a biome: walls darken softly as they go down, which sets the hole on its base.
## Floors keep their colour. In the references most walls are flat, and only tall walls, or
## walls that meet the ground, darken towards their base. SCN-05, ART-01, REF-01.

## How much the walls darken: 0 leaves every wall flat.
@export_range(0.0, 1.0, 0.01) var strength: float = 0.5
## Tone a wall reaches at the bottom, at full strength. It multiplies the wall's colour.
@export var tint: Color = Color("#8C8FC4")
## Height in the world where the darkening starts. Walls above it are flat.
@export_range(-20.0, 20.0, 0.05, "suffix:m") var top_height: float = 0.0
## Distance below the start over which a wall reaches the full tone.
@export_range(0.1, 40.0, 0.1, "suffix:m") var distance: float = 6.0
