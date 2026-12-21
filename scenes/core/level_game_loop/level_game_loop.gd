class_name LevelGameLoop
extends Loop
## The game's flow while a level is played: it starts with the ball on the tee, puts it back
## there on request or when it is lost, and ends when the ball is holed. It tells a
## LevelGameState what the ball, the cup and the level report, and acts when the status
## changes. A ball that comes to rest ready for a shot shows its ready pulse. FLOW-01,
## FLOW-02, FLOW-03, FLOW-04, BALL-09, ARC-14.

## The hole's status became `status`: each change is sent once.
signal status_changed(status: LevelGameState.Status)

## How the loop ends: the ball was holed (FLOW-02).
const HOLED: StringName = &"holed"
## The input action that resets the hole (FLOW-03).
const RESET_ACTION: StringName = &"reset"
## How many fingers tap to reset the hole on a touch screen (FLOW-03).
const RESET_FINGERS: int = 2

## A short wait after holing out, so the cup's drop sound can play (BALL-06).
@export_range(0.0, 3.0, 0.1, "suffix:s") var hole_out_delay: float = 1.0

var _state: LevelGameState = LevelGameState.new()
## Counts the times the ball was holed, so a pause for an earlier drop can't end a later one.
var _drops: int = 0

@onready var _level: Level = %Level
@onready var _tap_detector: TapDetector = %TapDetector


func _ready() -> void:
	_level.ball.shot_taken.connect(_state.ball_shot.unbind(1))
	_level.ball.came_to_rest.connect(_on_ball_came_to_rest)
	_level.course.cup.ball_entered.connect(_state.ball_entered_cup.unbind(1))
	_level.course.cup.ball_left.connect(_state.ball_left_cup.unbind(1))
	_level.ball_fell_out.connect(_state.ball_fell_out)
	_state.changed.connect(_on_state_changed)
	_tap_detector.tapped.connect(_on_tap_detector_tapped)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(RESET_ACTION):
		reset()
		get_viewport().set_input_as_handled()


func _start(_data: Dictionary) -> void:
	reset()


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
	match status:
		LevelGameState.Status.LOST:
			reset()
		LevelGameState.Status.HOLED:
			_end_after_the_drop()
		_:
			pass


func _on_tap_detector_tapped(finger_count: int) -> void:
	if finger_count == RESET_FINGERS:
		reset()


## Ends the loop once the drop has sounded. A reset in the meantime calls the end off.
func _end_after_the_drop() -> void:
	_drops += 1
	var drop: int = _drops
	await get_tree().create_timer(hole_out_delay).timeout
	if is_inside_tree() and drop == _drops and get_status() == LevelGameState.Status.HOLED:
		end(HOLED)
