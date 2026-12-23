class_name AmbientConfig
extends EditableConfig
## The ambient light of a biome, painted rather than computed: every face takes a tone from
## the way it points, as in Monument Valley. A tone multiplies the surface's own colour, so
## white leaves it as it is. Which walls face the sun, and where its shadows fall, is the
## level's (SunConfig). SCN-05, ART-01, REF-01.

## Tone of the faces that point up.
@export var top_tint: Color = Color.WHITE
## Tone of the walls that face the sun.
@export var light_side_tint: Color = Color("#C4C5F5")
## Tone of the walls that face away from the sun, and of faces that point down.
@export var shade_side_tint: Color = Color("#99A0E9")
## Tone of a floor in the sun's shadow.
@export var shadow_tint: Color = Color("#6C73A6")
