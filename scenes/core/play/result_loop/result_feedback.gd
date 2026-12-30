class_name ResultFeedback
extends Feedback
## What the end of a level gives back: the notes of the shot, its knocks on the walls and its end,
## and a sticker that is pressed or peels again. It goes on while the notebook leaves the screen, so
## its last sound is not cut. FRONT-05, FRONT-08, ARC-18.

## How hard the ball of the drawing hits, from 0 to 1: softer than the one that was played.
@export_range(0.0, 1.0, 0.01) var knock_strength: float = 0.44

@onready var _notes: FeedbackEvent = %Notes
@onready var _knocks: FeedbackEvent = %Knocks
@onready var _thuds: FeedbackEvent = %Thuds
@onready var _sticks: FeedbackEvent = %Sticks
@onready var _peels: FeedbackEvent = %Peels


## The time of [param cue] has come.
func sound(cue: ResultCue) -> void:
	match cue.kind:
		ResultCue.Kind.NOTE:
			_notes.play(NoteFeedbackCue.new(cue.pitch, cue.volume))
		ResultCue.Kind.KNOCK:
			var knock := FeedbackCue.new()
			knock.speed = knock_strength
			_knocks.play(knock)
		ResultCue.Kind.THUD:
			_thuds.play(FeedbackCue.new())


## The notes still ringing make room.
func hush() -> void:
	_notes.stop()


## A sticker's corner is pressed down.
func stick() -> void:
	_sticks.play(FeedbackCue.new())


## A sticker's corner peels again.
func peel() -> void:
	_peels.play(FeedbackCue.new())
