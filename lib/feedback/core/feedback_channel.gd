class_name FeedbackChannel
extends Node3D
## One answer to a feedback event: a sound, a burst of particles. A channel is a child of a
## FeedbackEvent, which hands it the cue of what happened. A channel knows how to play its
## answer, not when: whether a cue is fast enough, and how strong the answer is, comes from
## its speeds. A kind of answer extends this and writes `_play`, and `_stop` when its answer
## can be ended while it plays. ARC-18.

## The speeds this channel answers. Without them every cue is played, at full strength.
@export var speeds: FeedbackSpeeds


## Plays the answer to `feedback_cue`, unless the cue is too slow for the channel's speeds.
## An answer that lasts is kept going by playing it every step.
func play(feedback_cue: FeedbackCue) -> void:
	if speeds == null:
		_play(feedback_cue, 1.0)
	elif speeds.is_played_at(feedback_cue.speed):
		_play(feedback_cue, speeds.strength_at(feedback_cue.speed))


## Ends an answer still playing, in the channel's own way: a sound dies away, a pulse is cut
## at once. Nothing for an answer that is over.
func stop() -> void:
	_stop()


## How the channel plays its answer to `_feedback_cue`, `_strength` strong, from 0 to 1.
## Each channel writes its own.
func _play(_feedback_cue: FeedbackCue, _strength: float) -> void:
	pass


## How the channel ends an answer still playing. One with nothing to end leaves it empty.
func _stop() -> void:
	pass
