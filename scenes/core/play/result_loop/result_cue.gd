class_name ResultCue
extends RefCounted
## One sound of the end of a level. FRONT-05, ARC-40.

enum Kind {
	## A note of the harp.
	NOTE,
	## The ball against a wall.
	KNOCK,
	## The ball at its end.
	THUD,
}

var kind: Kind
## When it sounds, in seconds since the end began to show.
var time: float
## What a note sounds as, a MIDI number, and how loud it is, from 0 to 1.
var pitch: int
var volume: float


func _init(what: Kind, at: float, of_pitch: int = 0, at_volume: float = 1.0) -> void:
	kind = what
	time = at
	pitch = of_pitch
	volume = at_volume
