class_name AmbientConfig
extends EditableConfig
## The ambient light of a biome, painted rather than computed, as in Monument Valley. The
## colours of the faces are the palette's (PaletteConfig); this holds the tone of the
## shadows. Which sides face the sun, and where its shadows fall, is the level's (SunConfig).
## SCN-05, ART-01, REF-01.

## Tone of a floor in the sun's shadow. It multiplies the floor's colour. A shadow on the
## water takes the palette's colour of the reflections instead.
@export var shadow_tint: Color = Color("#6C73A6")
