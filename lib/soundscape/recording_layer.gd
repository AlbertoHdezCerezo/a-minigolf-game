class_name RecordingLayer
extends SoundscapeLayer
## A recording that goes round and round, such as wind or the sea. It is started again before
## it ends, its end fading into its start, so it needs no loop of its own. SND-01, ARC-36.

## The kinds of file a recording can be.
const EXTENSIONS: Array[String] = ["ogg", "wav"]

## The name of the recording: its file in [member folder], without the extension.
@export var track: StringName
## How long the end of the recording and its next start sound together, in seconds.
@export_range(0.1, 10.0, 0.1) var overlap_seconds: float = 2.0

## The folder the recordings are in.
var folder: String


func new_player() -> SoundscapeLayerPlayer:
	return RecordingLayerPlayer.new(self)


func get_problem() -> String:
	return "" if not _path().is_empty() else 'there is no recording "%s".' % track


## Loads the recording, or returns null when there is none.
func load_recording() -> AudioStream:
	var path: String = _path()
	return null if path.is_empty() else load(path) as AudioStream


func _path() -> String:
	for extension: String in EXTENSIONS:
		var path: String = folder.path_join("%s.%s" % [track, extension])
		if ResourceLoader.exists(path):
			return path
	return ""
