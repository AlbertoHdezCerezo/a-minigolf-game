class_name ResultNotebook
extends Node3D
## The notebook of a game mode at the end of a level, on a PaperStage: open, its top half up from
## the foot of the screen, with the result written on its page and stickers to go on, to play again
## and to leave. Whoever holds it moves it and says what time it is. FRONT-05, FRONT-06, ARC-40.

## Stickers were pressed.
signal next_pressed
signal retry_pressed
signal leave_pressed
## A finger lifted on the page, and on none of its stickers.
signal page_tapped

## Which game mode's notebook it is. It is set before it comes to its stage.
@export var data: NotebookData
@export var config: ResultConfig

@export_group("Stickers")
## Where each sticker is, right of the middle of the page, and how it is turned, in degrees: leave,
## retry and next, and leave and retry when there is no next level.
@export var three: PackedVector2Array
@export var two: PackedVector2Array
## How large they are when there are three.
@export_range(0.1, 1.0, 0.01) var size_of_three: float = 0.86
## The colour of the way on, which is Retry when there is no next level, and Retry's own.
@export var way_on_color: Color
@export var retry_color: Color

@onready var _notebook: PaperNotebook = %Notebook
@onready var _print: ResultPagePrint = %ResultPagePrint
@onready var _retry_print: StickerPrint = %RetryPrint
@onready var _next: PaperSticker = %Next
@onready var _retry: PaperSticker = %Retry
@onready var _leave: PaperSticker = %Leave
@onready var _feedback: ResultFeedback = %ResultFeedback
@onready var _stickers: Array[PaperSticker] = [_leave, _retry, _next]


## The notebook takes its data as it enters, which is after this.
func _enter_tree() -> void:
	(%Notebook as PaperNotebook).data = data


func _ready() -> void:
	_next.pressed.connect(next_pressed.emit)
	_retry.pressed.connect(retry_pressed.emit)
	_leave.pressed.connect(leave_pressed.emit)
	for sticker: PaperSticker in _stickers:
		sticker.is_enabled = false
		sticker.stuck_down.connect(_feedback.stick)
		sticker.peeled.connect(_feedback.peel)
	_notebook.is_open = true
	_notebook.is_coming_in = true
	_notebook.cover.animate_value(1.0)
	_notebook.height.animate_value(config.top + config.away)
	_notebook.arrive()
	_notebook.drag.drag_started.connect(_on_drag_moved)
	_notebook.drag.drag_moved.connect(_on_drag_moved)
	_notebook.drag.drag_ended.connect(_on_drag_ended.unbind(1))
	_notebook.drag.drag_cancelled.connect(_notebook.stand_back.unbind(1))


## Is the page of [param timeline], as a ResultPagePrint opens it. [param has_next] says whether a
## level follows.
func open(
	timeline: ResultTimeline, is_new_best: bool, failed_words: String, has_next: bool
) -> void:
	_print.open(timeline, is_new_best, failed_words)
	_next.visible = has_next
	_retry_print.color = retry_color if has_next else way_on_color
	# A notebook changed meanwhile drew them before they were laid out.
	for sticker: PaperSticker in _stickers:
		sticker.printed.refresh()
	var places: PackedVector2Array = three if has_next else two
	for index: int in places.size():
		var sticker: PaperSticker = _stickers[index]
		sticker.position.x = places[index].x
		sticker.rotation_degrees.z = places[index].y
		sticker.scale = Vector3.ONE * (size_of_three if has_next else 1.0)
	set_ink(1.0)


## Comes up to where it waits, or is there at once with reduced motion.
func come_up() -> void:
	_go(config.top, config.come_up)


## Goes down out of sight. With reduced motion it stays, for whoever shows it to fade it.
func go_down() -> void:
	set_stickers_enabled(false)
	if not Settings.reduces_motion():
		_go(config.top + config.away, config.go_down)


## Is out of sight at once.
func hide_below() -> void:
	_notebook.height.animate_value(config.top + config.away)


func is_moving() -> bool:
	return _notebook.height.is_moving()


## Moves it by [param delta] seconds.
func step(delta: float) -> void:
	_notebook.step(delta)
	_notebook.place_on(
		get_viewport() as PaperStage,
		get_tree().root.get_visible_rect().size,
		config.designed_height
	)


## Writes the page as it is at [param seconds].
func show_at(seconds: float) -> void:
	_print.show_at(seconds)


## Shows [param share] of what is on the page, its stickers too, from 0 to 1.
func set_ink(share: float) -> void:
	_print.shown = share
	for sticker: PaperSticker in _stickers:
		sticker.shown = share


func set_stickers_enabled(is_enabled: bool) -> void:
	for sticker: PaperSticker in _stickers:
		sticker.is_enabled = is_enabled and sticker.visible


## Returns where on the screen the line of the shot is, [param share] along it.
func line_at(share: float) -> Vector2:
	var across: float = lerpf(-config.line_reach, config.line_reach, share)
	return PaperStage.shown_at(_notebook, Vector3(across, -config.line_down, 0.0))


## Plays the sound of [param cue].
func sound(cue: ResultCue) -> void:
	_feedback.sound(cue)


## Lets the notes that still ring make room.
func hush() -> void:
	_feedback.hush()


## Leans to a mouse at [param at], and lets the corner of the sticker under it down.
## [constant Vector2.INF] is nowhere.
func hover(at: Vector2) -> void:
	if at.is_finite() and _notebook.has_point(at):
		_lean(at)
	else:
		_notebook.stand_back()
	for sticker: PaperSticker in _stickers:
		sticker.hover(at)


func _go(height: float, plan: Vector2) -> void:
	_notebook.height.cancel_waiting()
	if Settings.reduces_motion():
		_notebook.height.animate_value(height)
	else:
		_notebook.height.animate_value(height, plan.y, plan.x)


func _lean(at: Vector2) -> void:
	if Settings.reduces_motion():
		_notebook.stand_back()
		return
	var point: Vector2 = PaperStage.point_on(_notebook, at)
	var half: Vector2 = PaperNotebook.CONFIG.size / 2.0
	_notebook.lean_towards(Vector2(point.x / half.x, point.y / half.y + 1.0))


func _on_drag_moved(drag: DragData) -> void:
	_lean(drag.position)


func _on_drag_ended() -> void:
	_notebook.stand_back()
	page_tapped.emit()
