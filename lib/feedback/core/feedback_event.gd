class_name FeedbackEvent
extends Node3D
## One thing that happens to whatever gives feedback: a wall hit, a landing, a roll. Its
## children are the channels that answer it, and it hands each of them the cue of what
## happened. A child that is no channel is an error. ARC-18.

var _feedback_channels: Array[FeedbackChannel] = []


func _ready() -> void:
	for child: Node in get_children():
		if child is FeedbackChannel:
			var feedback_channel: FeedbackChannel = child
			_feedback_channels.append(feedback_channel)
		else:
			push_error("%s is not a feedback channel: %s" % [child.name, get_path()])


## It happened: every channel plays its answer to the cue. For something that lasts, call
## it every step it does.
func play(feedback_cue: FeedbackCue) -> void:
	for feedback_channel: FeedbackChannel in _feedback_channels:
		feedback_channel.play(feedback_cue)


## It is over: every channel ends an answer still playing, in its own way.
func stop() -> void:
	for feedback_channel: FeedbackChannel in _feedback_channels:
		feedback_channel.stop()
