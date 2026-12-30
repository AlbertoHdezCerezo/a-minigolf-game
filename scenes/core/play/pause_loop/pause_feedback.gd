class_name PauseFeedback
extends Feedback
## What the sheet of a pause gives back: a sticker is pressed, or peels again. It goes on while the
## sheet leaves the screen, so its last sound is not cut. FLOW-09, FRONT-08, ARC-18.

@onready var _sticks: FeedbackEvent = %Sticks
@onready var _peels: FeedbackEvent = %Peels


## A sticker's corner is pressed down.
func stick() -> void:
	_sticks.play(FeedbackCue.new())


## A sticker's corner peels again.
func peel() -> void:
	_peels.play(FeedbackCue.new())
