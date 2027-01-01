class_name CourseProgressFormat
extends JsonFormat
## The format of a course's progress: one JSON text with a line for each level that is over, in the
## order played, and one for the level being played. That one also says where the ball lies and the
## replay so far, as [LevelReplayFormat] writes it. A field left out has its usual value; a wrong
## one refuses the whole text, with a reason. SAVE-01, SAVE-03.
##
## [codeblock]
## {
##   "version": 2,
##   "results": [
##     { "id": "stair", "completed": true, "shots": 2, "seconds": 14.5, "score": 1160 }
##   ],
##   "current": { "id": "dusk", "shots": 1, "seconds": 6.0, "ball": [0.1, 0.8, 0.3],
##     "replay": { "hole": "9e107d9d372bb6826bd81d3542a419d6", "shots": [] } }
## }
## [/codeblock]
##
## A file of version 1, from before there were replays, is still read. It has one list, "levels",
## whose lines say their "state": one that is over becomes a result without a score, and the one
## being played brings its "hole" and its "best_shot" as a replay of that one shot.

## The version of the format this code writes.
const VERSION: int = 2
## The most levels a run may have.
const MAX_LEVELS: int = 1024
## The longest time of a level, in seconds.
const MAX_SECONDS: float = 1.0e9
## The furthest the ball may lie from the middle of the hole along an axis, in metres.
const MAX_DISTANCE: float = 1.0e4

const _KEYS: Array[String] = ["version", "results", "current"]
const _RESULT_KEYS: Array[String] = ["id", "completed", "shots", "seconds", "score"]
const _CURRENT_KEYS: Array[String] = ["id", "shots", "seconds", "ball", "replay"]
const _OLD_VERSION: int = 1
const _OLD_KEYS: Array[String] = ["version", "levels"]
const _OLD_LEVEL_KEYS: Array[String] = [
	"id", "state", "shots", "seconds", "ball", "hole", "best_shot"
]
const _OLD_PLAYING: String = "playing"
const _OLD_STATES: Array[String] = [_OLD_PLAYING, "completed", "failed"]

var _replay_format := LevelReplayFormat.new(
	LevelProgress.MAX_REPLAY_SHOTS, LevelProgress.MAX_REPLAY_POINTS
)


## Returns the progress of a course as the text of its file.
func _to_text(value: Variant) -> String:
	if value is not CourseProgress:
		return ""
	var progress: CourseProgress = value
	var results := PackedStringArray()
	for id: StringName in progress.results.levels:
		results.append("\t\t" + _line_of(_result_values(id, progress.results.levels[id])))
	var parts := PackedStringArray(['\t"version": %d' % VERSION])
	if results.is_empty():
		parts.append('\t"results": []')
	else:
		parts.append('\t"results": [\n%s\n\t]' % ",\n".join(results))
	if progress.current != null:
		parts.append('\t"current": %s' % _line_of(_current_values(progress.current)))
	return "{\n%s\n}\n" % ",\n".join(parts)


func _line_of(values: Dictionary) -> String:
	return JSON.stringify(values, "", false)


func _result_values(id: StringName, result: LevelResult) -> Dictionary:
	return {
		"id": String(id),
		"completed": result.is_completed,
		"shots": result.shots,
		"seconds": result.seconds,
		"score": result.score,
	}


## A replay too long to be read again is left out, with the place of the ball in its hole: the
## level then goes on from its tee.
func _current_values(level: LevelProgress) -> Dictionary:
	var values: Dictionary = {
		"id": String(level.course_level),
		"shots": level.shots,
		"seconds": level.seconds,
	}
	if level.replay != null and LevelProgress.can_take(level.replay):
		var ball: Vector3 = level.ball_position
		values["ball"] = [ball.x, ball.y, ball.z]
		values["replay"] = _replay_format.values_of(level.replay)
	return values


func _read(source: Dictionary) -> Parsed:
	var version: int = _whole(source.get("version"))
	if version == _OLD_VERSION:
		return _read_old(source)
	if version != VERSION:
		return Parsed.refused("Only versions %d and %d are understood." % [_OLD_VERSION, VERSION])
	return _read_run(source)


func _read_run(source: Dictionary) -> Parsed:
	if _has_unknown_key(source, _KEYS):
		return Parsed.refused("The progress of a course holds only %s." % ", ".join(_KEYS))
	var data: Variant = source.get("results", [])
	var entries: Array = data if data is Array else []
	if data is not Array or entries.size() > MAX_LEVELS:
		return Parsed.refused("results is a list of at most %d levels." % MAX_LEVELS)
	var progress := CourseProgress.new()
	for entry: Variant in entries:
		var reason: String = _read_result(entry, progress.results)
		if not reason.is_empty():
			return Parsed.refused("Result %d: %s" % [progress.results.levels.size() + 1, reason])
	if source.has("current"):
		var current: Parsed = _read_current(source["current"])
		if current.value == null:
			return Parsed.refused("current: %s" % current.error)
		progress.current = current.value
	return Parsed.of(progress)


## Reads one result from [param entry] into [param results]. Returns why it was refused, or an
## empty text.
func _read_result(entry: Variant, results: CourseResult) -> String:
	var source: Dictionary = entry if entry is Dictionary else {}
	var id: StringName = _id_in(source, "id")
	if id.is_empty() or _has_unknown_key(source, _RESULT_KEYS):
		return "it is an object with an id, and holds only %s." % ", ".join(_RESULT_KEYS)
	var is_completed: Variant = source.get("completed", false)
	if is_completed is not bool:
		return "completed is true or false."
	var score: int = _whole(source.get("score", 0))
	if score < 0:
		return "score is a whole number, 0 or more."
	var reason: String = _reason_against_count(source)
	if not reason.is_empty():
		return reason
	var completed: bool = is_completed
	results.put(id, LevelResult.new(_shots_in(source), _seconds_in(source), completed, score))
	return ""


func _read_current(data: Variant) -> Parsed:
	var source: Dictionary = data if data is Dictionary else {}
	var level := LevelProgress.new(_id_in(source, "id"))
	if level.course_level.is_empty() or _has_unknown_key(source, _CURRENT_KEYS):
		return Parsed.refused(
			"it is an object with an id, and holds only %s." % ", ".join(_CURRENT_KEYS)
		)
	var reason: String = _reason_against_count(source)
	if not reason.is_empty():
		return Parsed.refused(reason)
	level.shots = _shots_in(source)
	level.seconds = _seconds_in(source)
	if source.has("ball") or source.has("replay"):
		var replay: Parsed = _replay_format.replay_of(source.get("replay"))
		if replay.value == null:
			return Parsed.refused("replay: %s" % replay.error)
		level.replay = replay.value
		reason = _read_ball(source, level)
	return Parsed.refused(reason) if not reason.is_empty() else Parsed.of(level)


## Returns why the shots and the seconds of [param source] are refused, or an empty text.
func _reason_against_count(source: Dictionary) -> String:
	if _whole(source.get("shots", 0)) < 0:
		return "shots is a whole number, 0 or more."
	if not _is_number_within(source.get("seconds", 0.0), 0.0, MAX_SECONDS):
		return "seconds is a number, 0 or more."
	return ""


func _shots_in(source: Dictionary) -> int:
	return _whole(source.get("shots", 0))


func _seconds_in(source: Dictionary) -> float:
	return _number(source.get("seconds", 0.0))


func _read_ball(source: Dictionary, level: LevelProgress) -> String:
	var data: Variant = source.get("ball")
	var place: Array = data if data is Array else []
	var is_place: bool = (
		place.size() == 3 and place.all(_is_number_within.bind(-MAX_DISTANCE, MAX_DISTANCE))
	)
	if not is_place:
		return "ball is a list of three numbers: x, y and z."
	level.ball_position = Vector3(_number(place[0]), _number(place[1]), _number(place[2]))
	return ""


## Reads a file of version 1: the levels played, in order, each with its state.
func _read_old(source: Dictionary) -> Parsed:
	if _has_unknown_key(source, _OLD_KEYS):
		return Parsed.refused("The progress of a course holds only %s." % ", ".join(_OLD_KEYS))
	var data: Variant = source.get("levels", [])
	var entries: Array = data if data is Array else []
	if data is not Array or entries.size() > MAX_LEVELS:
		return Parsed.refused("levels is a list of at most %d levels." % MAX_LEVELS)
	var progress := CourseProgress.new()
	for index: int in entries.size():
		var entry: Variant = entries[index]
		var level_source: Dictionary = entry if entry is Dictionary else {}
		var reason: String = _read_old_level(level_source, progress, index == entries.size() - 1)
		if not reason.is_empty():
			return Parsed.refused("Level %d: %s" % [index + 1, reason])
	return Parsed.of(progress)


## Reads one level of a file of version 1 into [param progress]: a result when it is over, and
## the level being played when it is the last one and is not.
func _read_old_level(source: Dictionary, progress: CourseProgress, is_last: bool) -> String:
	var id: StringName = _id_in(source, "id")
	if id.is_empty() or _has_unknown_key(source, _OLD_LEVEL_KEYS):
		return "it is an object with an id, and holds only %s." % ", ".join(_OLD_LEVEL_KEYS)
	var state: Variant = source.get("state", _OLD_PLAYING)
	if state is not String or not _OLD_STATES.has(state):
		return "state is %s." % ", ".join(_OLD_STATES)
	var reason: String = _reason_against_count(source)
	if not reason.is_empty():
		return reason
	var level := LevelProgress.new(id)
	level.shots = _shots_in(source)
	level.seconds = _seconds_in(source)
	reason = _read_old_replay(source, level)
	if not reason.is_empty():
		return reason
	if state != _OLD_PLAYING:
		var is_completed: bool = state == "completed"
		progress.results.put(id, LevelResult.new(level.shots, level.seconds, is_completed))
	elif is_last:
		progress.current = level
	return ""


## The hole the ball lies in and the best shot so far become a replay of that one shot, which is
## not whole (ARC-41).
func _read_old_replay(source: Dictionary, level: LevelProgress) -> String:
	var shots: Array[Variant] = []
	if source.has("best_shot"):
		shots.append(source["best_shot"])
	if not source.has("ball") and not source.has("hole"):
		# Read all the same, so a wrong one is refused as it was.
		return _replay_format.replay_of({"hole": "", "shots": shots}).error
	var replay: Parsed = _replay_format.replay_of({"hole": source.get("hole"), "shots": shots})
	if replay.value == null:
		return replay.error
	level.replay = replay.value
	return _read_ball(source, level)
