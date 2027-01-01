class_name LevelReplayFormat
extends JsonFormat
## A replay as a file holds it: the fingerprint of its hole and its shots, each as
## [ShotRecordingFormat] writes it. Whoever keeps replays says how long one may be. A wrong one is
## refused, with a reason. RULE-09, SAVE-01, SAVE-03.
##
## [codeblock]
## { "hole": "9e107d9d372bb6826bd81d3542a419d6", "shots": [{ "points": [[0, 0.1, 0.8, 0.3]] }] }
## [/codeblock]

## The longest fingerprint of a hole.
const MAX_FINGERPRINT_LENGTH: int = 64

const _KEYS: Array[String] = ["hole", "shots"]

var _max_shots: int
var _max_points: int
var _shot_format := ShotRecordingFormat.new()


## The format of replays of at most [param max_shots] shots, with at most [param max_points] places
## of the ball in them.
func _init(max_shots: int, max_points: int) -> void:
	_max_shots = max_shots
	_max_points = max_points


## Returns [param replay] as a file holds it. A shot too long to be read again is left out.
func values_of(replay: LevelReplay) -> Dictionary:
	var shots: Array[Dictionary] = []
	for shot: ShotRecording in replay.shots:
		if _shot_format.can_hold(shot):
			shots.append(_shot_format.values_of(shot))
	return {"hole": replay.hole_fingerprint, "shots": shots}


## Reads a replay from [param data], as a file holds it.
func replay_of(data: Variant) -> Parsed:
	if data is not Dictionary:
		return Parsed.refused("it is an object.")
	var source: Dictionary = data
	return _read(source)


func _read(source: Dictionary) -> Parsed:
	if _has_unknown_key(source, _KEYS):
		return Parsed.refused("it holds only %s." % ", ".join(_KEYS))
	var fingerprint: Variant = source.get("hole")
	if fingerprint is not String or str(fingerprint).length() > MAX_FINGERPRINT_LENGTH:
		return Parsed.refused("hole is the fingerprint of the hole it was played on.")
	var replay := LevelReplay.new(str(fingerprint))
	var data: Variant = source.get("shots", [])
	var entries: Array = data if data is Array else []
	if data is not Array or entries.size() > _max_shots:
		return Parsed.refused("shots is a list of at most %d." % _max_shots)
	for entry: Variant in entries:
		var shot: Parsed = _shot_format.recording_of(entry)
		if shot.value == null:
			return Parsed.refused("shot %d: %s" % [replay.shots.size() + 1, shot.error])
		replay.shots.append(shot.value)
	if replay.point_count() > _max_points:
		return Parsed.refused("its shots hold at most %d places together." % _max_points)
	return Parsed.of(replay)
