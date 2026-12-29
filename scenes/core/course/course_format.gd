class_name CourseFormat
extends JsonFormat
## The format of a course file: one JSON text a person or an agent can read and write by hand,
## with one course level per line and one line for each way into it. A way says the course
## level it comes from and, under "when", its conditions, each by its kind and its values.
## CRS-04.
##
## [codeblock]
## {
##   "version": 1,
##   "name": "Journey",
##   "levels": [
##     { "id": "stair", "level": "tower_stair" },
##     { "id": "stair_hard", "level": "tower_stair_5", "from": [
##       { "id": "stair", "when": [{ "kind": "shots_at_most", "shots": 3 }] }
##     ] },
##     { "id": "last_light", "level": "last_light", "from": [
##       { "id": "stair" },
##       { "id": "stair_hard" }
##     ] }
##   ]
## }
## [/codeblock]
##
## The kinds of condition are "failed", "shots_at_most" with its "shots", and "time_at_most"
## with its "seconds". A text that breaks the format is refused whole, with a reason. Not
## checked: ways that lead back to an earlier level, course levels out of reach, and whether
## the levels exist.

## The version of the format this code writes and reads.
const VERSION: int = 1
## The longest name of a course.
const MAX_NAME_LENGTH: int = 64
## The most course levels a course may have.
const MAX_LEVELS: int = 256
## The most conditions a way may have.
const MAX_CONDITIONS: int = 8
## The most shots a condition may ask for.
const MAX_SHOTS: int = 1000
## The longest time a condition may ask for, in seconds.
const MAX_SECONDS: float = 3600.0

const _FAILED: String = "failed"
const _SHOTS_AT_MOST: String = "shots_at_most"
const _TIME_AT_MOST: String = "time_at_most"
const _COURSE_KEYS: Array[String] = ["version", "name", "levels"]
const _LEVEL_KEYS: Array[String] = ["id", "level", "from"]
const _WAY_KEYS: Array[String] = ["id", "when"]


## Returns a course as the text of its file.
func _to_text(value: Variant) -> String:
	if value is not Course:
		return ""
	var course: Course = value
	var lines := PackedStringArray()
	lines.append("{")
	lines.append('\t"version": %d,' % VERSION)
	lines.append('\t"name": %s,' % JSON.stringify(course.name))
	lines.append('\t"levels": [')
	for index: int in course.levels.size():
		var comma: String = "" if index == course.levels.size() - 1 else ","
		lines.append_array(_level_lines(course.levels[index], comma))
	lines.append("\t]")
	lines.append("}")
	return "\n".join(lines) + "\n"


static func _level_lines(course_level: CourseLevel, comma: String) -> PackedStringArray:
	var lines := PackedStringArray()
	var start: String = (
		'\t\t{ "id": %s, "level": %s' % [_id_text(course_level.id), _id_text(course_level.level)]
	)
	if course_level.ways_in.is_empty():
		lines.append("%s }%s" % [start, comma])
		return lines
	lines.append('%s, "from": [' % start)
	for index: int in course_level.ways_in.size():
		var way_comma: String = "" if index == course_level.ways_in.size() - 1 else ","
		lines.append("\t\t\t%s%s" % [_way_text(course_level.ways_in[index]), way_comma])
	lines.append("\t\t] }%s" % comma)
	return lines


static func _way_text(way: CourseTransition) -> String:
	if way.conditions.is_empty():
		return '{ "id": %s }' % _id_text(way.from)
	var conditions: String = ", ".join(way.conditions.map(_condition_text))
	return '{ "id": %s, "when": [%s] }' % [_id_text(way.from), conditions]


## Returns a condition as text. One of a kind the format does not know is written as null,
## which is refused when read, so a course with it is not saved.
static func _condition_text(condition: CourseLevelTransitionCondition) -> String:
	if condition is FailedTransitionCondition:
		return '{ "kind": "%s" }' % _FAILED
	if condition is ShotsAtMostTransitionCondition:
		var by_shots: ShotsAtMostTransitionCondition = condition
		return '{ "kind": "%s", "shots": %d }' % [_SHOTS_AT_MOST, by_shots.shots]
	if condition is TimeAtMostTransitionCondition:
		var by_time: TimeAtMostTransitionCondition = condition
		return '{ "kind": "%s", "seconds": %s }' % [_TIME_AT_MOST, JSON.stringify(by_time.seconds)]
	return "null"


static func _id_text(id: StringName) -> String:
	return JSON.stringify(String(id))


func _read(source: Dictionary) -> Parsed:
	if _has_unknown_key(source, _COURSE_KEYS):
		return Parsed.refused("A course holds only %s." % ", ".join(_COURSE_KEYS))
	if _whole(source.get("version")) != VERSION:
		return Parsed.refused("Only version %d is understood." % VERSION)
	var name: Variant = source.get("name", "")
	if name is not String or str(name).length() > MAX_NAME_LENGTH:
		return Parsed.refused("name is a text of at most %d characters." % MAX_NAME_LENGTH)
	var course := Course.new()
	course.name = name
	var reason: String = _read_levels(source.get("levels"), course)
	if reason.is_empty():
		reason = _reason_of_a_lost_way(course)
	return Parsed.of(course) if reason.is_empty() else Parsed.refused(reason)


func _read_levels(data: Variant, course: Course) -> String:
	var entries: Array = data if data is Array else []
	if data is not Array or entries.size() > MAX_LEVELS:
		return "levels is a list of at most %d course levels." % MAX_LEVELS
	var ids: Dictionary[StringName, bool] = {}
	for entry: Variant in entries:
		var source: Dictionary = entry if entry is Dictionary else {}
		var id: StringName = _id_in(source, "id")
		if id.is_empty() or _has_unknown_key(source, _LEVEL_KEYS):
			return (
				"Course level %d: it is an object with an id, and holds only %s."
				% [course.levels.size() + 1, ", ".join(_LEVEL_KEYS)]
			)
		if ids.has(id):
			return "Two course levels are called %s." % id
		ids[id] = true
		var course_level := CourseLevel.new(id, _id_in(source, "level"))
		if course_level.level.is_empty():
			return "%s: level is the id of a level." % id
		var reason: String = _read_ways(source.get("from", []), course_level)
		if not reason.is_empty():
			return "%s: %s" % [id, reason]
		course.levels.append(course_level)
	return ""


func _read_ways(data: Variant, course_level: CourseLevel) -> String:
	# A level has at most one way from each course level.
	var entries: Array = data if data is Array else []
	if data is not Array or entries.size() > MAX_LEVELS:
		return "from is a list of at most %d ways." % MAX_LEVELS
	for entry: Variant in entries:
		var source: Dictionary = entry if entry is Dictionary else {}
		var from: StringName = _id_in(source, "id")
		if from.is_empty() or _has_unknown_key(source, _WAY_KEYS):
			return (
				"a way is an object with the id of a course level, and holds only %s."
				% ", ".join(_WAY_KEYS)
			)
		if course_level.way_from(from) != null:
			return "two ways come from %s." % from
		var way := CourseTransition.new(from)
		var reason: String = _read_conditions(source.get("when", []), way)
		if not reason.is_empty():
			return "from %s, %s" % [from, reason]
		course_level.ways_in.append(way)
	return ""


func _read_conditions(data: Variant, way: CourseTransition) -> String:
	var entries: Array = data if data is Array else []
	if data is not Array or entries.size() > MAX_CONDITIONS:
		return "when is a list of at most %d conditions." % MAX_CONDITIONS
	for entry: Variant in entries:
		var source: Dictionary = entry if entry is Dictionary else {}
		var parsed: Parsed = _read_condition(source)
		if parsed.value == null:
			return parsed.error
		way.conditions.append(parsed.value)
	return ""


func _read_condition(source: Dictionary) -> Parsed:
	match source.get("kind"):
		_FAILED:
			if _has_unknown_key(source, ["kind"]):
				return Parsed.refused("%s holds only its kind." % _FAILED)
			return Parsed.of(FailedTransitionCondition.new())
		_SHOTS_AT_MOST:
			return _read_shots_at_most(source)
		_TIME_AT_MOST:
			return _read_time_at_most(source)
		_:
			var kinds: String = "%s, %s or %s" % [_FAILED, _SHOTS_AT_MOST, _TIME_AT_MOST]
			return Parsed.refused("the kind of a condition is %s." % kinds)


func _read_shots_at_most(source: Dictionary) -> Parsed:
	var shots: int = _whole(source.get("shots"))
	if shots < 1 or shots > MAX_SHOTS or _has_unknown_key(source, ["kind", "shots"]):
		var allowed: String = "a whole number from 1 to %d" % MAX_SHOTS
		return Parsed.refused("%s holds only shots, %s." % [_SHOTS_AT_MOST, allowed])
	return Parsed.of(ShotsAtMostTransitionCondition.new(shots))


func _read_time_at_most(source: Dictionary) -> Parsed:
	var seconds: float = _number(source.get("seconds"))
	var is_in_range: bool = seconds > 0.0 and seconds <= MAX_SECONDS
	if not is_in_range or _has_unknown_key(source, ["kind", "seconds"]):
		var allowed: String = "a number over 0 and up to %d" % int(MAX_SECONDS)
		return Parsed.refused("%s holds only seconds, %s." % [_TIME_AT_MOST, allowed])
	return Parsed.of(TimeAtMostTransitionCondition.new(seconds))


## Returns why a way comes from nowhere: a course level the course does not have.
func _reason_of_a_lost_way(course: Course) -> String:
	var ids: Array = course.levels.map(
		func(course_level: CourseLevel) -> StringName: return course_level.id
	)
	for course_level: CourseLevel in course.levels:
		for way: CourseTransition in course_level.ways_in:
			if way.from not in ids:
				return "%s: there is no course level %s to come from." % [course_level.id, way.from]
	return ""


## Returns the id under [param key], or an empty one when it is not an id.
func _id_in(source: Dictionary, key: String) -> StringName:
	var value: Variant = source.get(key)
	if value is not String:
		return &""
	var id: String = value
	return StringName(id) if StorageId.is_valid(id) else &""


## Returns [param value] as a number, or 0 when it is not one: no condition asks for 0.
func _number(value: Variant) -> float:
	if value is int or value is float:
		var number: float = value
		return number
	return 0.0
