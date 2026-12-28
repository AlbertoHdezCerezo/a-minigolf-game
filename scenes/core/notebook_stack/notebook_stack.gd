class_name NotebookStack
extends Node3D
## The notebooks of the menu, on a PaperStage, one for each game mode: which one is open, and
## who moves first when that changes. A tap or a pull opens and closes them, and they lean to
## the finger or the mouse. Its children are the notebooks, named after their pages, the later
## over the earlier. With reduced motion, a page gives way to the next with a short fade.
## FRONT-01, FRONT-02.

## The menu goes to [param page]: its notebooks have begun to move.
signal page_changed(page: StringName)

## The pages: none open, one for each notebook, and all off the screen.
const LANDING: StringName = &"landing"
const JOURNEY: StringName = &"journey"
const SINGLE_HOLE: StringName = &"single_hole"
const AWAY: StringName = &"away"
## The picture is premultiplied: to fade, its colours go with its alpha.
const _FADED := Color(0.0, 0.0, 0.0, 0.0)

@export var config: NotebookMovesConfig
## What shows the stage, faded with reduced motion.
@export var picture: CanvasItem
## The sticker on the Journey page that leads back.
@export var close: PaperSticker
## What lies on the page of Single Hole.
@export var single_hole_page: SingleHolePage

## The page the menu is on, or on its way to.
var page: StringName = AWAY
## Whether nothing moves by itself. The device says so until someone else does.
var is_motion_reduced: bool = DeviceMotion.is_reduced()

var _notebooks: Dictionary[StringName, PaperNotebook] = {}
## Where a notebook was going when a finger took it.
var _pulled_from: float = 0.0
## Whether the notebook a finger took follows it. One on its way somewhere does not: it would
## jump, or stay in the way of a cover. Only the end of the pull counts then.
var _is_following: bool = false
var _fade: Tween


func _ready() -> void:
	if get_viewport() is not PaperStage or picture == null:
		push_error("%s needs a PaperStage to stand on and its picture." % get_path())
		set_process(false)
		return
	var over: int = 0
	for notebook: PaperNotebook in find_children("*", "PaperNotebook", false, false):
		var id := StringName(String(notebook.name).to_snake_case())
		_notebooks[id] = notebook
		notebook.drag.priority = over
		over += 1
		notebook.drag.drag_started.connect(_on_notebook_drag_started.bind(id))
		notebook.drag.drag_moved.connect(_on_notebook_drag_moved.bind(id))
		notebook.drag.drag_ended.connect(_on_notebook_drag_ended.bind(id))
		notebook.drag.drag_cancelled.connect(_on_notebook_drag_cancelled.bind(id))
	if close:
		close.pressed.connect(show_page.bind(LANDING))
	if single_hole_page:
		single_hole_page.fit_to(config.get_places(SINGLE_HOLE))
		single_hole_page.touched.connect(func(at: Vector2) -> void: _lean(SINGLE_HOLE, at))
		single_hole_page.let_go.connect(_notebooks[SINGLE_HOLE].stand_back)
	put_on(LANDING)


func _process(delta: float) -> void:
	for id: StringName in _notebooks:
		_notebooks[id].step(delta)
		if page == AWAY and not _notebooks[id].height.is_moving():
			# Out of sight, it is closed, for when the menu comes back.
			_notebooks[id].cover.hold(0.0)
	if single_hole_page:
		single_hole_page.step(delta)
	_place()


## Goes to [param to]. Asked again halfway, everything turns from where it is.
func show_page(to: StringName) -> void:
	if to == page or not _send(to):
		return
	if is_motion_reduced:
		_fade_over()
	page_changed.emit(to)


## Is on [param to] at once, without any move.
func put_on(to: StringName) -> void:
	if to != page:
		_send(to)
	_arrive()


## Whether anything is on its way.
func is_moving() -> bool:
	if _fade and _fade.is_running():
		return true
	for id: StringName in _notebooks:
		if _notebooks[id].height.is_moving() or _notebooks[id].cover.is_moving():
			return true
	return single_hole_page != null and single_hole_page.is_moving()


## Puts every notebook under its place, until it is let in. With reduced motion they are in.
func wait_below() -> void:
	for id: StringName in _notebooks:
		_notebooks[id].drop.rate = config.come_in_rate
		_notebooks[id].drop.damping = config.come_in_damping
		_notebooks[id].drop.jump_to(0.0 if is_motion_reduced else config.wait_below)
	_place()


## Lets the first [param count] notebooks come up to their places. While all of them leave, the
## ones still to come in stay out of sight.
func let_in(count: int) -> void:
	if page == AWAY:
		return
	for id: StringName in _notebooks:
		if count <= 0:
			return
		_notebooks[id].drop.target = 0.0
		count -= 1


## Leans the notebook under a mouse at [param at] towards it, as it does to a finger, and lets the
## others stand back.
func hover(at: Vector2) -> void:
	var over: StringName = &""
	if page != AWAY and at.is_finite():
		for id: StringName in _notebooks:
			if _notebooks[id].has_point(at):
				over = id
	for id: StringName in _notebooks:
		if id == over:
			_lean(id, at)
		else:
			_notebooks[id].stand_back()


## Returns the notebook of [param id].
func get_notebook(id: StringName) -> PaperNotebook:
	return _notebooks[id]


## Plans every move to [param to]. False when there is no way there.
func _send(to: StringName) -> bool:
	var change: NotebookChange = config.get_change(page, to, LANDING)
	if change == null:
		push_error("NotebookStack: no way to the page %s." % to)
		return false
	_send_single_hole_page(page, to)
	page = to
	_is_following = false
	if close:
		close.is_enabled = to == JOURNEY
	for id: StringName in _notebooks:
		_notebooks[id].height.clear()
		_notebooks[id].cover.clear()
		_notebooks[id].is_open = id == to
		# The mouse may lie still over one that leaves.
		_notebooks[id].stand_back()
	for move: NotebookMove in change.moves:
		var notebook: PaperNotebook = _notebooks[move.notebook]
		if move.part == NotebookMove.Part.COVER:
			notebook.cover.send(1.0 if move.is_turned else 0.0, move.wait, move.time)
		else:
			var height: float = config.get_places(move.notebook).get_height(move.place)
			notebook.height.send(height, move.wait, move.time)
	if to != AWAY:
		_close_all_but(to)
		let_in(_notebooks.size())
	return true


func _send_single_hole_page(from: StringName, to: StringName) -> void:
	if single_hole_page == null:
		return
	single_hole_page.is_motion_reduced = is_motion_reduced
	if to == SINGLE_HOLE:
		single_hole_page.come(from == JOURNEY, from == AWAY)
	elif from == SINGLE_HOLE:
		single_hole_page.leave(to == AWAY)


## Closes what the table takes for closed: a change asked for early leaves a cover open.
func _close_all_but(id: StringName) -> void:
	for other: StringName in _notebooks:
		if other != id and _notebooks[other].cover.target > 0.0:
			_notebooks[other].cover.send(0.0, 0.0, config.return_time)


func _arrive() -> void:
	for id: StringName in _notebooks:
		_notebooks[id].arrive()
	if single_hole_page:
		single_hole_page.arrive()
	_place()


## Fades what shows out, puts everything in its place, and fades it back in.
func _fade_over() -> void:
	set_process(false)
	if _fade:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(picture, ^"modulate", _FADED, config.fade_time)
	_fade.tween_callback(_arrive)
	_fade.tween_callback(set_process.bind(true))
	_fade.tween_property(picture, ^"modulate", Color.WHITE, config.fade_time)


func _place() -> void:
	var stage := get_viewport() as PaperStage
	var screen: Vector2 = get_tree().root.get_visible_rect().size
	for id: StringName in _notebooks:
		_notebooks[id].place_on(stage, screen, config.designed_height)


func _lean(id: StringName, at: Vector2) -> void:
	if is_motion_reduced:
		return
	var screen: Vector2 = get_tree().root.get_visible_rect().size
	var off_middle: Vector2 = at - screen / 2.0
	var half_width: float = PaperNotebook.CONFIG.size.x / 2.0
	_notebooks[id].lean_towards(
		Vector2(off_middle.x / half_width, -off_middle.y / (screen.y / 2.0))
	)


## Whether a tap at [param at] on the open notebook closes it.
func _is_on_head(id: StringName, at: Vector2) -> bool:
	var point: Vector2 = PaperStage.point_on(_notebooks[id], at)
	return point.y > -config.get_places(id).head


func _on_notebook_drag_started(drag: DragData, id: StringName) -> void:
	_pulled_from = _notebooks[id].height.target
	_is_following = not _notebooks[id].height.is_moving()
	_lean(id, drag.position)


func _on_notebook_drag_moved(drag: DragData, id: StringName) -> void:
	_lean(id, drag.position)
	var up: float = drag.start_position.y - drag.position.y
	if not _is_following or (absf(up) <= config.tap_reach and not _is_pulled(id)):
		return
	var follows: float = up
	if id == page and up > 0.0:
		follows *= config.held_back.x
	elif id != page and up < 0.0:
		follows *= config.held_back.y
	_notebooks[id].height.hold(_pulled_from - follows)


func _on_notebook_drag_ended(drag: DragData, id: StringName) -> void:
	_notebooks[id].stand_back()
	var up: float = drag.start_position.y - drag.position.y
	var speed: float = -drag.velocity.y
	var is_tap: bool = (
		drag.start_position.distance_to(drag.position) < config.tap_reach and not _is_pulled(id)
	)
	_let_go(id)
	if id == page:
		var is_pulled_down: bool = up < -config.pull_closed.x or speed < -config.pull_closed.y
		if is_pulled_down or (is_tap and _is_on_head(id, drag.position)):
			show_page(LANDING)
	elif is_tap or up > config.pull_open.x or speed > config.pull_open.y:
		show_page(id)


func _on_notebook_drag_cancelled(_drag: DragData, id: StringName) -> void:
	_notebooks[id].stand_back()
	_let_go(id)


func _is_pulled(id: StringName) -> bool:
	return _is_following and not is_equal_approx(_notebooks[id].height.target, _pulled_from)


## Sends a notebook that was pulled back to where it was.
func _let_go(id: StringName) -> void:
	if not _is_pulled(id):
		return
	if is_motion_reduced:
		_notebooks[id].height.hold(_pulled_from)
	else:
		_notebooks[id].height.send(_pulled_from, 0.0, config.return_time)
