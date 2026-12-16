class_name BiomeConfig
extends EditableConfig
## A biome: the place around the hole, made of one small config per feature. A feature left
## empty is hidden. Each part sends its own changed; swapping a whole part sends this config's
## changed, so whoever listens to the old part picks up the new one. ARC-04, SCN-05, SCN-06,
## ART-01.

## The background behind the hole.
@export var sky: SkyConfig
## The painted tones of the faces.
@export var ambient: AmbientConfig
## The darkening of walls towards their base.
@export var depth: DepthConfig
## The sun's place in the sky and its shadows on the floors.
@export var sun: SunConfig
## The colours of the hole's surfaces.
@export var palette: PaletteConfig
## The fog below the hole.
@export var fog: FogConfig
