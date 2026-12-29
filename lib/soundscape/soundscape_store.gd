class_name SoundscapeStore
extends FileStore
## Soundscape files on the disk: [Soundscape] keeps one as its store. What a file says is
## [SoundscapeFormat]'s business.
##
## [codeblock]
## var parsed: Parsed = Soundscape.store.load_from(path)
## if parsed.value == null:
##     push_error(parsed.error)
## [/codeblock]

## The largest file that is read, in bytes.
const MAX_FILE_BYTES: int = 1 << 16
## Where the recordings are.
const RECORDINGS: String = "res://assets/audio/recordings"
## Where the instruments are, each in a folder of its own.
const INSTRUMENTS: String = "res://assets/audio/instruments"


## A store of soundscapes whose sounds are in [param recordings] and [param instruments].
func _init(recordings: String = RECORDINGS, instruments: String = INSTRUMENTS) -> void:
	super(SoundscapeFormat.new(recordings, instruments), MAX_FILE_BYTES)


## Reads the soundscape at [param path]. Its id is the name of the file.
func load_from(path: String) -> Parsed:
	var parsed: Parsed = super(path)
	if parsed.value is Soundscape:
		var soundscape: Soundscape = parsed.value
		soundscape.id = StringName(path.get_file().get_basename())
	return parsed
