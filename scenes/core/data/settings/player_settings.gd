class_name PlayerSettings
extends RefCounted
## What the player chose in the settings, as plain data: how loud each kind of sound is, and the
## language. It starts as a new player has it. SND-05, PLAT-12, ARC-42.

## The kinds of sound the player sets, each on its own.
enum Sound { EFFECTS, NATURE, MUSIC }

## The volume of a sound in full. 0 is off.
const FULL_VOLUME: int = 5
## The languages the game has, by their code. The first is the one it is written in.
const LANGUAGES: Array[StringName] = [&"en", &"es", &"de", &"fr", &"it", &"pt"]

## Loads and saves the settings of a player.
static var store := PlayerSettingsStore.new()

## The language the player picked, one of [constant LANGUAGES], or empty while they picked none.
var language: StringName = &""

var _volumes: Dictionary[Sound, int] = {}


func _init() -> void:
	for sound: Sound in Sound.values():
		_volumes[sound] = FULL_VOLUME


## Returns how loud [param sound] is, from 0 to [constant FULL_VOLUME].
func get_volume(sound: Sound) -> int:
	return _volumes[sound]


## Makes [param sound] as loud as [param volume], from 0 to [constant FULL_VOLUME].
func set_volume(sound: Sound, volume: int) -> void:
	_volumes[sound] = clampi(volume, 0, FULL_VOLUME)
