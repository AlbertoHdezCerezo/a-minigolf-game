extends FeedbackChannel
## A channel that only remembers what it was made to play, for the suites of the feedback
## library.

var played: Array[FeedbackCue] = []
var strengths: Array[float] = []
var stops: int = 0


func _play(feedback_cue: FeedbackCue, strength: float) -> void:
	played.append(feedback_cue)
	strengths.append(strength)


func _stop() -> void:
	stops += 1
