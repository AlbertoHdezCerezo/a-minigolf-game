class_name MusicNote
extends RefCounted
## One sound a [MusicScore] asks for. ARC-36.

## When it plays, in seconds since the music began.
var time: float
## What it sounds as: a MIDI number.
var pitch: int
## How loud it is next to the other notes, from 0 to 1.
var volume: float
## Whether it is a long tone of a chord, and not a short note over it.
var is_chord_tone: bool


func _init(at: float, of_pitch: int, at_volume: float, in_chord: bool) -> void:
	time = at
	pitch = of_pitch
	volume = at_volume
	is_chord_tone = in_chord
