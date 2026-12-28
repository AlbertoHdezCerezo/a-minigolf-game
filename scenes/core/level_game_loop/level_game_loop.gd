class_name LevelGameLoop
extends Loop
## The game's flow while a level is played: it starts with the ball on the tee, puts it back
## there when its controller asks or when it is lost, and ends when the ball is holed. Its
## controller's router feeds the drags of the level, its HUD takes presses only while the
## controller is on, and its pinches zoom the level's view, which the HUD shows. It tells a
## LevelGameState what the ball, the cup and the level report, and acts when the status
## changes. A ball that comes to
## rest ready for a shot shows its ready pulse. It feeds the state the time that goes by, and
## its HUD shows the state's shots and time. FLOW-01, FLOW-02, FLOW-03, FLOW-04, FLOW-05,
## HUD-01, HUD-02, HUD-03, SCN-08, BALL-09, ARC-14.

## The hole's status became `status`: each change is sent once.
signal status_changed(status: LevelGameState.Status)

## How the loop ends: the ball was holed (FLOW-02).
const HOLED: StringName = &"holed"
## The key of the level to play in the data the loop starts with: a LevelData, or the path
## of a level file. Without one the loop plays the hole in place again, or [member level_path]
## when there is none.
const LEVEL: StringName = &"level"

## The level file the loop plays when it is started with none.
@export_file("*.json") var level_path: String

## A short wait after holing out, so the cup's drop sound can play (BALL-06).
@export_range(0.0, 3.0, 0.1, "suffix:s") var hole_out_delay: float = 1.0

## The level it plays, also seen behind the menu (ARC-30).
var level: Level:
	get:
		return _level

var _state: LevelGameState = LevelGameState.new()
## Counts the times the ball was holed, so a pause for an earlier drop can't end a later one.
var _drops: int = 0

@onready var _level: Level = %Level
@onready var _controller: LevelGameController = %LevelGameController
@onready var _hud: LevelGameHud = %LevelGameHud


func _ready() -> void:
	_level.ball.shot_taken.connect(_state.ball_shot.unbind(1))
	_level.ball.came_to_rest.connect(_on_ball_came_to_rest)
	_level.course_changed.connect(_on_level_course_changed)
	_level.ball_fell_out.connect(_state.ball_fell_out)
	_state.changed.connect(_on_state_changed)
	_state.shots_changed.connect(_hud.show_shots)
	_state.seconds_changed.connect(_hud.show_time)
	_controller.reset_requested.connect(reset)
	Draggable.connect_all_in(_level, _controller.drag_input_router)
	_controller.enabled_changed.connect(_on_controller_enabled_changed)
	_on_controller_enabled_changed(_controller.enabled)
	_controller.pinch_detector.pinched.connect(_level.camera_rig.zoom_by)
	_controller.pinch_detector.pinch_ended.connect(_level.camera_rig.settle_zoom)
	_level.camera_rig.zoom_changed.connect(_hud.show_zoom)


## The time of the hole runs in physics steps, like the ball: a long frame adds no time the
## ball did not move through (FLOW-05).
func _physics_process(delta: float) -> void:
	_state.tick(delta)


## Starts the hole: the level under [constant LEVEL] in `data`, the one in place, or the one at
## [member level_path].
func _start(data: Dictionary) -> void:
	if not data.has(LEVEL) and _level.course != null:
		reset()
		return
	var given: Variant = data.get(LEVEL, level_path)
	if given is LevelData:
		var level_data: LevelData = given
		_level.open_level(level_data)
	elif given is String:
		var path: String = given
		_level.open_file(path)
	else:
		push_error("LevelGameLoop: '%s' is neither a level nor the path of one." % given)
	reset()


## Starts the hole again: the ball back on the tee, at rest (FLOW-03, FLOW-04).
func reset() -> void:
	_level.reset()
	_state.reset()


## Shows the biome of [param id] around the hole in place, which stays as it is.
func show_biome(id: StringName) -> void:
	_level.show_biome(id)
	_show_ink()


## Goes on with the drag of [param other]: the finger that started the level already aims
## (FLOW-08, ARC-34).
func take_over_drag(other: DragInputRouter) -> void:
	_controller.drag_input_router.take_over(other)


## Shows [param presence] of the HUD, from 0 to 1 (FLOW-08).
func show_hud(presence: float) -> void:
	_hud.show_presence(presence)


## What is going on in the hole.
func get_status() -> LevelGameState.Status:
	return _state.status


## The HUD's ink reads over the sky of the hole's biome.
func _show_ink() -> void:
	if _level.biome != null and _level.biome.sky != null:
		_hud.use_ink_for(_level.biome.sky.top_color)


func _listen_to_the_cup() -> void:
	var cup: Cup = _level.course.cup if _level.course != null else null
	if cup != null:
		cup.ball_entered.connect(_state.ball_entered_cup.unbind(1))
		cup.ball_left.connect(_state.ball_left_cup.unbind(1))


## Another hole is in place: its cup is the one to listen to, its sky the one to read over,
## and the hole starts afresh.
func _on_level_course_changed() -> void:
	_listen_to_the_cup()
	_show_ink()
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
	_hud.show_holed(status == LevelGameState.Status.HOLED)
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


## The HUD answers the player only while this loop has the focus (ARC-17).
func _on_controller_enabled_changed(is_enabled: bool) -> void:
	if not is_enabled:
		UiPress.call_off_all_in(_hud)
		_hud.close_guide()
	_hud.mouse_behavior_recursive = (
		Control.MOUSE_BEHAVIOR_INHERITED if is_enabled else Control.MOUSE_BEHAVIOR_DISABLED
	)
