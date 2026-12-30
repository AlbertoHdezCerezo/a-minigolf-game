class_name PauseLoop
extends Loop
## The pause of a level: a sheet of paper comes up from the foot of the screen, with stickers to
## start the level again and to leave it. It ends as soon as the player says what comes next, and
## the sheet goes away meanwhile. A finger dragged anywhere but on a sticker goes on playing, and is
## already a shot; so does a tap outside the sheet. It knows nothing of the level but what it is
## started with. Out of sight, it draws nothing.
## FLOW-09, FLOW-06, ARC-17, ARC-38.

## The player drags to play on. Sent before the loop ends, with the drag still under way in
## [param drag].
signal play_requested(drag: DragInputRouter)
## [param presence] of the sheet shows now, from 0 to 1.
signal presence_changed(presence: float)

## How the loop ends: the level goes on as it was.
const RESUMED: StringName = &"resumed"
## How the loop ends: the level starts again.
const RESTARTED: StringName = &"restarted"
## How the loop ends: the player leaves the level.
const LEFT: StringName = &"left"
## The key of the name of the level in the data the loop starts with.
const LEVEL_NAME: StringName = &"level_name"
## The key of the best results of the level, an Array[LevelResult], in the data the loop starts
## with. Without them it shows none.
const BEST: StringName = &"best"

## How long the sheet takes to come up, and to go away.
@export_range(0.01, 2.0, 0.01, "suffix:s") var open_time: float = 0.45
@export_range(0.01, 2.0, 0.01, "suffix:s") var close_time: float = 0.35
## How long it takes to fade with reduced motion.
@export_range(0.01, 1.0, 0.01, "suffix:s") var fade_time: float = 0.15

## Whether the sheet only fades, and does not lean. The device says so until someone else does.
var is_motion_reduced: bool = DeviceMotion.is_reduced():
	set(value):
		is_motion_reduced = value
		if is_node_ready():
			_sheet.is_motion_reduced = value

## How much of the sheet shows: 0 away, 1 fully there.
var _presence: float = 0.0
var _move: Tween
## Where the finger on the level went down.
var _pressed_at: Vector2

@onready var _controller: PaperController = %PaperController
@onready var _level_pull: LevelPull = %LevelPull
@onready var _stage: PaperStage = %PaperStage
@onready var _sheet: PauseSheet = %PauseSheet
@onready var _layer: CanvasLayer = %PaperLayer
@onready var _picture: PaperPicture = %PaperPicture


func _ready() -> void:
	Draggable.connect_all_in(self, _controller.drag_input_router)
	_controller.hovered.connect(_sheet.hover)
	_level_pull.drag_started.connect(_on_level_pull_drag_started)
	_level_pull.drag_ended.connect(_on_level_pull_drag_let_go.unbind(1))
	_level_pull.drag_cancelled.connect(_on_level_pull_drag_let_go.unbind(1))
	_level_pull.pulled.connect(_on_level_pull_pulled)
	_level_pull.tapped.connect(_on_level_pull_tapped)
	_sheet.start_again_pressed.connect(end.bind(RESTARTED))
	_sheet.leave_pressed.connect(end.bind(LEFT))
	_sheet.is_motion_reduced = is_motion_reduced
	get_tree().root.size_changed.connect(func() -> void: _show_at(_presence))
	_show_at(0.0)


func _start(data: Dictionary) -> void:
	var level_name: String = data.get(LEVEL_NAME, "")
	var best: Array[LevelResult] = []
	if data.has(BEST):
		best = data[BEST]
	_sheet.show_level(level_name, best)
	_go_to(1.0, open_time, Tween.EASE_OUT)


func _end() -> void:
	_sheet.hover(Vector2.INF)
	_go_to(0.0, close_time, Tween.EASE_IN)


## Moves the sheet from wherever it is.
func _go_to(presence: float, time: float, ease_type: Tween.EaseType) -> void:
	if _move:
		_move.kill()
	_move = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(ease_type)
	_move.tween_method(_show_at, _presence, presence, fade_time if is_motion_reduced else time)


func _show_at(presence: float) -> void:
	_presence = presence
	var is_shown: bool = presence > 0.0
	_layer.visible = is_shown
	_stage.process_mode = PROCESS_MODE_INHERIT if is_shown else PROCESS_MODE_DISABLED
	if _stage.is_away == is_shown:
		_stage.is_away = not is_shown
	_sheet.rise(1.0 if is_motion_reduced else presence)
	# The picture is premultiplied, so all of it fades and not only its opacity.
	_picture.modulate = Color.WHITE * (presence if is_motion_reduced else 1.0)
	presence_changed.emit(presence)


func _on_level_pull_drag_started(drag: DragData) -> void:
	_pressed_at = drag.start_position
	_sheet.lean_towards(_pressed_at)


func _on_level_pull_drag_let_go() -> void:
	_sheet.lean_towards(Vector2.INF)


func _on_level_pull_pulled() -> void:
	play_requested.emit(_controller.drag_input_router)
	end(RESUMED)


## A tap on the paper is no answer; one on the level is.
func _on_level_pull_tapped() -> void:
	if not _sheet.has_point(_pressed_at):
		end(RESUMED)
