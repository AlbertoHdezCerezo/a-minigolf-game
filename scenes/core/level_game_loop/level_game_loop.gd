class_name LevelGameLoop
extends Node
## The game's flow while a level is played: it starts straight into the hole and puts the ball
## back on the tee when it is lost. It tells a LevelGameState what the ball, the cup and the
## level report, and acts when the status changes. A ball that comes to rest ready for a shot
## shows its ready pulse. FLOW-01, FLOW-04, BALL-09, ARC-14.

## The hole's status became `status`: each change is sent once.
signal status_changed(status: LevelGameState.Status)

var _state: LevelGameState = LevelGameState.new()

@onready var _level: Level = %Level


func _ready() -> void:
	_level.ball.shot_taken.connect(_state.ball_shot.unbind(1))
	_level.ball.came_to_rest.connect(_on_ball_came_to_rest)
	_level.course.cup.ball_entered.connect(_state.ball_entered_cup.unbind(1))
	_level.course.cup.ball_left.connect(_state.ball_left_cup.unbind(1))
	_level.ball_fell_out.connect(_state.ball_fell_out)
	_state.changed.connect(_on_state_changed)


## Starts the hole again: the ball back on the tee, at rest (FLOW-03, FLOW-04).
func reset() -> void:
	_level.reset()
	_state.reset()


## What is going on in the hole.
func get_status() -> LevelGameState.Status:
	return _state.status


## A ball at rest is ready, holed or still lost: only a ready one shows its cue (BALL-09).
func _on_ball_came_to_rest() -> void:
	_state.ball_stopped()
	if _state.status == LevelGameState.Status.READY:
		_level.ball.show_ready()


func _on_state_changed(status: LevelGameState.Status) -> void:
	status_changed.emit(status)
	if status == LevelGameState.Status.LOST:
		reset()
