class_name LevelGameState
extends RefCounted
## What is going on in the hole, from what the ball, the cup and the level report: ready for a shot,
## rolling, holed or lost. It is told what happened and says `changed` only when the status really
## changes, so each thing is reported once. It also keeps the score of the hole: the shots taken,
## and the time from the first shot until the ball is holed. No nodes: the rules run without the
## scene tree. FLOW-02, FLOW-04, FLOW-05, BALL-05, SAVE-01, CODE-04, ARC-14.

## The status became `status`.
signal changed(status: Status)
## The number of shots taken became `shots` (FLOW-05).
signal shots_changed(shots: int)
## The time of the hole reached `seconds` whole seconds (FLOW-05).
signal seconds_changed(seconds: int)

enum Status {
	## The ball is at rest and can be shot. A ball that rolls off by itself, without a shot,
	## leaves the status here: whether a shot may be taken is `Ball.is_at_rest`'s word.
	READY,
	## The ball moves after a shot.
	ROLLING,
	## The ball came to rest in the cup (FLOW-02).
	HOLED,
	## The ball left the hole (FLOW-04).
	LOST,
}

## What is going on now.
var status: Status = Status.READY
## The shots taken on the hole (FLOW-05).
var shots: int = 0
## The time of the hole, in seconds: it runs from the first shot until the ball is holed
## (FLOW-05).
var elapsed: float = 0.0

var _is_ball_in_cup: bool = false


## The ball was shot: one more shot on the hole (FLOW-05).
func ball_shot() -> void:
	shots += 1
	shots_changed.emit(shots)
	_become(Status.ROLLING)


## [param delta] seconds went by. The time counts once a shot is taken, and stops when the
## ball is holed (FLOW-05).
func tick(delta: float) -> void:
	if shots == 0 or status == Status.HOLED:
		return
	var seconds_before: int = floori(elapsed)
	elapsed += delta
	var seconds: int = floori(elapsed)
	if seconds != seconds_before:
		seconds_changed.emit(seconds)


## The ball fell into the cup. It is holed only once it rests there.
func ball_entered_cup() -> void:
	_is_ball_in_cup = true


## The ball left the cup: it lipped out (BALL-05).
func ball_left_cup() -> void:
	_is_ball_in_cup = false


## The ball came to rest: holed when it is in the cup, ready for a new shot otherwise. A lost
## ball stays lost until the hole is reset.
func ball_stopped() -> void:
	if status == Status.LOST:
		return
	_become(Status.HOLED if _is_ball_in_cup else Status.READY)


## The ball left the hole.
func ball_fell_out() -> void:
	_become(Status.LOST)


## The hole starts again, with the ball on the tee, no shot taken and the time at zero
## (FLOW-03, FLOW-05).
func reset() -> void:
	_is_ball_in_cup = false
	if shots != 0:
		shots = 0
		shots_changed.emit(shots)
	var had_seconds: bool = floori(elapsed) != 0
	elapsed = 0.0
	if had_seconds:
		seconds_changed.emit(0)
	_become(Status.READY)


## The hole goes on after [param shots_taken] shots and [param seconds_played] seconds, with the
## ball ready for the next shot (SAVE-01).
func resume(shots_taken: int, seconds_played: float) -> void:
	reset()
	shots = shots_taken
	elapsed = seconds_played
	shots_changed.emit(shots)
	seconds_changed.emit(floori(elapsed))


func _become(new_status: Status) -> void:
	if new_status == status:
		return
	status = new_status
	changed.emit(status)
