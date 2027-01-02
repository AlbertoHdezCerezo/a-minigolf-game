class_name LevelResultFormat
extends PackedFormat
## The result of a level, with its replay, as the short text it travels in. Files on the device do
## not use it. A replay too long to be read again is left out, as its best shot alone would not be
## shown. RULE-05, RULE-09, ARC-43.
##
## [codeblock]
## var text: String = LevelResultFormat.new().to_text(result)
## var parsed: Parsed = LevelResultFormat.new().parse(text)
## [/codeblock]

## The version of the format this code writes. A change to what is written needs a new one, and the
## texts of the earlier ones must still be read.
const VERSION: int = 1
## The most shots and the highest score of a result.
const MAX_WHOLE: int = 1_000_000
## The longest time of a result, in seconds.
const MAX_SECONDS: float = 1.0e9

const _MILLISECONDS: float = 1000.0


func _init() -> void:
	super(VERSION)


func _to_text(value: Variant) -> String:
	if value is not LevelResult:
		return ""
	var result: LevelResult = value
	# Looked at first, as packing one that is too long takes a while.
	if result.replay != null and not result.replay.can_be_kept():
		return super(result.without_replay())
	var text: String = super(result)
	if text.is_empty() and result.replay != null:
		return super(result.without_replay())
	return text


func _write(value: Variant, writer: ByteWriter) -> void:
	var result: LevelResult = value
	writer.whole(result.shots)
	writer.whole(_milliseconds_of(result.seconds))
	writer.whole(int(result.is_completed))
	writer.whole(result.score)
	writer.whole(int(result.replay != null))
	if result.replay != null:
		_write_replay(result.replay, writer)


func _read(reader: ByteReader, _read_version: int) -> Parsed:
	var result := LevelResult.new()
	result.shots = reader.whole(0, MAX_WHOLE)
	result.seconds = reader.whole(0, int(MAX_SECONDS * _MILLISECONDS)) / _MILLISECONDS
	result.is_completed = reader.whole(0, 1) == 1
	result.score = reader.whole(0, MAX_WHOLE)
	if reader.whole(0, 1) == 1:
		result.replay = _read_replay(reader)
		if not result.replay.can_be_kept():
			return Parsed.refused("Its replay is too long.")
	return Parsed.of(result)


func _write_replay(replay: LevelReplay, writer: ByteWriter) -> void:
	writer.text(replay.hole_fingerprint)
	writer.whole(replay.shots.size())
	for shot: ShotRecording in replay.shots:
		PackedShot.write(shot, writer)


func _read_replay(reader: ByteReader) -> LevelReplay:
	var replay := LevelReplay.new(reader.text(LevelReplayFormat.MAX_FINGERPRINT_LENGTH))
	for index: int in reader.count(LevelReplay.MAX_SHOTS):
		replay.shots.append(PackedShot.read(reader))
	return replay


## Returns [param seconds] in milliseconds, or -1, which is refused, when there are too many.
func _milliseconds_of(seconds: float) -> int:
	return roundi(seconds * _MILLISECONDS) if absf(seconds) <= MAX_SECONDS else -1
