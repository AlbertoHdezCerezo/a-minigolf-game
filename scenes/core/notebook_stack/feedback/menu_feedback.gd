class_name MenuFeedback
extends Feedback
## What the menu gives back for what happens once: a photo passes, the paper rustles, a sticker is
## pressed or peels again. It goes on while the menu leaves the screen, so its last sound is not
## cut. FRONT-08, ARC-18.

@onready var _photo_passes: FeedbackEvent = %PhotoPasses
@onready var _rustles: FeedbackEvent = %Rustles
@onready var _sticks: FeedbackEvent = %Sticks
@onready var _peels: FeedbackEvent = %Peels


## A photo passes the middle at [param speed] photos per second. Connected to the
## `photo_passed` of the Single Hole page.
func pass_photo(speed: float) -> void:
	var feedback_cue := FeedbackCue.new()
	feedback_cue.speed = speed
	_photo_passes.play(feedback_cue)


## Paper comes to rest: the strip of photos, or a page that changed without a move. Connected to
## the `strip_settled` of the Single Hole page.
func rustle() -> void:
	_rustles.play(FeedbackCue.new())


## A sticker's corner is pressed down.
func stick() -> void:
	_sticks.play(FeedbackCue.new())


## A sticker's corner peels again.
func peel() -> void:
	_peels.play(FeedbackCue.new())
