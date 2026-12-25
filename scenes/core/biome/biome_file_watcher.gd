class_name BiomeFileWatcher
extends Node
## Shows a biome file and keeps it shown: it reads the file, hands the biome over, and looks
## at the file again a few times a second. When its text changes, the new biome is handed
## over at once, so a person or an agent can tune a biome while the game runs. A file that
## is not a biome is refused with a message and the last good biome stays.

## The biome in the watched file, each time it is read or changes.
signal biome_changed(biome: BiomeConfig)
## The watched file is not a biome any more: [param reason] says why.
signal biome_refused(reason: String)

## How often the file is looked at.
@export_range(0.05, 5.0, 0.05, "suffix:s") var interval: float = 0.25

## The file being watched, or empty.
var path: String:
	get:
		return _path

var _path: String
var _text: String
var _waited: float = 0.0


func _ready() -> void:
	set_process(_can_change())


func _process(delta: float) -> void:
	_waited += delta
	if _waited >= interval:
		_waited = 0.0
		check()


## Reads the biome file at [param file_path] now and watches it from here on.
func watch(file_path: String) -> void:
	_path = file_path
	_text = ""
	_waited = 0.0
	set_process(_can_change())
	if not FileAccess.file_exists(_path):
		biome_refused.emit("There is no biome file at %s." % _path)
		return
	_read(_text_of_file())


## Stops watching.
func stop() -> void:
	_path = ""
	set_process(false)


## Looks at the file now, without waiting for the next turn.
func check() -> void:
	if _path.is_empty() or not FileAccess.file_exists(_path):
		return
	var text: String = _text_of_file()
	if text != _text:
		_read(text)


## Whether the file being watched can change while the game runs: one the game shipped with
## only does when the game runs from its project.
func _can_change() -> bool:
	return not _path.is_empty() and (OS.has_feature("editor") or not _path.begins_with("res://"))


## Returns the text of the watched file, or its first part when it is larger than any biome
## file: enough for it to be refused as too long, without reading the rest.
func _text_of_file() -> String:
	if not BiomeFile.is_too_large(_path):
		return FileAccess.get_file_as_string(_path)
	var file: FileAccess = FileAccess.open(_path, FileAccess.READ)
	return file.get_buffer(BiomeFile.MAX_BYTES + 1).get_string_from_ascii()


func _read(text: String) -> void:
	_text = text
	var file: BiomeFile = BiomeFile.parse(text)
	if file.biome == null:
		biome_refused.emit(file.error)
	else:
		biome_changed.emit(file.biome)
