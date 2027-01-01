class_name MenuFeedback
extends Feedback
## What the menu gives back for what happens once: a photo passes, the paper rustles, a sticker is
## pressed or peels again, a sound gets another volume. It goes on while the menu leaves the screen,
## so its last sound is not cut. FRONT-08, FRONT-09, ARC-18.

## How hard the ball knocks to let the volume of the sound effects be heard, from 0 to 1.
@export_range(0.0, 1.0, 0.01) var knock_strength: float = 0.5
## The note of each volume of the music, from the first sticker on, as MIDI numbers.
@export var notes: PackedInt32Array = [60, 64, 67, 72, 76]

@onready var _photo_passes: FeedbackEvent = %PhotoPasses
@onready var _rustles: FeedbackEvent = %Rustles
@onready var _sticks: FeedbackEvent = %Sticks
@onready var _peels: FeedbackEvent = %Peels
@onready var _knocks: FeedbackEvent = %Knocks
@onready var _notes: FeedbackEvent = %Notes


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


## The player made [param sound] as loud as [param volume], from [param before]: a sticker goes on
## or off, and the sound is heard at its new volume. Nature needs nothing: it goes on sounding
## behind the menu. Connected to the `volume_picked` of the Settings page.
func try_out(sound: PlayerSettings.Sound, volume: int, before: int) -> void:
	if volume > before:
		stick()
	else:
		peel()
	if sound == PlayerSettings.Sound.EFFECTS:
		var knock := FeedbackCue.new()
		knock.speed = knock_strength
		_knocks.play(knock)
	elif sound == PlayerSettings.Sound.MUSIC and volume > 0:
		_notes.play(NoteFeedbackCue.new(notes[mini(volume, notes.size()) - 1], 1.0))
