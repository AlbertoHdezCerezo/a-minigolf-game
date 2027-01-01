class_name SingleHolePage
extends NotebookPage
## What lies on the page of Single Hole: a strip of photos that slides under the finger, and the
## note of the level in the middle, which slides out from behind it once the strip has slowed down.
## A tap on a photo brings it to the middle, and there it plays it. The two only lie on the page, so
## each leans in its own way. Its notebook moves it. It reads the levels, and how the player stands
## with them, each time it opens. FRONT-04, MODE-03, MODE-04, ARC-34, ARC-35.

## The player wants to play the level [param level].
signal play_requested(level: StringName)
## The page is now about the level [param level], which can be played: its note is out.
signal level_focused(level: StringName)
## A photo passes the middle at [param speed] photos per second. Not every one of a fast flick.
signal photo_passed(speed: float)
## The strip comes to rest after it rolled.
signal strip_settled

## The strip is this far on its way in before it takes a finger, and before its note comes.
const _TOUCHABLE: float = 0.06
const _ARRIVED: float = 0.03
## How far out the note is before its sticker can be pressed.
const _READY: float = 0.9
## How many photos each way from the middle have their level picture: a few more than are in sight.
const _LEVEL_PICTURES_EACH_WAY: int = 7
## How far the strip's shadow slides for each degree it leans.
const _SHADOW_SLIDE: float = 1.5

@export var config: SingleHolePageConfig
## The notebook it lies in.
@export var notebook: PaperNotebook

## How far down the screen the notebook is when it is open.
var _open_height: float = 0.0
var _scroll: StripScroll
var _single_hole: SingleHole
var _level_picture_library: LevelPictureLibrary
var _levels: Array[LevelListing] = []
## Whether its photos may have their level pictures, the ones that do, and whether one near the
## middle still waits for its own.
var _can_load_level_pictures: bool = false
var _photos_with_level_picture: Array[int] = []
var _is_level_picture_missing: bool = false
## The photo in the middle when they were last looked at.
var _middle: int = 0
## How far down its roll the strip still is: 1 out of sight under the screen, 0 in its place.
var _away := ParameterSequence.new(1.0)
var _is_leaving_to_play: bool = false
## The level whose note this is, and how far it has slid out.
var _noted: int = -1
var _slid: float = 0.0
## Whether the page has said that it is about that level.
var _is_focus_told: bool = false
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


## Gives it the game mode it is about, and the library of level pictures.
func set_up(single_hole: SingleHole, level_picture_library: LevelPictureLibrary) -> void:
	unload_level_pictures()
	_single_hole = single_hole
	_level_picture_library = level_picture_library
	_refresh()
	load_level_pictures()


## Lets the photos near the middle load their level pictures, one a frame: all of them at once
## would make the game stutter.
func load_level_pictures() -> void:
	_can_load_level_pictures = true
	_is_level_picture_missing = true


## Removes the level pictures from all its photos, so their memory is freed.
func unload_level_pictures() -> void:
	_can_load_level_pictures = false
	for index: int in _photos_with_level_picture:
		_strip.show_level_picture(index, null)
	_photos_with_level_picture.clear()


## The head of the page is left to the notebook: a finger closes it there (FRONT-02).
func fit_to(open_height: float) -> void:
	var size: Vector2 = PaperNotebook.CONFIG.size
	_open_height = open_height
	_page_drag.area = Rect2(-size.x / 2.0, -size.y, size.x, size.y - head)


## The strip comes up from under the screen. Back from a level, it stands where it was left.
func open(delay: float, is_from_level: bool) -> void:
	super(delay, is_from_level)
	_is_focus_told = false
	# Caught on its way out, it stays where it stands, as it is.
	if is_from_level:
		_refresh()
	elif _is_out_of_sight():
		_scroll.jump_to(0)
		_passed = 0
		_is_rolling = false
		_refresh()
	_is_leaving_to_play = false
	_send(0.0, config.come + Vector2(delay, 0.0))


## The strip goes back down under the screen.
func close(is_to_level: bool) -> void:
	super(is_to_level)
	_is_leaving_to_play = is_to_level
	_send(1.0, config.leave_to_play if is_to_level else config.leave)


## Is at once where it was going.
func finish_moving() -> void:
	_away.animate_value(_away.target)
	_show()


## Whether the strip is on its way in or out.
func is_moving() -> bool:
	return _away.is_moving()


## Moves it by [param delta] seconds.
func step(delta: float) -> void:
	_away.step(delta)
	_step_level_pictures()
	if _away.value >= 1.0 and not _away.is_moving():
		visible = false
		return
	_scroll.step(delta)
	_tell_roll(delta)
	_step_note(delta)
	_step_lean(delta)
	_show()


## Shows the levels as the player stands with them now, with the strip where it is.
func _refresh() -> void:
	# The menu can run alone, with no levels.
	if _single_hole == null:
		return
	_levels = _single_hole.listings()
	_scroll.count = _levels.size()
	_strip.show_levels(_levels, config)
	_noted = -1
	_slid = 0.0
	_show()


## Removes the level pictures from the photos left behind, as a long list never holds them all, and
## loads the one of the photo nearest to the middle that has none.
func _step_level_pictures() -> void:
	if not _can_load_level_pictures or _single_hole == null:
		return
	var middle: int = roundi(_scroll.value)
	if middle != _middle:
		_middle = middle
		_is_level_picture_missing = true
		for index: int in range(_photos_with_level_picture.size() - 1, -1, -1):
			if absi(_photos_with_level_picture[index] - middle) > _LEVEL_PICTURES_EACH_WAY:
				_strip.show_level_picture(_photos_with_level_picture[index], null)
				_photos_with_level_picture.remove_at(index)
	if not _is_level_picture_missing:
		return
	for distance: int in _LEVEL_PICTURES_EACH_WAY + 1:
		if _load_level_picture(middle + distance) or _load_level_picture(middle - distance):
			return
	_is_level_picture_missing = false


## Loads the level picture of the photo at [param index], if it has none. Returns whether it did.
func _load_level_picture(index: int) -> bool:
	if not _has_level(index) or index in _photos_with_level_picture:
		return false
	_photos_with_level_picture.append(index)
	_strip.show_level_picture(index, _level_picture_library.picture_of(_levels[index].level))
	return true


func _has_level(index: int) -> bool:
	return index >= 0 and index < _levels.size()


func _send(to: float, move: Vector2) -> void:
	_away.cancel_waiting()
	_away.animate_value(to, move.y, move.x)


## Says when a photo passes the middle, and when the strip comes to rest. One on its way in or out
## says nothing.
func _tell_roll(delta: float) -> void:
	var middle: int = roundi(_scroll.value)
	var is_heard: bool = _away.value < _TOUCHABLE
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
		and _away.value < _ARRIVED
	)
	if _noted != middle or _scroll.speed > config.hurried:
		_slid = maxf(_slid - delta / config.note_in_time, 0.0)
	if not is_calm or not _has_level(middle):
		return
	if _noted != middle and _slid <= 0.0:
		_noted = middle
		_is_focus_told = false
		_note.show_level(_levels[middle])
	elif _noted == middle:
		_slid = minf(_slid + delta / config.note_out_time, 1.0)
		_tell_focus()


## Says which level the page is about, once its note is out and no finger holds the strip: getting
## it ready then takes nothing from what moves. A notebook on its way out says nothing.
func _tell_focus() -> void:
	var is_still: bool = _slid >= 1.0 and _scroll.is_settled()
	if _is_focus_told or not is_still or not notebook.is_open or not _levels[_noted].is_open():
		return
	_is_focus_told = true
	level_focused.emit(_levels[_noted].level.id)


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
	return _away.value >= 0.99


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
	var lean: Vector2 = notebook.get_lean()
	var tilt := Vector2(_strip_x.value - lean.x, _strip_y.value - lean.y)
	# On its way it also swings, so its path bends like its paper. The swing takes the whole way,
	# while it slides ahead: it is still turning when it is nearly there.
	turn += deg_to_rad(_strip_turn.value + config.swing * _away.value)
	var lying := Basis.from_euler(Vector3(deg_to_rad(tilt.x), deg_to_rad(tilt.y), turn))
	# Sent back just before it lands, it goes a little past its place.
	var slid_down: float = pow(maxf(_away.value, 0.0), config.glide)
	transform = (
		Transform3D(lying, Vector3(middle.x, middle.y, config.lift))
		* PhotoStrip.rolled_down(slid_down, _above_the_foot(middle))
	)
	_strip.slide_shadow(Vector2(tilt.y, -tilt.x) * _SHADOW_SLIDE)
	_strip.stand_at(_scroll.value, config.pitch)
	_show_note()
	for drag: PaperDrag in _drags:
		drag.enabled = notebook.is_open and _away.value < _TOUCHABLE


## Returns how far over the foot of the screen [param middle] is, a place in its notebook: the
## notebook is not in the middle of the screen itself.
func _above_the_foot(middle: Vector2) -> float:
	var on_screen: Vector3 = (
		get_parent_node_3d().global_transform * Vector3(middle.x, middle.y, 0.0)
	)
	return on_screen.y + get_tree().root.get_visible_rect().size.y / 2.0


func _show_note() -> void:
	var off: float = absf(_noted - _scroll.value)
	var out: float = smoothstep(0.0, 1.0, _slid)
	out *= smoothstep(config.pulled_in.x, config.pulled_in.y, off)
	out *= smoothstep(_TOUCHABLE, 0.0, _away.value)
	_note.visible = _noted >= 0 and out > 0.002
	_note.set_ready(out > _READY)
	if not _note.visible:
		return
	_note.shown = out if Settings.reduces_motion() else 1.0
	if Settings.reduces_motion():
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
		play_requested.emit(_levels[_noted].level.id)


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
