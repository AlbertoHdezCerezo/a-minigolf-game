class_name PlayerSettings
extends RefCounted
## What the player chose in the settings, as plain data: how loud each kind of sound is, and the
## language. It starts as a new player has it, and says when something changes; it knows nothing of
## files. SND-05, PLAT-12, ARC-42.

## [param sound] is now as loud as [method get_volume] says.
signal volume_changed(sound: Sound)
## The player picked another [member language].
signal language_changed

## The kinds of sound the player sets, each on its own.
enum Sound { EFFECTS, NATURE, MUSIC }

## The volume of a sound in full. 0 is off.
const FULL_VOLUME: int = 5
## The languages the game has, by their code. The first is the one it is written in.
const LANGUAGES: Array[StringName] = [&"en", &"es", &"de", &"fr", &"it", &"pt"]

## Loads and saves the settings of a player.
static var store := PlayerSettingsStore.new()

## The language the player picked, one of [constant LANGUAGES], or empty while they picked none:
## [method Settings.language] says which one is in use.
var language: StringName = &"":
	set(value):
		if value == language:
			return
		language = value
		language_changed.emit()

var _volumes: Dictionary[Sound, int] = {}


func _init() -> void:
	for sound: Sound in Sound.values():
		_volumes[sound] = FULL_VOLUME


## Returns how loud [param sound] is, from 0 to [constant FULL_VOLUME].
func get_volume(sound: Sound) -> int:
	return _volumes[sound]


## Makes [param sound] as loud as [param volume], from 0 to [constant FULL_VOLUME].
func set_volume(sound: Sound, volume: int) -> void:
	var before: int = _volumes[sound]
	_volumes[sound] = clampi(volume, 0, FULL_VOLUME)
	if _volumes[sound] != before:
		volume_changed.emit(sound)
