class_name TextStore
extends FileStore
## One kind of data on the disk, as text: loads it from a file and saves it to one, in the format
## it is given. A file that is missing, too large or not that kind of data is refused with a
## reason. A kind of data extends this to name its format and its largest file, and keeps one
## as its [code]store[/code]:
##
## [codeblock]
## class_name NoteStore
## extends TextStore
##
## func _init() -> void:
##     super(NoteFormat.new(), MAX_FILE_BYTES)
## [/codeblock]
## [codeblock]
## static var store := NoteStore.new()    # in the data class, Note
## [/codeblock]

## What the name of a file of data ends with.
const EXTENSION: String = "json"

## How the data is written as text.
var format: TextFormat:
	get:
		return _format

var _format: TextFormat
var _max_bytes: int


func _init(text_format: TextFormat, largest_file: int) -> void:
	super(EXTENSION)
	_format = text_format
	_max_bytes = largest_file


## Reads the file at [param path]. The result holds the value, or the reason it was refused.
func load_from(path: String) -> Parsed:
	if not has_file(path):
		return Parsed.refused("There is no file at %s." % path)
	if FileAccess.open(path, FileAccess.READ) == null:
		return Parsed.refused(
			(
				"The file at %s cannot be opened: %s."
				% [path, error_string(FileAccess.get_open_error())]
			)
		)
	return read(text_at(path))


## Reads [param text] as a file's. The result holds the value, or the reason it was refused.
func read(text: String) -> Parsed:
	# No character takes less than a byte, so a text this long is a file too large.
	if text.length() > _max_bytes:
		return Parsed.refused("A file is at most %d bytes large." % _max_bytes)
	return _format.parse(text)


## Returns the text of the file at [param path], or an empty text when it cannot be opened.
## Of a file too large only the start is read: enough for [method read] to refuse it.
func text_at(path: String) -> String:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return ""
	if file.get_length() <= _max_bytes:
		return file.get_as_text()
	return file.get_buffer(_max_bytes + 1).get_string_from_ascii()


## A value that could not be read back is not saved.
func _bytes_of(value: Variant) -> PackedByteArray:
	var text: String = _format.to_text(value)
	return PackedByteArray() if read(text).value == null else text.to_utf8_buffer()
