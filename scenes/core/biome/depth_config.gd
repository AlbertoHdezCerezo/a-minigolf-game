class_name DepthConfig
extends EditableConfig
## The depth of a biome: the sides of the blocks blend very slightly into one deep colour as
## they go down, so a tall face never looks flat. Faces that point up, and the border walls,
## keep their colour. SCN-05, ART-01, REF-01.

## How far a side blends into the deep colour at the bottom: 0 leaves every side flat.
@export_range(0.0, 1.0, 0.01) var strength: float = 0.16
## The deep colour the sides blend into.
@export var color: Color = Color("#4A4470")
## Height in the world where the blend starts. Sides above it are flat.
@export_range(-20.0, 20.0, 0.05, "suffix:m") var top_height: float = 0.0
## Distance below the start over which a side reaches the full blend.
@export_range(0.1, 40.0, 0.1, "suffix:m") var distance: float = 6.0
