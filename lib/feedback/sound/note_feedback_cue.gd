class_name NoteFeedbackCue
extends FeedbackCue
## A cue that says which note answers it, for something that is heard as music. ARC-18, ARC-36.

## What it sounds as: a MIDI number.
var pitch: int
## How loud it is, from 0 to 1.
var volume: float


func _init(of_pitch: int, at_volume: float) -> void:
	pitch = of_pitch
	volume = at_volume
