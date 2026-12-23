class_name LevelGameLoop
extends Loop
## The game's flow while a level is played: it starts with the ball on the tee, puts it back
## there when its controller asks or when it is lost, and ends when the ball is holed. Its
## controller's router feeds the drags of the level. It tells a
## LevelGameState what the ball, the cup and the level report, and acts when the status
## changes. A ball that comes to rest ready for a shot shows its ready pulse. FLOW-01,
## FLOW-02, FLOW-03, FLOW-04, BALL-09, ARC-14.

## The hole's status became `status`: each change is sent once.
signal status_changed(status: LevelGameState.Status)

## How the loop ends: the ball was holed (FLOW-02).
const HOLED: StringName = &"holed"
## The key of the level to play in the data the loop starts with: a LevelData. Without one
## the loop plays the hole its Level was made with.
const LEVEL: StringName = &"level"

## A short wait after holing out, so the cup's drop sound can play (BALL-06).
@export_range(0.0, 3.0, 0.1, "suffix:s") var hole_out_delay: float = 1.0

var _state: LevelGameState = LevelGameState.new()
## Counts the times the ball was holed, so a pause for an earlier drop can't end a later one.
var _drops: int = 0

@onready var _level: Level = %Level
@onready var _controller: LevelGameController = %LevelGameController


func _ready() -> void:
	_level.ball.shot_taken.connect(_state.ball_shot.unbind(1))
	_level.ball.came_to_rest.connect(_on_ball_came_to_rest)
	_level.course_changed.connect(_on_level_course_changed)
	_listen_to_the_cup()
	_level.ball_fell_out.connect(_state.ball_fell_out)
	_state.changed.connect(_on_state_changed)
	_controller.reset_requested.connect(reset)
	Draggable.connect_all_in(_level, _controller.drag_input_router)


## Starts the hole. With a level under [constant LEVEL] in `data`, that level is the hole.
func _start(data: Dictionary) -> void:
	var given: Variant = data.get(LEVEL)
	if given is LevelData:
		var level: LevelData = given
		_level.open_level(level)
	reset()


## Starts the hole again: the ball back on the tee, at rest (FLOW-03, FLOW-04).
func reset() -> void:
	_level.reset()
	_state.reset()


## What is going on in the hole.
func get_status() -> LevelGameState.Status:
	return _state.status


func _listen_to_the_cup() -> void:
	var cup: Cup = _level.course.cup if _level.course != null else null
	if cup != null:
		cup.ball_entered.connect(_state.ball_entered_cup.unbind(1))
		cup.ball_left.connect(_state.ball_left_cup.unbind(1))


## Another hole is in place: its cup is the one to listen to, and the hole starts afresh.
func _on_level_course_changed() -> void:
	_listen_to_the_cup()
	_state.reset()


## A ball at rest is ready, holed or still lost: only a ready one shows its cue (BALL-09).
func _on_ball_came_to_rest() -> void:
	_state.ball_stopped()
	if _state.status == LevelGameState.Status.READY:
		_level.ball.show_ready()


func _on_state_changed(status: LevelGameState.Status) -> void:
	status_changed.emit(status)
	# A holed hole is over: a pull-back must not shoot the ball out of the cup (FLOW-02).
	_level.set_shooting_enabled(status != LevelGameState.Status.HOLED)
	match status:
		LevelGameState.Status.LOST:
			reset()
		LevelGameState.Status.HOLED:
			_end_after_the_drop()
		_:
			pass


## Ends the loop once the drop has sounded. A reset in the meantime calls the end off.
func _end_after_the_drop() -> void:
	_drops += 1
	var drop: int = _drops
	await get_tree().create_timer(hole_out_delay).timeout
	if is_inside_tree() and drop == _drops and get_status() == LevelGameState.Status.HOLED:
		end(HOLED)
