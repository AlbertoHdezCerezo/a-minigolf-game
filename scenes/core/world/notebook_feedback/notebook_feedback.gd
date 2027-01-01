class_name NotebookFeedback
extends Feedback
## What a notebook gives back for its own moves: it slides into view, its cover opens or
## the leaf over its page turns, and it lands on the page. The first two are played every frame, as
## loud as it moves fast, as the ball's roll is. The landing plays to its end when the menu leaves
## the screen. Its subject is a PaperNotebook. FRONT-08, ARC-18.

## Design pixels per second that count as a speed of 1.
const _SLIDE_UNIT: float = 1000.0
## The closing cover is heard from here on: the recording builds up to the touch.
const _LANDS_FROM: float = 0.2

## The cues of what lasts, kept: nothing is made while a notebook moves.
var _slide_cue := FeedbackCue.new()
var _open_cue := FeedbackCue.new()
var _last_cover: float = 0.0

@onready var _slides: FeedbackEvent = %Slides
@onready var _opens: FeedbackEvent = %Opens
@onready var _lands: FeedbackEvent = %Lands
@onready var _notebook: PaperNotebook = subject


func _process(_delta: float) -> void:
	var slide: float = absf(_notebook.height.velocity + _notebook.drop.velocity) / _SLIDE_UNIT
	_slide_cue.speed = slide if _notebook.is_coming_in else 0.0
	_slides.play(_slide_cue)
	var cover: ParameterSequence = _notebook.cover
	_open_cue.speed = maxf(maxf(cover.velocity, _notebook.leaf.velocity), 0.0)
	_opens.play(_open_cue)
	if cover.velocity < 0.0 and cover.value <= _LANDS_FROM and _last_cover > _LANDS_FROM:
		_lands.play(FeedbackCue.new())
	_last_cover = cover.value
