class_name LevelGameModeFormat
extends JsonFormat
## A [LevelGameMode] as the JSON object a level file holds, and back: its title, its
## description, and its rules and constraints, each by its kind and its values. Rules left out
## are those of a new mode, and constraints left out are none. LVL-07, RULE-06.
##
## [codeblock]
## {
##   "title": "Quick five",
##   "description": "Hole out in five shots and a minute.",
##   "rules": [{ "kind": "hole_out" }],
##   "constraints": [
##     { "kind": "shot_limit", "shots": 5 },
##     { "kind": "time_limit", "seconds": 60 }
##   ]
## }
## [/codeblock]
##
## Refused, with a reason: what would end a level before its first shot, which is no rules at
## all, no shots or no time; and a kind or a value it does not know.

## The longest title of a mode.
const MAX_TITLE_LENGTH: int = 64
## The longest description of a mode.
const MAX_DESCRIPTION_LENGTH: int = 256
## The most rules, and the most constraints, a mode may have.
const MAX_CONDITIONS: int = 8
## The most shots a limit may allow.
const MAX_SHOTS: int = 1000
## The longest time a limit may allow, in seconds.
const MAX_SECONDS: float = 3600.0

const _HOLE_OUT: String = "hole_out"
const _SHOT_LIMIT: String = "shot_limit"
const _TIME_LIMIT: String = "time_limit"
const _KEYS: Array[String] = ["title", "description", "rules", "constraints"]


## Returns [param mode] as a file holds it. A rule or a constraint of a kind the format does not
## know is null, which is refused when read, so a mode with it is not saved.
func values_of(mode: LevelGameMode) -> Dictionary:
	return {
		"title": mode.title,
		"description": mode.description,
		"rules": mode.rules.map(_rule_values),
		"constraints": mode.constraints.map(_constraint_values),
	}


## Reads a mode from [param data], as a file holds it.
func mode_of(data: Variant) -> Parsed:
	if data is not Dictionary:
		return Parsed.refused("it is an object.")
	var source: Dictionary = data
	return _read(source)


static func _rule_values(rule: GameRule) -> Variant:
	return {"kind": _HOLE_OUT} if rule is HoleOutRule else null


static func _constraint_values(constraint: GameConstraint) -> Variant:
	if constraint is ShotLimit:
		var by_shots: ShotLimit = constraint
		return {"kind": _SHOT_LIMIT, "shots": by_shots.shots}
	if constraint is TimeLimit:
		var by_time: TimeLimit = constraint
		return {"kind": _TIME_LIMIT, "seconds": by_time.seconds}
	return null


func _read(source: Dictionary) -> Parsed:
	if _has_unknown_key(source, _KEYS):
		return Parsed.refused("it holds only %s." % ", ".join(_KEYS))
	var title: Variant = source.get("title", "")
	if title is not String or str(title).length() > MAX_TITLE_LENGTH:
		return Parsed.refused("title is a text of at most %d characters." % MAX_TITLE_LENGTH)
	var description: Variant = source.get("description", "")
	if description is not String or str(description).length() > MAX_DESCRIPTION_LENGTH:
		return Parsed.refused(
			"description is a text of at most %d characters." % MAX_DESCRIPTION_LENGTH
		)
	var mode := LevelGameMode.new()
	mode.title = title
	mode.description = description
	var reason: String = ""
	if source.has("rules"):
		reason = _read_rules(source["rules"], mode)
	if reason.is_empty():
		reason = _read_constraints(source.get("constraints", []), mode)
	return Parsed.of(mode) if reason.is_empty() else Parsed.refused(reason)


func _read_rules(data: Variant, mode: LevelGameMode) -> String:
	var entries: Array = data if data is Array else []
	if entries.is_empty() or entries.size() > MAX_CONDITIONS:
		return "rules is a list of 1 to %d rules." % MAX_CONDITIONS
	mode.rules.clear()
	for entry: Variant in entries:
		var source: Dictionary = entry if entry is Dictionary else {}
		if str(source.get("kind")) != _HOLE_OUT or _has_unknown_key(source, ["kind"]):
			return "a rule holds only its kind, which is %s." % _HOLE_OUT
		mode.rules.append(HoleOutRule.new())
	return ""


func _read_constraints(data: Variant, mode: LevelGameMode) -> String:
	var entries: Array = data if data is Array else []
	if data is not Array or entries.size() > MAX_CONDITIONS:
		return "constraints is a list of at most %d constraints." % MAX_CONDITIONS
	for entry: Variant in entries:
		var source: Dictionary = entry if entry is Dictionary else {}
		var parsed: Parsed = _read_constraint(source)
		if parsed.value == null:
			return parsed.error
		mode.constraints.append(parsed.value)
	return ""


func _read_constraint(source: Dictionary) -> Parsed:
	match source.get("kind"):
		_SHOT_LIMIT:
			return _read_shot_limit(source)
		_TIME_LIMIT:
			return _read_time_limit(source)
		_:
			var kinds: String = "%s or %s" % [_SHOT_LIMIT, _TIME_LIMIT]
			return Parsed.refused("the kind of a constraint is %s." % kinds)


func _read_shot_limit(source: Dictionary) -> Parsed:
	var shots: int = _whole(source.get("shots"))
	if shots < 1 or shots > MAX_SHOTS or _has_unknown_key(source, ["kind", "shots"]):
		var allowed: String = "a whole number from 1 to %d" % MAX_SHOTS
		return Parsed.refused("%s holds only shots, %s." % [_SHOT_LIMIT, allowed])
	return Parsed.of(ShotLimit.new(shots))


func _read_time_limit(source: Dictionary) -> Parsed:
	var seconds: float = _number(source.get("seconds"))
	var is_in_range: bool = seconds > 0.0 and seconds <= MAX_SECONDS
	if not is_in_range or _has_unknown_key(source, ["kind", "seconds"]):
		var allowed: String = "a number over 0 and up to %d" % int(MAX_SECONDS)
		return Parsed.refused("%s holds only seconds, %s." % [_TIME_LIMIT, allowed])
	return Parsed.of(TimeLimit.new(seconds))
