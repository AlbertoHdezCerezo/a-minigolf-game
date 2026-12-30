class_name SingleHolePage
extends NotebookPage
## What lies on the page of Single Hole: a strip of photos that slides under the finger, and the
## note of the level in the middle, which slides out from behind it once the strip has slowed down.
## A tap on a photo brings it to the middle, and there it plays it. The two only lie on the page, so
## each leans in its own way. Its notebook moves it. FRONT-04, MODE-03, MODE-04.

## The player wants to play the level at [param index].
signal play_requested(index: int)
## A photo passes the middle at [param speed] photos per second. Not every one of a fast flick.
signal photo_passed(speed: float)
## The strip comes to rest after it rolled.
signal strip_settled

## The strip is this far on its way in before it takes a finger, and before its note comes.
const _TOUCHABLE: float = 0.25
const _ARRIVED: float = 0.12
## How far out the note is before its sticker can be pressed.
const _READY: float = 0.9
## How far the strip's shadow slides for each degree it leans.
const _SHADOW_SLIDE: float = 1.5

@export var config: SingleHolePageConfig
## The notebook it lies in.
@export var notebook: PaperNotebook

## How far down the screen the notebook is when it is open.
var _open_height: float = 0.0
var _scroll: StripScroll
var _levels: Array[LevelListing] = []
## How far to the side the strip still is: 1 out of sight, 0 in its place.
var _aside := PlannedMove.new(1.0)
var _is_leaving_to_play: bool = false
## The level whose note this is, and how far it has slid out.
var _noted: int = -1
var _slid: float = 0.0
var _is_pulled: bool = false
var _strip_x: Spring
var _strip_y: Spring
var _strip_turn: Spring
var _note_x: Spring
var _note_y: Spring
var _note_turn: Spring
var _springs: Array[Spring] = []
## The photo last in the middle, how long ago one was heard to pass, and whether the strip rolls.
var _passed: int = 0
var _since_passed: float = INF
var _is_rolling: bool = false
var _drags: Array[PaperDrag] = []

@onready var _strip: PhotoStrip = %PhotoStrip
@onready var _note: LevelNote = %LevelNote
@onready var _page_drag: PaperDrag = %PageDrag
@onready var _strip_drag: PaperDrag = %StripDrag


func _ready() -> void:
	super()
	_scroll = StripScroll.new(config)
	_strip_x = Spring.new(0.0, config.strip_rate, config.strip_damping)
	_strip_y = Spring.new(0.0, config.strip_rate, config.strip_damping)
	_strip_turn = Spring.new(0.0, config.strip_rate, config.strip_damping)
	_note_x = Spring.new(0.0, config.note_rate, config.note_damping)
	_note_y = Spring.new(0.0, config.note_rate, config.note_damping)
	_note_turn = Spring.new(0.0, config.note_rate, config.note_damping)
	_springs = [_strip_x, _strip_y, _strip_turn, _note_x, _note_y, _note_turn]
	_drags = [_page_drag, _strip_drag]
	_page_drag.piece = notebook
	for drag: PaperDrag in _drags:
		drag.drag_started.connect(_on_drag_started)
		drag.drag_moved.connect(_on_drag_moved)
		drag.drag_ended.connect(_on_drag_ended)
		drag.drag_cancelled.connect(_on_drag_cancelled.unbind(1))
	_note.play_pressed.connect(_ask_to_play)
	_show()


## Offers [param levels], each with its picture. One without a picture yet shows an empty photo.
func show_levels(levels: Array[LevelListing], pictures: Array[Texture2D] = []) -> void:
	_levels = levels
	_scroll.count = levels.size()
	_strip.show_levels(levels, pictures, config)
	_noted = -1
	_slid = 0.0
	_show()


## The head of the page is left to the notebook: a finger closes it there (FRONT-02).
func fit_to(open_height: float) -> void:
	var size: Vector2 = PaperNotebook.CONFIG.size
	_open_height = open_height
	_page_drag.area = Rect2(-size.x / 2.0, -size.y, size.x, size.y - head)


## The strip comes in from the side. Back from a level, it stands where it was left.
func open(delay: float, is_from_level: bool) -> void:
	super(delay, is_from_level)
	# Caught on its way out, it stays where it stands.
	if not is_from_level and _is_out_of_sight():
		_scroll.jump_to(0)
		_passed = 0
		_is_rolling = false
		_slid = 0.0
	_is_leaving_to_play = false
	_send(0.0, config.come + Vector2(delay, 0.0))


## The strip leaves to the side.
func close(is_to_level: bool) -> void:
	super(is_to_level)
	_is_leaving_to_play = is_to_level
	_send(1.0, config.leave_to_play if is_to_level else config.leave)


## Is at once where it was going.
func finish_moving() -> void:
	_aside.hold(_aside.target)
	_show()


## Whether the strip is on its way in or out.
func is_moving() -> bool:
	return _aside.is_moving()


## Moves it by [param delta] seconds.
func step(delta: float) -> void:
	_aside.step(delta)
	if _aside.value >= 1.0 and not _aside.is_moving():
		visible = false
		return
	_scroll.step(delta)
	_tell_roll(delta)
	_step_note(delta)
	_step_lean(delta)
	_show()


func _send(to: float, move: Vector2) -> void:
	_aside.clear()
	_aside.send(to, move.x, move.y)


## Says when a photo passes the middle, and when the strip comes to rest. One on its way in or out
## says nothing.
func _tell_roll(delta: float) -> void:
	var middle: int = roundi(_scroll.value)
	var is_heard: bool = _aside.value < _TOUCHABLE
	_since_passed += delta
	if middle != _passed:
		_passed = middle
		if is_heard and _since_passed >= config.photo_gap:
			_since_passed = 0.0
			photo_passed.emit(_scroll.speed)
	if _scroll.speed > config.hurried:
		_is_rolling = true
	elif _is_rolling and _scroll.is_settled():
		_is_rolling = false
		if is_heard:
			strip_settled.emit()


## The note comes out when the strip has slowed down, once the one before is back in. It is only
## written then: the ones the strip passes by are never needed.
func _step_note(delta: float) -> void:
	var middle: int = roundi(_scroll.value)
	var is_calm: bool = (
		_scroll.speed < config.calm
		and absf(middle - _scroll.value) < config.near
		and _aside.value < _ARRIVED
	)
	if _noted != middle or _scroll.speed > config.hurried:
		_slid = maxf(_slid - delta / config.note_in_time, 0.0)
	if not is_calm or middle < 0 or middle >= _levels.size():
		return
	if _noted != middle and _slid <= 0.0:
		_noted = middle
		_note.show_level(_levels[middle])
	elif _noted == middle:
		_slid = minf(_slid + delta / config.note_out_time, 1.0)


func _step_lean(delta: float) -> void:
	var lean: Vector2 = notebook.get_lean_target()
	_strip_x.target = lean.x * config.strip_lean.x
	_strip_y.target = lean.y * config.strip_lean.x
	_strip_turn.target = lean.y * config.strip_lean.y
	_note_x.target = lean.x * config.note_lean.x
	_note_y.target = lean.y * config.note_lean.x
	_note_turn.target = lean.y * config.note_lean.y
	for spring: Spring in _springs:
		spring.step(delta)


func _is_out_of_sight() -> bool:
	return _aside.value >= 0.99


func _show() -> void:
	visible = not _is_out_of_sight() and not _levels.is_empty()
	if not visible:
		_page_drag.enabled = false
		_strip_drag.enabled = false
		return
	var turn: float = deg_to_rad(config.turn)
	# For a level, it leaves by itself while the notebook drops away under it.
	var top: float = notebook.height.value if _is_leaving_to_play else _open_height
	var middle := Vector2(config.place.x, top - config.place.y)
	middle += Vector2.from_angle(turn) * _aside.value * config.aside
	position = Vector3(middle.x, middle.y, config.lift)
	var lean: Vector2 = notebook.get_lean()
	var tilt := Vector2(_strip_x.value - lean.x, _strip_y.value - lean.y)
	rotation = Vector3(deg_to_rad(tilt.x), deg_to_rad(tilt.y), turn + deg_to_rad(_strip_turn.value))
	_strip.slide_shadow(Vector2(tilt.y, -tilt.x) * _SHADOW_SLIDE)
	_strip.stand_at(_scroll.value, config.pitch)
	_show_note()
	for drag: PaperDrag in _drags:
		drag.enabled = notebook.is_open and _aside.value < _TOUCHABLE


func _show_note() -> void:
	var off: float = absf(_noted - _scroll.value)
	var out: float = smoothstep(0.0, 1.0, _slid)
	out *= smoothstep(config.pulled_in.x, config.pulled_in.y, off)
	out *= smoothstep(0.2, 0.0, _aside.value)
	_note.visible = _noted >= 0 and out > 0.002
	_note.set_ready(out > _READY)
	if not _note.visible:
		return
	_note.shown = out if is_motion_reduced else 1.0
	if is_motion_reduced:
		out = 1.0
	var width: float = _note.get_width()
	var in_place: float = config.note_left + width - config.place.x
	var down: float = (_noted - _scroll.value) * config.pitch
	_note.position = Vector3(in_place + (width - 8.0) * (1.0 - out), -down, -2.0)
	_note.rotation = Vector3(
		deg_to_rad(_note_x.value - _strip_x.value),
		deg_to_rad(_note_y.value - _strip_y.value),
		deg_to_rad((config.note_turn + _note_turn.value - _strip_turn.value) * out)
	)
	# What of it is still behind the strip must not show on its far side.
	var across: Vector3 = global_basis.x.normalized()
	_note.hide_past(Plane(across, across.dot(global_position)))


func _ask_to_play() -> void:
	if _noted >= 0 and _levels[_noted].is_open():
		play_requested.emit(_noted)


func _on_drag_started(drag: DragData) -> void:
	_is_pulled = false
	touched.emit(drag.position)


func _on_drag_moved(drag: DragData) -> void:
	touched.emit(drag.position)
	var up: float = drag.start_position.y - drag.position.y
	if not _is_pulled and drag.start_position.distance_to(drag.position) > config.tap_reach:
		_is_pulled = true
		_scroll.hold()
	if _is_pulled:
		_scroll.pull(up / config.pitch)


func _on_drag_ended(drag: DragData) -> void:
	let_go.emit()
	if _is_pulled:
		_scroll.let_go(-drag.velocity.y / config.pitch)
	else:
		_tap(PaperStage.point_on(self, drag.position))
	_is_pulled = false


func _on_drag_cancelled() -> void:
	let_go.emit()
	if _is_pulled:
		_scroll.let_go(0.0)
	_is_pulled = false


## A tap on a photo brings it to the middle, and plays the one that is there.
func _tap(at: Vector2) -> void:
	if not _strip_drag.area.has_point(at):
		return
	var index: int = roundi(_scroll.value - at.y / config.pitch)
	if index == _scroll.target and index == _noted:
		_ask_to_play()
	else:
		_scroll.go_to(index)
