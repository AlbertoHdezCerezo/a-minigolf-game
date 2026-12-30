class_name LevelFormat
extends JsonFormat
## The format of a level file: one JSON text a person or an agent can read and write by hand.
## Only the version and the hole are needed; what is left out is as in a new [Level]. LVL-07,
## LVL-08, LVL-09, LVL-10, ARC-27.
##
## [codeblock]
## {
##   "version": 1,
##   "name": "Stair at dusk",
##   "hole": "tower_stair",
##   "difficulty": 2,
##   "par": 2,
##   "target_seconds": 20,
##   "biome": "garden_at_dusk",
##   "locked": true,
##   "environment": { "wind": { "direction_degrees": 90, "strength": 0.6 } },
##   "mode": {
##     "title": "Five shots",
##     "constraints": [{ "kind": "shot_limit", "shots": 5 }]
##   }
## }
## [/codeblock]
##
## The environment has one section for each of LevelEnvironmentConfig.PARTS, with the settings
## of that part's config by name. What the mode holds is [LevelGameModeFormat]'s business. A
## text that breaks the format is refused whole, with a reason. Not checked: whether the hole
## and the biome exist.

## The version of the format this code writes and reads.
const VERSION: int = 1
## How hard the hardest level is; the easiest is 1.
const MAX_DIFFICULTY: int = 5
## The highest par, and the longest target time, in seconds.
const MAX_PAR: int = 100
const MAX_TARGET_SECONDS: float = 3600.0

const _KEYS: Array[String] = [
	"version",
	"name",
	"hole",
	"difficulty",
	"par",
	"target_seconds",
	"biome",
	"locked",
	"environment",
	"mode",
]

var _mode_format := LevelGameModeFormat.new()


## Returns a level as the text of its file. A biome or a part of the environment it has none of
## is left out.
func _to_text(value: Variant) -> String:
	if value is not Level:
		return ""
	var level: Level = value
	var data: Dictionary = {
		"version": VERSION,
		"name": level.name,
		"hole": String(level.hole),
		"difficulty": level.difficulty,
		"par": level.par,
		"target_seconds": level.target_seconds,
	}
	if not level.biome.is_empty():
		data["biome"] = String(level.biome)
	data["locked"] = level.is_locked
	var environment: Dictionary = _environment_values(level.environment)
	if not environment.is_empty():
		data["environment"] = environment
	data["mode"] = _mode_format.values_of(level.mode)
	return JSON.stringify(data, "  ", false) + "\n"


static func _environment_values(environment: LevelEnvironmentConfig) -> Dictionary:
	var values: Dictionary = {}
	if environment == null:
		return values
	for name: StringName in LevelEnvironmentConfig.PARTS:
		var part: EditableConfig = environment.get(name)
		if part != null:
			values[String(name)] = ConfigValues.of(part)
	return values


func _read(source: Dictionary) -> Parsed:
	if _has_unknown_key(source, _KEYS):
		return Parsed.refused("A level holds only %s." % ", ".join(_KEYS))
	if _whole(source.get("version")) != VERSION:
		return Parsed.refused("Only version %d is understood." % VERSION)
	var level := Level.new()
	var reason: String = _read_settings(source, level)
	if reason.is_empty():
		reason = _read_good_play(source, level)
	if reason.is_empty():
		reason = _read_environment(source.get("environment", {}), level)
	if not reason.is_empty():
		return Parsed.refused(reason)
	var mode: Parsed = _mode_format.mode_of(source.get("mode", {}))
	if mode.value == null:
		return Parsed.refused("mode: %s" % mode.error)
	level.mode = mode.value
	return Parsed.of(level)


func _read_settings(source: Dictionary, level: Level) -> String:
	var name: Variant = source.get("name", "")
	if name is not String or str(name).length() > MAX_NAME_LENGTH:
		return "name is a text of at most %d characters." % MAX_NAME_LENGTH
	level.name = name
	level.hole = _id_in(source, "hole")
	if level.hole.is_empty():
		return "hole is the id of a hole."
	level.difficulty = _whole(source.get("difficulty", level.difficulty))
	if level.difficulty < 1 or level.difficulty > MAX_DIFFICULTY:
		return "difficulty is a whole number from 1 to %d." % MAX_DIFFICULTY
	level.biome = _id_in(source, "biome")
	if source.has("biome") and level.biome.is_empty():
		return "biome is the id of a biome."
	var is_locked: Variant = source.get("locked", false)
	if is_locked is not bool:
		return "locked is true or false."
	level.is_locked = is_locked
	return ""


## What a play is measured by (LVL-10).
func _read_good_play(source: Dictionary, level: Level) -> String:
	level.par = _whole(source.get("par", level.par))
	if level.par < 1 or level.par > MAX_PAR:
		return "par is a whole number from 1 to %d." % MAX_PAR
	var target: Variant = source.get("target_seconds", level.target_seconds)
	if not _is_number_within(target, 1.0, MAX_TARGET_SECONDS):
		return "target_seconds is a number from 1 to %d." % int(MAX_TARGET_SECONDS)
	level.target_seconds = target
	return ""


func _read_environment(data: Variant, level: Level) -> String:
	if data is not Dictionary:
		return "environment is an object."
	var sections: Dictionary = data
	if sections.is_empty():
		return ""
	level.environment = LevelEnvironmentConfig.new()
	for key: Variant in sections:
		var name := StringName(str(key))
		if not LevelEnvironmentConfig.PARTS.has(name):
			var names: String = ", ".join(LevelEnvironmentConfig.PARTS.keys())
			return "environment holds only %s." % names
		if sections[key] is not Dictionary:
			return "%s is an object." % name
		var values: Dictionary = sections[key]
		var part: EditableConfig = LevelEnvironmentConfig.PARTS[name].new()
		var reason: String = ConfigValues.read_into(part, values)
		if not reason.is_empty():
			return "%s: %s" % [name, reason]
		level.environment.set(name, part)
	return ""
