class_name Instrument
extends RefCounted
## The sounds of an instrument: a few short notes, and a few long tones its chords are made of.
## They are files in one folder, named by the MIDI number of what they play, such as
## [code]note_53.wav[/code] and [code]tone_53.wav[/code]. A pitch with no file is played from
## the nearest one, a little faster or slower. ARC-36.

const SEMITONES_PER_OCTAVE: float = 12.0

const _NOTE: String = "note_"
const _TONE: String = "tone_"

var _notes: Dictionary[int, AudioStream] = {}
var _tones: Dictionary[int, AudioStream] = {}


## Loads the instrument in [param folder].
func _init(folder: String) -> void:
	# Unlike DirAccess, this lists the files of an exported game by their own names.
	for file: String in ResourceLoader.list_directory(folder):
		var name: String = file.get_basename()
		if name.begins_with(_NOTE):
			_add(_notes, name.trim_prefix(_NOTE), folder.path_join(file))
		elif name.begins_with(_TONE):
			_add(_tones, name.trim_prefix(_TONE), folder.path_join(file))


## Whether there is an instrument in [param folder], told by its files without loading them.
static func is_in(folder: String) -> bool:
	var files: PackedStringArray = ResourceLoader.list_directory(folder)
	return [_NOTE, _TONE].all(
		func(kind: String) -> bool:
			return Array(files).any(func(file: String) -> bool: return file.begins_with(kind))
	)


## How much faster a sound of [param recorded] plays to sound as [param pitch], both MIDI
## numbers.
static func speed_for(recorded: int, pitch: int) -> float:
	return pow(2.0, (pitch - recorded) / SEMITONES_PER_OCTAVE)


## Whether it has both notes and tones.
func is_playable() -> bool:
	return not _notes.is_empty() and not _tones.is_empty()


## Gives [param player] the sound of [param note], a short note or a long tone of a chord, at
## the speed that brings it to its pitch.
func tune(player: AudioStreamPlayer, note: MusicNote) -> void:
	var sounds: Dictionary[int, AudioStream] = _tones if note.is_chord_tone else _notes
	var recorded: int = _nearest(sounds, note.pitch)
	player.stream = sounds[recorded]
	player.pitch_scale = speed_for(recorded, note.pitch)


func _nearest(sounds: Dictionary[int, AudioStream], pitch: int) -> int:
	var nearest: int = sounds.keys()[0]
	for recorded: int in sounds:
		if absi(recorded - pitch) < absi(nearest - pitch):
			nearest = recorded
	return nearest


func _add(sounds: Dictionary[int, AudioStream], number: String, path: String) -> void:
	var sound: AudioStream = load(path) as AudioStream
	if number.is_valid_int() and sound != null:
		sounds[number.to_int()] = sound
