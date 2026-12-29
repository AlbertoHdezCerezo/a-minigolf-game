class_name MusicScore
extends RefCounted
## Decides what a [MusicLayer] plays and when: a chord, then its notes one by one after a
## while, then silence until the next chord. When the notes come and how loud they are changes
## a little each time. It makes no sound: [MusicLayerPlayer] plays what it asks for. It reads
## the layer at each chord, so an edit is heard from the next one on. SND-01, ARC-36.

## The tones of a chord that sound together, from the lowest: more would be too thick.
const TONES_PER_CHORD: int = 3
## How much longer than its setting the wait between two notes can be, as a share of it.
const PACE_VARIATION: float = 0.08
## How much quieter than the loudest a note can be, as a share of it.
const VOLUME_VARIATION: float = 0.25

var _layer: MusicLayer
var _random: RandomNumberGenerator
var _now: float = 0.0
var _next_chord_time: float = 0.0
var _next_chord: int = 0
## What is still to play, the soonest first.
var _notes: Array[MusicNote] = []


## The score of [param layer]. [param random] makes its variations.
func _init(layer: MusicLayer, random: RandomNumberGenerator = RandomNumberGenerator.new()) -> void:
	_layer = layer
	_random = random


## Moves the music on by [param delta] seconds.
func advance(delta: float) -> void:
	_now += delta
	if _now >= _next_chord_time and not _layer.chords.is_empty():
		_write_chord(_next_chord_time)
		_next_chord_time += _layer.seconds_per_chord


## Takes the next sound whose time has come, or returns null when there is none.
func take_due() -> MusicNote:
	if _notes.is_empty() or _notes[0].time > _now:
		return null
	return _notes.pop_front()


func _write_chord(start: float) -> void:
	var chord: PackedInt32Array = _layer.chords[_next_chord % _layer.chords.size()]
	_next_chord += 1
	if _layer.chord_volume > 0.0:
		for index: int in mini(TONES_PER_CHORD, chord.size()):
			var pitch: int = _layer.root + chord[index]
			_notes.append(MusicNote.new(start, pitch, _layer.chord_volume, true))
	var time: float = start + _layer.first_note_after + _random.randf() * _layer.first_note_spread
	for tone: int in chord:
		var volume: float = 1.0 - _random.randf() * VOLUME_VARIATION
		_notes.append(MusicNote.new(time, _layer.root + tone, volume, false))
		time += _layer.seconds_per_note * (1.0 + _random.randf() * PACE_VARIATION)
	# Slow notes of the last chord can still be coming.
	_notes.sort_custom(func(a: MusicNote, b: MusicNote) -> bool: return a.time < b.time)
