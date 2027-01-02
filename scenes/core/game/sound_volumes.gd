class_name SoundVolumes
extends Node
## Keeps each audio bus as loud as the player's settings say, from the start of the game and
## whenever they change. SND-05, ARC-42.

const _BUSES: Dictionary[PlayerSettings.Sound, StringName] = {
	PlayerSettings.Sound.EFFECTS: ContactSoundPlayer.BUS,
	PlayerSettings.Sound.NATURE: RecordingLayerPlayer.BUS,
	PlayerSettings.Sound.MUSIC: MusicLayerPlayer.BUS,
}

## How much quieter the low steps are than an even share: 1 is even in numbers, and around 1.7 the
## steps sound even to the ear.
@export_range(1.0, 4.0, 0.1) var curve: float = 1.7


func _ready() -> void:
	Settings.saved.volume_changed.connect(_apply)
	for sound: PlayerSettings.Sound in _BUSES:
		_apply(sound)


func _apply(sound: PlayerSettings.Sound) -> void:
	var share: float = float(Settings.saved.get_volume(sound)) / PlayerSettings.FULL_VOLUME
	AudioServer.set_bus_volume_linear(AudioServer.get_bus_index(_BUSES[sound]), pow(share, curve))
