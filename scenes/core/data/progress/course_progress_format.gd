class_name CourseProgressFormat
extends JsonFormat
## The format of a course's progress: one JSON text with a line for each level played, in order.
## A level still being played also says where the ball lies, the fingerprint of the hole that is a
## place in, and the best shot so far, as [ShotRecordingFormat] writes it. A field left out has its
## usual value; a wrong one refuses the whole text, with a reason. SAVE-01, SAVE-03.
##
## [codeblock]
## {
##   "version": 1,
##   "levels": [
##     { "id": "stair", "state": "completed", "shots": 2, "seconds": 14.5 },
##     { "id": "dusk", "state": "playing", "shots": 1, "seconds": 6.0,
##       "ball": [0.1, 0.8, 0.3], "hole": "9e107d9d372bb6826bd81d3542a419d6" }
##   ]
## }
## [/codeblock]

## The version of the format this code writes and reads.
const VERSION: int = 1
## The most levels a run may have.
const MAX_LEVELS: int = 1024
## The longest time of a level, in seconds.
const MAX_SECONDS: float = 1.0e9
## The furthest the ball may lie from the middle of the hole along an axis, in metres.
const MAX_DISTANCE: float = 1.0e4
## The longest fingerprint of a hole.
const MAX_FINGERPRINT_LENGTH: int = 64

const _KEYS: Array[String] = ["version", "levels"]
const _LEVEL_KEYS: Array[String] = ["id", "state", "shots", "seconds", "ball", "hole", "best_shot"]
const _STATES: Dictionary[String, LevelProgress.State] = {
	"playing": LevelProgress.State.PLAYING,
	"completed": LevelProgress.State.COMPLETED,
	"failed": LevelProgress.State.FAILED,
}

var _shot_format := ShotRecordingFormat.new()


## Returns the progress of a course as the text of its file.
func _to_text(value: Variant) -> String:
	if value is not CourseProgress:
		return ""
	var progress: CourseProgress = value
	var lines := PackedStringArray()
	for level: LevelProgress in progress.levels:
		lines.append("\t\t" + JSON.stringify(_values_of(level), "", false))
	return '{\n\t"version": %d,\n\t"levels": [\n%s\n\t]\n}\n' % [VERSION, ",\n".join(lines)]


func _values_of(level: LevelProgress) -> Dictionary:
	var values: Dictionary = {
		"id": String(level.course_level),
		"state": _STATES.find_key(level.state),
		"shots": level.shots,
		"seconds": level.seconds,
	}
	if level.state == LevelProgress.State.PLAYING and not level.hole_fingerprint.is_empty():
		var ball: Vector3 = level.ball_position
		values["ball"] = [ball.x, ball.y, ball.z]
		values["hole"] = level.hole_fingerprint
		if level.best_shot != null and _shot_format.can_hold(level.best_shot):
			values["best_shot"] = _shot_format.values_of(level.best_shot)
	return values


func _read(source: Dictionary) -> Parsed:
	if _has_unknown_key(source, _KEYS):
		return Parsed.refused("The progress of a course holds only %s." % ", ".join(_KEYS))
	if _whole(source.get("version")) != VERSION:
		return Parsed.refused("Only version %d is understood." % VERSION)
	var data: Variant = source.get("levels", [])
	var entries: Array = data if data is Array else []
	if data is not Array or entries.size() > MAX_LEVELS:
		return Parsed.refused("levels is a list of at most %d levels." % MAX_LEVELS)
	var progress := CourseProgress.new()
	for entry: Variant in entries:
		var level_source: Dictionary = entry if entry is Dictionary else {}
		var level := LevelProgress.new(_id_in(level_source, "id"))
		var reason: String = _read_level(level_source, level)
		if not reason.is_empty():
			return Parsed.refused("Level %d: %s" % [progress.levels.size() + 1, reason])
		progress.levels.append(level)
	return Parsed.of(progress)


func _read_level(source: Dictionary, level: LevelProgress) -> String:
	if level.course_level.is_empty() or _has_unknown_key(source, _LEVEL_KEYS):
		return "it is an object with an id, and holds only %s." % ", ".join(_LEVEL_KEYS)
	var state: Variant = source.get("state", "playing")
	if state is not String or not _STATES.has(state):
		return "state is %s." % ", ".join(_STATES.keys())
	level.state = _STATES[state]
	level.shots = _whole(source.get("shots", 0))
	if level.shots < 0:
		return "shots is a whole number, 0 or more."
	if not _is_number_within(source.get("seconds", 0.0), 0.0, MAX_SECONDS):
		return "seconds is a number, 0 or more."
	level.seconds = source.get("seconds", 0.0)
	if source.has("best_shot"):
		var shot: Parsed = _shot_format.recording_of(source["best_shot"])
		if shot.value == null:
			return "best_shot: %s" % shot.error
		level.best_shot = shot.value
	return _read_ball(source, level)


func _read_ball(source: Dictionary, level: LevelProgress) -> String:
	if not source.has("ball") and not source.has("hole"):
		return ""
	var fingerprint: Variant = source.get("hole")
	if fingerprint is not String or str(fingerprint).length() > MAX_FINGERPRINT_LENGTH:
		return "hole is the fingerprint of the hole the ball lies in."
	level.hole_fingerprint = fingerprint
	var data: Variant = source.get("ball")
	var place: Array = data if data is Array else []
	var is_place: bool = (
		place.size() == 3 and place.all(_is_number_within.bind(-MAX_DISTANCE, MAX_DISTANCE))
	)
	if not is_place:
		return "ball is a list of three numbers: x, y and z."
	var x: float = place[0]
	var y: float = place[1]
	var z: float = place[2]
	level.ball_position = Vector3(x, y, z)
	return ""
