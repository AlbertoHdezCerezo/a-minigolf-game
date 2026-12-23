class_name Feedback
extends Node3D
## Everything one thing gives back for what happens to it: a ball, a cup, a bumper. Its
## children are its events, and their children the channels that answer them: three levels,
## and nothing else in that tree. A feedback without a subject is an error, and so is a child
## that is no event. A game extends it and says, in its own words, what happens (`hit_wall`,
## `land`), making the cue of each from its subject. ARC-18.

## The thing that gives the feedback: the subject of every cue. Set by the scene that holds
## the feedback.
@export var subject: Node3D


func _ready() -> void:
	if subject == null:
		push_error("The feedback has no subject: %s" % get_path())
	for child: Node in get_children():
		if not child is FeedbackEvent:
			push_error("%s is not a feedback event: %s" % [child.name, get_path()])
