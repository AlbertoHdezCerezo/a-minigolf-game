class_name AmbientConfig
extends EditableConfig
## The ambient light of a biome: a soft fill that tints each face by the way it points, which
## gives the sides of the blocks their tones. SCN-05, ART-01.

## Light reaching faces that point up.
@export var above_color: Color = Color("#D3D5E4")
## Light reaching faces that point down. A wall gets an even mix of the two.
@export var below_color: Color = Color("#5C62D1")
