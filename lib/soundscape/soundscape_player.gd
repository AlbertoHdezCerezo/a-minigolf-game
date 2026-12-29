class_name SoundscapePlayer
extends Node
## Plays one [Soundscape] at a time and never cuts it: asked for another, it fades from one
## into the other; asked for the same one, it goes on. SND-03, ARC-36.
##
## [codeblock]
## _soundscape_player.play(soundscape)
## _soundscape_player.play(null)    # fades into silence
## [/codeblock]

## How long one soundscape takes to fade into the next, in seconds.
@export_range(0.0, 10.0, 0.1) var fade_seconds: float = 2.0
## Whether the music is heard, or only the rest. It fades in and out in the same time.
@export var has_music: bool = true

## What sounds: the soundscape asked for last, and those that still fade out.
var _voices: Array[Voice] = []


func _process(delta: float) -> void:
	# The engine's first frames can have a negative delta, which would fade past silence: a
	# loudness below 0 has no volume in decibels (NaN).
	var step: float = maxf(delta, 0.0) / fade_seconds if fade_seconds > 0.0 else 1.0
	for index: int in range(_voices.size() - 1, -1, -1):
		_voices[index].fade(step, has_music)
		if _voices[index].is_over():
			_voices[index].queue_free()
			_voices.remove_at(index)


## Fades into [param soundscape], from its start, or into silence when it is null. One that
## already plays goes on from where it is, also when it was fading out.
func play(soundscape: Soundscape) -> void:
	var is_playing: bool = false
	for voice: Voice in _voices:
		voice.is_wanted = soundscape != null and voice.soundscape.is_same_as(soundscape)
		is_playing = is_playing or voice.is_wanted
	if soundscape == null or is_playing:
		return
	var added := Voice.new(soundscape, has_music)
	add_child(added)
	_voices.append(added)


## One soundscape that sounds: a player for each of its layers.
class Voice:
	extends Node
	var soundscape: Soundscape
	## Whether it is the one asked for: if not, it fades out.
	var is_wanted: bool = true

	var _layer_players: Array[SoundscapeLayerPlayer] = []
	## How far it has faded in, from 0 to 1.
	var _share: float = 0.0
	## How far its music has, from 0 to 1.
	var _music_share: float = 0.0

	func _init(of_soundscape: Soundscape, has_music: bool) -> void:
		soundscape = of_soundscape
		# Music that is on already fades in with the rest, not once more by itself.
		_music_share = 1.0 if has_music else 0.0
		for layer: SoundscapeLayer in soundscape.layers:
			var player: SoundscapeLayerPlayer = layer.new_player()
			add_child(player)
			_layer_players.append(player)

	## Fades one [param step], a share of the whole fade, towards where it should be, and its
	## music towards being heard or not.
	func fade(step: float, has_music: bool) -> void:
		_share = move_toward(_share, 1.0 if is_wanted else 0.0, step)
		_music_share = move_toward(_music_share, 1.0 if has_music else 0.0, step)
		# Along a sine, so that two that fade into each other are together as loud as one.
		var loudness: float = soundscape.volume * sin(_share * PI / 2.0)
		for player: SoundscapeLayerPlayer in _layer_players:
			var is_music: bool = player is MusicLayerPlayer
			player.loudness = loudness * (sin(_music_share * PI / 2.0) if is_music else 1.0)

	func is_over() -> bool:
		return not is_wanted and _share <= 0.0
