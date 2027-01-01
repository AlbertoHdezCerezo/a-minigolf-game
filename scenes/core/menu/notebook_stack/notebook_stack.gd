class_name NotebookStack
extends Node3D
## The notebooks of the menu, on a PaperStage, one for each game mode and one for the settings:
## which one is open, and who moves first when that changes. A tap or a pull opens and closes
## them, and they lean to the finger or the mouse. Its children are the notebooks, named after
## their pages, the later over the earlier. One more is one more child, with a layer over the one
## before and its NotebookPage inside. With reduced motion, a page gives way to the next with a
## short fade.
## FRONT-01, FRONT-02, FRONT-08.

## The menu goes to [param page]: its notebooks have begun to move.
signal page_changed(page: StringName)

## The pages: none open, one for each notebook, and all off the screen.
const LANDING: StringName = &"landing"
const JOURNEY: StringName = &"journey"
const SINGLE_HOLE: StringName = &"single_hole"
const SETTINGS: StringName = &"settings"
const AWAY: StringName = &"away"
## The picture is premultiplied: to fade, its colours go with its alpha.
const _FADED := Color(0.0, 0.0, 0.0, 0.0)

@export var config: NotebookMovesConfig
## Where the notebook at the end of a level is, which one of these can take the place of.
@export var result: ResultConfig
## What shows the stage, faded with reduced motion.
@export var picture: CanvasItem

## The page the menu is on, or on its way to.
var page: StringName = AWAY
## How many times faster than usual they come in one after another.
var come_in_pace: float = 1.0
## Whether nothing moves by itself. The device says so until someone else does.
var is_motion_reduced: bool = DeviceMotion.is_reduced()

## The notebooks by their pages, in their order, and what lies on the page of each.
var _notebooks: Dictionary[StringName, PaperNotebook] = {}
var _pages: Dictionary[StringName, NotebookPage] = {}
## Seconds since they began to come in, one after another. Below zero when they do not.
var _coming_in: float = -1.0
## Where a notebook was going when a finger took it.
var _pulled_from: float = 0.0
## Whether the notebook a finger took follows it. One on its way somewhere does not: it would
## jump, or stay in the way of a cover. Only the end of the pull counts then.
var _is_following: bool = false
var _fade: Tween

@onready var _feedback: MenuFeedback = %MenuFeedback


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
		for own: NotebookPage in notebook.find_children("*", "NotebookPage", true, false):
			_pages[id] = own
			own.fit_to(config.get_open_height(_notebooks.size() - 1))
			own.close_requested.connect(show_page.bind(LANDING))
			own.touched.connect(_on_page_touched.bind(id))
			own.let_go.connect(notebook.stand_back)
	for sticker: PaperSticker in find_children("*", "PaperSticker", true, false):
		sticker.stuck_down.connect(_feedback.stick)
		sticker.peeled.connect(_feedback.peel)
	put_on(LANDING)


func _process(delta: float) -> void:
	_come_in(delta)
	for id: StringName in _notebooks:
		_notebooks[id].step(delta)
		if page == AWAY and not _notebooks[id].height.is_moving():
			# Out of sight, it is closed, for when the menu comes back.
			_notebooks[id].cover.hold(0.0)
			_notebooks[id].leaf.hold(1.0)
	for id: StringName in _pages:
		_pages[id].step(delta)
	_place()


## Goes to [param to]. Asked again halfway, everything turns from where it is. From the end of a
## level, [param is_from_result], its notebook is the one the player already sees: half up and open
## at a blank leaf, which turns as it rises (FRONT-05).
func show_page(to: StringName, is_from_result: bool = false) -> void:
	if to == page or not _send(to, is_from_result):
		return
	if is_from_result and not is_motion_reduced:
		_take_the_place_of_the_result(_notebooks[to])
	if is_motion_reduced:
		_fade_over()
		if to != AWAY:
			_feedback.rustle()
	page_changed.emit(to)


## Puts [param notebook] where the one at the end of the level is, and plans its way from there.
func _take_the_place_of_the_result(notebook: PaperNotebook) -> void:
	var open_height: float = notebook.height.target
	notebook.height.hold(result.top)
	notebook.cover.hold(1.0)
	notebook.leaf.hold(0.0)
	# One that was never let in is still under its place.
	notebook.drop.jump_to(0.0)
	notebook.settle()
	_plan(notebook.height, open_height, config.rise_from_result)
	_plan(notebook.leaf, 1.0, config.turn_leaf)
	_place()


## Is on [param to] at once, without any move.
func put_on(to: StringName) -> void:
	if to != page:
		_send(to)
	_arrive()


## Whether anything is on its way.
func is_moving() -> bool:
	if _fade and _fade.is_running():
		return true
	for notebook: PaperNotebook in _notebooks.values():
		if notebook.height.is_moving() or notebook.cover.is_moving() or notebook.leaf.is_moving():
			return true
	for id: StringName in _pages:
		if _pages[id].is_moving():
			return true
	return false


## Puts every notebook under its place, until they are let in. With reduced motion they are in.
func wait_below() -> void:
	_coming_in = -1.0
	var below: float = config.get_wait_below(_notebooks.size())
	for id: StringName in _notebooks:
		_notebooks[id].drop.rate = config.come_in_rate
		_notebooks[id].drop.damping = config.come_in_damping
		_notebooks[id].drop.jump_to(0.0 if is_motion_reduced else below)
	_place()


## Lets the notebooks come up to their places, one after another. While all of them leave, the
## ones still to come in stay out of sight.
func let_in() -> void:
	if page != AWAY:
		_coming_in = 0.0
		for id: StringName in _notebooks:
			_notebooks[id].is_coming_in = true
		_come_in(0.0)


## Leans the notebook under a mouse at [param at] towards it, as it does to a finger, and lets the
## others stand back. The stickers on its page answer the mouse too.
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
	for id: StringName in _pages:
		_pages[id].hover(at if id == over else Vector2.INF)


## Returns the notebook of [param id].
func get_notebook(id: StringName) -> PaperNotebook:
	return _notebooks[id]


## Returns what lies on the page of [param id].
func get_page(id: StringName) -> NotebookPage:
	return _pages[id]


## Plans every move to [param to], [param is_from_result] or not. False when there is no such page.
func _send(to: StringName, is_from_result: bool = false) -> bool:
	if to != LANDING and to != AWAY and not _notebooks.has(to):
		push_error("NotebookStack: no way to the page %s." % to)
		return false
	var from: StringName = page
	var ids: Array[StringName] = _notebooks.keys()
	var opening: int = ids.find(to)
	var closing: Array[int] = _find_open(opening)
	var clear: float = 0.0 if closing.is_empty() or closing.max() == 0 else config.after_the_upper
	var later: float = 0.0 if closing.is_empty() else clear + config.after_closing
	if from == AWAY and opening >= 0 and not is_from_result:
		later = maxf(later, config.after_pause)
	page = to
	_is_following = false
	_send_pages(from, later)
	for index: int in ids.size():
		var notebook: PaperNotebook = _notebooks[ids[index]]
		notebook.height.clear()
		notebook.cover.clear()
		notebook.leaf.clear()
		notebook.is_open = index == opening
		notebook.is_coming_in = from == AWAY and (to == LANDING or index == opening)
		# The mouse may lie still over one that leaves.
		notebook.stand_back()
		if to == AWAY:
			_plan(notebook.height, config.off_screen, config.go_away, clear)
		elif to == LANDING:
			_send_to_its_place(index, index in closing, clear, from == AWAY)
		else:
			_send_to_open(index, opening, index in closing, later)
	_coming_in = -1.0
	if to != AWAY:
		for id: StringName in _notebooks:
			_notebooks[id].drop.target = 0.0
	return true


## Returns the notebooks whose cover is not closed, but for the one at [param opening]. A change
## asked for early finds one that was still on its way.
func _find_open(opening: int) -> Array[int]:
	var open: Array[int] = []
	for index: int in _notebooks.size():
		var notebook: PaperNotebook = _notebooks.values()[index]
		if index != opening and notebook.cover.value > 0.0:
			open.append(index)
	return open


## Back to the landing page: one that was open closes and sinks, out of the way of the others.
func _send_to_its_place(index: int, is_closing: bool, clear: float, is_from_away: bool) -> void:
	var notebook: PaperNotebook = _notebooks.values()[index]
	var height: float = config.get_closed_height(index, _notebooks.size())
	if is_closing:
		_close(notebook, clear)
		_plan(notebook.height, height, config.sink, clear)
	elif is_from_away:
		_plan(notebook.height, height, config.come_back, index * config.stagger)
	else:
		_plan(notebook.height, config.off_screen, config.step_aside)
		_plan(notebook.height, height, config.gather, clear + index * config.stagger)


## To the notebook at [param opening], [param later] than usual when another has to close first:
## that one closes and makes way for it, and the others come back once its cover has turned.
func _send_to_open(index: int, opening: int, is_closing: bool, later: float) -> void:
	var notebook: PaperNotebook = _notebooks.values()[index]
	if index == opening:
		if later > 0.0:
			# Where it peeps out it would be in the way of the cover that closes.
			_plan(notebook.height, config.off_screen, config.step_aside)
		_plan(notebook.height, config.get_open_height(index), config.rise, later)
		_plan(notebook.cover, 1.0, config.turn_open, later)
		if notebook.cover.value <= 0.0:
			notebook.leaf.hold(1.0)
		elif notebook.leaf.value < 1.0:
			_plan(notebook.leaf, 1.0, config.turn_open, later)
		return
	if is_closing:
		var clear: float = later - config.after_closing
		_close(notebook, clear)
		_plan(notebook.height, config.off_screen, config.make_way, clear)
	else:
		_plan(notebook.height, config.off_screen, config.step_aside)
	var height: float = config.get_peep_height(index, opening, _notebooks.size())
	_plan(notebook.height, height, config.peep_out, later + index * config.stagger)


## Closes the cover of [param notebook]. A leaf still on its way over goes back under it.
func _close(notebook: PaperNotebook, later: float) -> void:
	_plan(notebook.cover, 0.0, config.turn_closed, later)
	if notebook.leaf.value < 1.0:
		_plan(notebook.leaf, 0.0, config.turn_closed, later)


func _plan(move: PlannedMove, to: float, plan: Vector2, later: float = 0.0) -> void:
	move.send(to, plan.x + later, plan.y)


## The page that was open closes, and the next one opens, later when another closes first.
func _send_pages(from: StringName, later: float) -> void:
	for id: StringName in _pages:
		_pages[id].is_motion_reduced = is_motion_reduced
	if _pages.has(from):
		_pages[from].close(page == AWAY)
	if _pages.has(page):
		_pages[page].open(later, from == AWAY)


## Lets in the ones whose turn it is, while they come in.
func _come_in(delta: float) -> void:
	if _coming_in < 0.0:
		return
	_coming_in += delta * come_in_pace
	var let_in_so_far: int = 0
	for id: StringName in _notebooks:
		if _coming_in >= let_in_so_far * config.come_in_step:
			_notebooks[id].drop.target = 0.0
			let_in_so_far += 1
	if let_in_so_far == _notebooks.size():
		_coming_in = -1.0


func _arrive() -> void:
	for id: StringName in _notebooks:
		_notebooks[id].arrive()
	for id: StringName in _pages:
		_pages[id].finish_moving()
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
	return _pages.has(id) and point.y > -_pages[id].head


func _on_page_touched(at: Vector2, id: StringName) -> void:
	_lean(id, at)


func _on_notebook_drag_started(drag: DragData, id: StringName) -> void:
	_pulled_from = _notebooks[id].height.target
	_notebooks[id].is_coming_in = false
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
