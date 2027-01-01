class_name SavedSettings
extends RefCounted
## What the player chose in the settings, kept on the device. It reads its file the first time it is
## asked, and saves each change at once. A file that cannot be read counts as the settings of a new
## player; it is set aside before a new one takes its place. SAVE-04, SND-05,
## PLAT-12, ARC-42.

## [param sound] is now as loud as [method get_volume] says.
signal volume_changed(sound: PlayerSettings.Sound)
## The player picked another [member language].
signal language_changed

## Where the player's settings are.
const SAVED_DIRECTORY: String = "user://settings"

const _ID: StringName = &"player"

## The language the player picked, one of [constant PlayerSettings.LANGUAGES], or empty while they
## picked none: [method Settings.language] says which one is in use.
var language: StringName:
	get:
		return _read().language
	set(value):
		if value == language:
			return
		_read().language = value
		_save()
		language_changed.emit()

var _files: FileLibrary
## Null until it is asked for the first time.
var _settings: PlayerSettings
## Whether the file there could not be read, and must be set aside before it is written over.
var _is_refused: bool = false


## The settings saved in [param directory].
func _init(directory: String = SAVED_DIRECTORY) -> void:
	_files = FileLibrary.new(PlayerSettings.store, PackedStringArray([directory]))


## Returns how loud [param sound] is, from 0 to [constant PlayerSettings.FULL_VOLUME].
func get_volume(sound: PlayerSettings.Sound) -> int:
	return _read().get_volume(sound)


## Makes [param sound] as loud as [param volume], from 0 to [constant PlayerSettings.FULL_VOLUME].
func set_volume(sound: PlayerSettings.Sound, volume: int) -> void:
	var before: int = get_volume(sound)
	_read().set_volume(sound, volume)
	if get_volume(sound) == before:
		return
	_save()
	volume_changed.emit(sound)


func _read() -> PlayerSettings:
	if _settings != null:
		return _settings
	if _files.is_saved(_ID):
		var parsed: Parsed = _files.read(_ID)
		_settings = parsed.value
		_is_refused = _settings == null
		if _is_refused:
			push_warning("Settings: %s is left out. %s" % [_files.path_of(_ID), parsed.error])
	if _settings == null:
		_settings = PlayerSettings.new()
	return _settings


func _save() -> void:
	var error: Error = OK
	if _is_refused:
		error = _files.set_aside(_ID)
		# One that could not be set aside stays refused: the next save must not write over it.
		_is_refused = error != OK
	if error == OK:
		error = _files.save(_ID, _settings)
	if error != OK:
		push_error("Settings: they were not saved: %s." % error_string(error))
