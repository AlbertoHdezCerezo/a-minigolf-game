class_name LevelEnvironmentConfig
extends EditableConfig
## The environment of a level, whatever biome it is shown in: what depends on the shape of the
## hole, not on the place around it. Made of one small config per feature; a feature left empty
## is left out. Each part sends its own changed; swapping a whole part sends this config's
## changed, so whoever listens to the old part picks up the new one. SCN-05, ART-01, ARC-10.

## The features an environment can have, by the name of their setting here, which is also the
## name of their section in a level's file (LVL-08). A new feature is an export and a line here.
const PARTS: Dictionary[StringName, GDScript] = {
	&"sun": preload("res://scenes/core/world/level_environment/sun_config.gd"),
	&"wind": preload("res://scenes/core/world/level_environment/wind_config.gd"),
}

## Where the sun stands, and its shadows.
@export var sun: SunConfig
## Where the wind blows, and how hard.
@export var wind: WindConfig


## Returns an environment with the parts of this one, and those of [param usual] for the ones
## it leaves out (LVL-08).
func completed_with(usual: LevelEnvironmentConfig) -> LevelEnvironmentConfig:
	var whole := LevelEnvironmentConfig.new()
	for part: StringName in PARTS:
		var own: EditableConfig = get(part)
		whole.set(part, own if own != null else usual.get(part))
	return whole
