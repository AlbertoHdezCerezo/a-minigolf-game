class_name LevelGameState
extends RefCounted
## What is going on in the hole, from what the ball, the cup and the level report: ready for a
## shot, rolling, holed or lost. It is told what happened and says `changed` only when the
## status really changes, so each thing is reported once. No nodes: the rules run without the
## scene tree. FLOW-02, FLOW-04, BALL-05, CODE-04, ARC-14.

## The status became `status`.
signal changed(status: Status)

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

var _is_ball_in_cup: bool = false


## The ball was shot.
func ball_shot() -> void:
	_become(Status.ROLLING)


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


## The hole starts again, with the ball on the tee.
func reset() -> void:
	_is_ball_in_cup = false
	_become(Status.READY)


func _become(new_status: Status) -> void:
	if new_status == status:
		return
	status = new_status
	changed.emit(status)
