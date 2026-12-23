class_name FeedbackSpeeds
extends EditableConfig
## The speeds a feedback channel answers: none for a cue slower than the first, the
## strongest from the second, evenly in between. ARC-18.

## Cues slower than this get no answer.
@export_range(0.0, 10.0, 0.01, "suffix:m/s") var min_speed: float = 0.0
## Cues this fast or faster get the strongest answer.
@export_range(0.0, 20.0, 0.01, "suffix:m/s") var full_speed: float = 3.0


## Whether a cue this fast gets an answer.
func is_played_at(speed: float) -> bool:
	return speed >= min_speed


## How strong the answer to a cue this fast is, from 0 to 1. Two equal speeds leave no
## range: every answer is the strongest.
func strength_at(speed: float) -> float:
	if is_equal_approx(min_speed, full_speed):
		return 1.0
	return clampf(inverse_lerp(min_speed, full_speed, speed), 0.0, 1.0)
