class_name LevelRecordFormat
extends JsonFormat
## The format of a level's record: one JSON text with its best results, the best first. A field left
## out has its usual value, as the score of a result from before there were any; a wrong one refuses
## the whole text, with a reason. SAVE-02, SAVE-03.
##
## [codeblock]
## { "version": 1, "unlocked": true, "best": [{ "score": 1160, "shots": 2, "seconds": 14.5 }] }
## [/codeblock]

## The version of the format this code writes and reads.
const VERSION: int = 1
## The longest time of a result, in seconds.
const MAX_SECONDS: float = 1.0e9

const _KEYS: Array[String] = ["version", "unlocked", "best"]
const _RESULT_KEYS: Array[String] = ["score", "shots", "seconds"]


## Returns a record as the text of its file.
func _to_text(value: Variant) -> String:
	if value is not LevelRecord:
		return ""
	var record: LevelRecord = value
	var results: Array[Dictionary] = []
	for result: LevelResult in record.best:
		results.append({"score": result.score, "shots": result.shots, "seconds": result.seconds})
	var data: Dictionary = {"version": VERSION, "unlocked": record.is_unlocked, "best": results}
	return JSON.stringify(data, "\t", false) + "\n"


func _read(source: Dictionary) -> Parsed:
	if _has_unknown_key(source, _KEYS):
		return Parsed.refused("A record holds only %s." % ", ".join(_KEYS))
	if _whole(source.get("version")) != VERSION:
		return Parsed.refused("Only version %d is understood." % VERSION)
	var record := LevelRecord.new()
	var is_unlocked: Variant = source.get("unlocked", false)
	if is_unlocked is not bool:
		return Parsed.refused("unlocked is true or false.")
	record.is_unlocked = is_unlocked
	var data: Variant = source.get("best", [])
	var entries: Array = data if data is Array else []
	if data is not Array or entries.size() > LevelRecord.MAX_RESULTS:
		return Parsed.refused("best is a list of at most %d results." % LevelRecord.MAX_RESULTS)
	for entry: Variant in entries:
		var result: LevelResult = _read_result(entry)
		if result == null:
			return Parsed.refused("A result holds only its score, shots and seconds, 0 or more.")
		record.add(result)
	return Parsed.of(record)


## Returns the completed result [param entry] says, or null when it is not one.
func _read_result(entry: Variant) -> LevelResult:
	var source: Dictionary = entry if entry is Dictionary else {}
	var score: int = _whole(source.get("score", 0))
	var shots: int = _whole(source.get("shots"))
	var seconds: Variant = source.get("seconds")
	if score < 0 or shots < 0 or not _is_number_within(seconds, 0.0, MAX_SECONDS):
		return null
	if _has_unknown_key(source, _RESULT_KEYS):
		return null
	var time: float = seconds
	return LevelResult.new(shots, time, true, score)
