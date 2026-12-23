class_name LevelEnvironmentConfig
extends EditableConfig
## The environment of a level, whatever biome it is shown in: what depends on the shape of the
## hole, not on the place around it. Made of one small config per feature; a feature left empty
## is left out. Each part sends its own changed; swapping a whole part sends this config's
## changed, so whoever listens to the old part picks up the new one. SCN-05, ART-01, ARC-10.

## Where the sun stands, and its shadows.
@export var sun: SunConfig
## Where the wind blows, and how hard.
@export var wind: WindConfig
