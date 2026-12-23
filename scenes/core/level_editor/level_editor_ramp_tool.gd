class_name LevelEditorRampTool
extends LevelEditorTool
## The Ramp tool, for flexible ramps. A drag over tiles of the active layer picks them, and
## a click then picks the nearest of their free sides: the side the ramp leaves from. The
## same again, on another layer, says where it arrives: the ramp shows before the click
## that adds it. A click on a ramp picks it, and the icons that float over it bend it,
## change how it climbs and how wide it is, or remove it. Shift and a click remove a ramp
## too, and Esc starts over. The ramps of the tileset, which are tiles, are placed with the
## Pencil.

## What the tool waits for.
enum Step {
	START_TILES = 1,
	START_SIDE = 2,
	END_TILES = 3,
	END_SIDE = 4,
	SHAPE = 5,
}

const HINTS: Dictionary[Step, String] = {
	Step.START_TILES: "Drag over the tiles the ramp starts from",
	Step.START_SIDE: "Click the edge the ramp leaves from",
	Step.END_TILES: "Pick another layer, then drag over the tiles to reach",
	Step.END_SIDE: "Click the edge to connect",
	Step.SHAPE: "Shape the ramp with the icons above it",
}
## What is said in place of a step when the level can hold no more ramps.
const FULL_HINT: String = "A level holds at most %d ramps"
## How a new ramp bends and climbs.
const NEW_CURVE: float = 0.45
const NEW_SLOPE: float = 0.6
## How far out from the middle of a side the pointer is taken to be nearest to it, in
## tiles: a pointer in the middle of the tiles is then nearest the side it leans to.
const SIDE_REACH: float = 0.3
# The section half way along a ramp: its controls and its badge stand over it.
const _MIDDLE: int = RampShape.SEGMENTS >> 1

## The ramp the icons float over, as its place in the level's ramps, or -1 for none.
var picked: int = -1

# The ramp picked as it was when picked: the level's ramps are told apart by their ends.
var _picked_ramp: LevelRamp
# The side the ramp leaves from, once it is clicked, and the layer it is on: layers move.
var _start: LevelRampEnd
var _start_layer: LevelLayer
# The tiles dragged over, once the pointer went up: no area when there are none.
var _tiles: Rect2i = Rect2i()
var _tiles_layer: int = 0
var _free_sides: int = 0
# The free side of the tiles nearest the pointer.
var _hot_side: int = 0
var _anchor: Vector2i
var _is_selecting: bool = false
# The ramp a click would remove: the one under the pointer while Shift is down, or -1.
var _hovered: int = -1
# Whether Shift was down when the pointer last moved: nothing is picked for that long.
var _is_removing: bool = false
# The edit of a drag of a slider in progress, or null.
var _tune_edit: LevelEdit
# A drag of a slider was called off: what it says until it is let go changes nothing.
var _is_tune_off: bool = false
var _shapes: Array[RampShape] = []
var _are_shapes_stale: bool = true
var _handles: LevelEditorRampHandles
var _step_host: BoxContainer
var _shown_hint: String = ""


func _init(editor_session: LevelEditorSession) -> void:
	super(editor_session)
	session.level_changed.connect(_on_level_changed)
	session.active_layer_changed.connect(_revise)
	session.hidden_layers_changed.connect(_revise)
	session.level_opened.connect(_start_over)


func get_label() -> String:
	return "Ramp"


func get_hint() -> String:
	return "Ramp: connect two edges at different heights"


## What the tool waits for now.
func get_step() -> Step:
	if picked >= 0:
		return Step.SHAPE
	if _start == null:
		return Step.START_SIDE if _tiles.has_area() else Step.START_TILES
	return Step.END_SIDE if _tiles.has_area() else Step.END_TILES


func press(point: Vector2, is_alternate: bool) -> void:
	if is_alternate:
		_remove(ramp_under(point))
	elif _tiles.has_area():
		_pick_side(nearest_side(point))
	else:
		_pick(ramp_under(point))
		if picked < 0:
			_anchor = cell_of(point)
			_is_selecting = true
			drag(point, false)
	_refresh()


func drag(point: Vector2, _is_alternate: bool) -> void:
	if _is_selecting and not _is_same_step(cell_of(point), false):
		_show_gesture(area_between(_anchor, cell_of(point)), "", false)


func release() -> void:
	if _is_selecting:
		_is_selecting = false
		var layer: int = session.active_layer
		var tiles: Rect2i = LevelChecks.tiles_within(
			session.level, session.tileset, layer, gesture_area
		)
		_free_sides = LevelChecks.ramp_sides(session.level, session.tileset, layer, tiles)
		if _free_sides != 0:
			_tiles = tiles
			_tiles_layer = layer
			_hot_side = 0
	super()
	_refresh()


## Calls off a drag in progress, over the tiles or of a slider. What was picked so far
## stays picked: Esc is what starts over.
func cancel() -> void:
	_is_selecting = false
	if _tune_edit != null:
		session.cancel(_tune_edit)
		_tune_edit = null
		# The slider may still be held: it says nothing more until it is let go.
		_is_tune_off = true
	super()
	_refresh()


func back_out() -> bool:
	var was_busy: bool = _is_busy()
	cancel()
	_start_over()
	return was_busy


func hover(point: Vector2, is_alternate: bool) -> bool:
	var hot: int = _hot_side
	var hovered: int = -1
	if is_alternate:
		hovered = ramp_under(point)
	elif _tiles.has_area():
		hot = nearest_side(point)
	if hot == _hot_side and hovered == _hovered and is_alternate == _is_removing:
		return false
	_hot_side = hot
	_hovered = hovered
	_is_removing = is_alternate
	_refresh()
	return true


## The ramp whose place on the screen holds [param point] of the grid on the active layer,
## as its place in the level's ramps, or -1. Where two ramps cross on the screen it is the
## one added last, and a ramp is found through whatever stands in front of it.
func ramp_under(point: Vector2) -> int:
	var at: Vector2 = _seen(_in_world(point, session.active_layer))
	for index: int in range(session.level.ramps.size() - 1, -1, -1):
		var ramp: LevelRamp = session.level.ramps[index]
		if session.is_layer_hidden(ramp.from.layer) or session.is_layer_hidden(ramp.to.layer):
			continue
		var shape: RampShape = _shape(index)
		for segment: int in RampShape.SEGMENTS:
			var piece := PackedVector2Array(
				[
					_seen(shape.lefts[segment]),
					_seen(shape.rights[segment]),
					_seen(shape.rights[segment + 1]),
					_seen(shape.lefts[segment + 1]),
				]
			)
			if Geometry2D.is_point_in_polygon(at, piece):
				return index
	return -1


## The free side of the tiles dragged over that [param point] of the grid is nearest to,
## as one GridSide flag, or 0 when no tiles are picked.
func nearest_side(point: Vector2) -> int:
	var nearest: int = 0
	var least: float = INF
	for side: int in GridSide.SIDES:
		if _free_sides & side == 0 or not _tiles.has_area():
			continue
		var end := LevelRampEnd.new(_tiles_layer, _tiles, side)
		var distance: float = point.distance_to(end.middle() + end.outward() * SIDE_REACH)
		if distance < least:
			least = distance
			nearest = side
	return nearest


func add_options(host: Control) -> void:
	_step_host = LevelEditorWidgets.box(true, 0)
	_step_host.name = &"Step"
	host.add_child(_step_host)
	host.add_child(LevelEditorWidgets.key_pill("Remove", "Shift", true))
	host.add_child(LevelEditorWidgets.key_pill("Back", "Esc", true))
	_handles = LevelEditorRampHandles.new()
	_handles.name = &"RampHandles"
	_handles.tune_started.connect(_on_tune_started)
	_handles.tuned.connect(_on_tuned)
	_handles.tune_ended.connect(_on_tune_ended)
	_handles.remove_requested.connect(func() -> void: _remove(picked))
	_handles.visible = false
	floating = _handles
	_shown_hint = ""
	_revise()


func _is_busy() -> bool:
	var is_in_progress: bool = _start != null or _tiles.has_area() or picked >= 0
	return super() or _is_selecting or _tune_edit != null or is_in_progress


## Takes [param side] of the tiles dragged over: the side the ramp leaves from, or, when it
## has one, the side it arrives on, which adds the ramp.
func _pick_side(side: int) -> void:
	if side == 0:
		return
	var end := LevelRampEnd.new(_tiles_layer, _tiles, side)
	if _start == null:
		_start = end
		_start_layer = session.level.layers[end.layer]
		_tiles = Rect2i()
		_free_sides = 0
		return
	# A ramp joins two sides: not a side to itself.
	if session.level.ramps.size() >= LevelFile.MAX_RAMPS or end.equals(_start):
		return
	var ramp: LevelRamp = _new_ramp(_start, end)
	_start = null
	_tiles = Rect2i()
	_free_sides = 0
	var edit: LevelEdit = session.begin("Add ramp")
	edit.add_ramp(ramp)
	session.commit(edit)
	_pick(session.level.ramps.size() - 1)


## Picks the ramp at [param index] of the level's ramps for the icons to float over, or
## none with -1. A ramp newly picked shows its curve first.
func _pick(index: int) -> void:
	var is_new: bool = index != picked
	picked = index if index < session.level.ramps.size() else -1
	_picked_ramp = session.level.ramps[picked].duplicate() if picked >= 0 else null
	if is_new and picked >= 0 and _has_handles():
		_handles.property = LevelEditorRampHandles.CURVE


func _new_ramp(from: LevelRampEnd, to: LevelRampEnd) -> LevelRamp:
	var ramp := LevelRamp.new(from.duplicate(), to.duplicate())
	ramp.curve = NEW_CURVE
	ramp.slope = NEW_SLOPE
	ramp.width = minf(from.length(), to.length())
	ramp.tidy()
	return ramp


func _remove(index: int) -> void:
	if index < 0 or index >= session.level.ramps.size():
		return
	_pick(-1)
	_hovered = -1
	var edit: LevelEdit = session.begin("Remove ramp")
	edit.remove_ramp(index)
	session.commit(edit)


## Forgets the ramp in progress and the ramp picked.
func _start_over() -> void:
	_start = null
	_tiles = Rect2i()
	_free_sides = 0
	_pick(-1)
	_hovered = -1
	_refresh()


## Checks what the tool has picked against the level, which changed or shows other layers,
## and lets go of what is no longer there.
func _revise() -> void:
	var level: LevelData = session.level
	if _start != null:
		# The side follows its layer, and must still be one a ramp can leave from.
		_start.layer = level.layers.find(_start_layer)
		var sides: int = 0
		if _start.layer >= 0:
			sides = LevelChecks.ramp_sides(level, session.tileset, _start.layer, _start.cells)
		if sides & _start.side == 0:
			_start = null
	_free_sides = 0
	if _tiles.has_area() and _tiles_layer == session.active_layer:
		_free_sides = LevelChecks.ramp_sides(level, session.tileset, _tiles_layer, _tiles)
	if _free_sides == 0:
		_tiles = Rect2i()
	_hovered = -1
	picked = _place_of(_picked_ramp, picked)
	if picked < 0:
		_picked_ramp = null
	_refresh()


## Where the ramp that joins the same two sides as [param ramp] is in the level's ramps, at
## [param place] when it is still there, or -1: when it is gone, or one of its layers is
## hidden.
func _place_of(ramp: LevelRamp, place: int) -> int:
	if ramp == null:
		return -1
	var ramps: Array[LevelRamp] = session.level.ramps
	var found: int = -1
	for index: int in ramps.size():
		var is_it: bool = ramps[index].from.equals(ramp.from) and ramps[index].to.equals(ramp.to)
		if is_it and (found < 0 or index == place):
			found = index
	if found < 0:
		return -1
	var is_hidden: bool = (
		session.is_layer_hidden(ramps[found].from.layer)
		or session.is_layer_hidden(ramps[found].to.layer)
	)
	return -1 if is_hidden else found


## Brings what the tool shows in line with what it has picked.
func _refresh() -> void:
	if _tiles.has_area() and _hot_side & _free_sides == 0:
		# Until the pointer says otherwise: the first free side, clockwise from the north.
		_hot_side = 0
		for side: int in GridSide.SIDES:
			if _hot_side == 0 and _free_sides & side != 0:
				_hot_side = side
	preview = null
	if _start != null and _tiles.has_area():
		var end := LevelRampEnd.new(_tiles_layer, _tiles, _hot_side)
		if not end.equals(_start):
			preview = _new_ramp(_start, end)
	_refresh_guides()
	_show_step()
	if _has_handles() and picked >= 0:
		_handles.show_ramp(session.level.ramps[picked])


func _refresh_guides() -> void:
	guide_edges = PackedVector3Array()
	guide_strong_edges = PackedVector3Array()
	guide_areas = []
	guide_faint_areas = []
	guide_outlines = []
	guide_remove_at = PackedVector3Array()
	for side: int in GridSide.SIDES:
		if _free_sides & side == 0:
			continue
		var edge: PackedVector3Array = _edge(LevelRampEnd.new(_tiles_layer, _tiles, side))
		if side == _hot_side:
			guide_strong_edges.append_array(edge)
		else:
			guide_edges.append_array(edge)
	if _tiles.has_area():
		guide_areas.append(_area(_tiles, _tiles_layer))
	if _start != null:
		guide_strong_edges.append_array(_edge(_start))
		guide_faint_areas.append(_area(_start.cells, _start.layer))
	if _is_removing and _hovered >= 0:
		var doomed: RampShape = _shape(_hovered)
		guide_outlines.append(_outline(doomed))
		guide_remove_at.append(doomed.centres[_MIDDLE])
	# While Shift is down nothing is picked: a click removes. And while a slider is held
	# its controls stay where they are, or the slider would move under the pointer.
	var is_held: bool = _tune_edit != null and not floating_over.is_empty()
	if picked >= 0 and not _is_removing:
		var shape: RampShape = _shape(picked)
		guide_outlines.append(_outline(shape))
		if not is_held:
			floating_over = PackedVector3Array([shape.centres[_MIDDLE]]) + _outline(shape)
	elif not is_held:
		floating_over = PackedVector3Array()


## Writes the step the tool is on in its options.
func _show_step() -> void:
	if _step_host == null or not is_instance_valid(_step_host):
		return
	var step: Step = get_step()
	var hint: String = HINTS[step]
	var is_full: bool = session.level.ramps.size() >= LevelFile.MAX_RAMPS
	if is_full and step != Step.SHAPE:
		hint = FULL_HINT % LevelFile.MAX_RAMPS
	if hint == _shown_hint:
		return
	_shown_hint = hint
	for child: Node in _step_host.get_children():
		_step_host.remove_child(child)
		child.queue_free()
	_step_host.add_child(LevelEditorWidgets.step(step, hint))


func _has_handles() -> bool:
	return _handles != null and is_instance_valid(_handles)


## The side [param end] is, as its two ends in the world.
func _edge(end: LevelRampEnd) -> PackedVector3Array:
	var out: Vector2 = end.outward()
	var half: Vector2 = Vector2(-out.y, out.x) * end.length() * 0.5
	return PackedVector3Array(
		[_in_world(end.middle() - half, end.layer), _in_world(end.middle() + half, end.layer)]
	)


## The cells of [param cells] on [param layer] as one area: its four corners in the world.
func _area(cells: Rect2i, layer: int) -> PackedVector3Array:
	var first: Vector2 = Vector2(cells.position) - Vector2.ONE * 0.5
	var last: Vector2 = Vector2(cells.end) - Vector2.ONE * 0.5
	return PackedVector3Array(
		[
			_in_world(first, layer),
			_in_world(Vector2(last.x, first.y), layer),
			_in_world(last, layer),
			_in_world(Vector2(first.x, last.y), layer),
		]
	)


## The edge of [param shape] all the way round, in the world.
func _outline(shape: RampShape) -> PackedVector3Array:
	var around: PackedVector3Array = shape.lefts.duplicate()
	for section: int in range(shape.rights.size() - 1, -1, -1):
		around.append(shape.rights[section])
	return around


## The shape of the ramp at [param index] of the level's ramps.
func _shape(index: int) -> RampShape:
	if _are_shapes_stale:
		_are_shapes_stale = false
		_shapes.clear()
		for ramp: LevelRamp in session.level.ramps:
			_shapes.append(RampShape.new(ramp, session.tileset.grid))
	return _shapes[index]


## Where [param point] of the grid, in tiles, is in the world on [param layer].
func _in_world(point: Vector2, layer: int) -> Vector3:
	var grid: CourseGridData = session.tileset.grid
	return Vector3(point.x * grid.tile_size, layer * grid.height_step, point.y * grid.tile_size)


## Where a point of the world is seen: on the screen, or from straight above when the tool
## has no view.
func _seen(point: Vector3) -> Vector2:
	if view != null:
		return view.screen_position(point)
	return Vector2(point.x, point.z)


func _on_level_changed() -> void:
	_are_shapes_stale = true
	_revise()


func _on_tune_started() -> void:
	_is_tune_off = false
	if picked >= 0 and _tune_edit == null:
		_tune_edit = session.begin("Tune ramp")


func _on_tuned(ramp: LevelRamp) -> void:
	if _is_tune_off or picked < 0 or picked >= session.level.ramps.size():
		return
	if _tune_edit != null:
		_tune_edit.set_ramp(picked, ramp)
		return
	var edit: LevelEdit = session.begin("Tune ramp")
	edit.set_ramp(picked, ramp)
	session.commit(edit)


func _on_tune_ended() -> void:
	_is_tune_off = false
	if _tune_edit != null:
		var edit: LevelEdit = _tune_edit
		_tune_edit = null
		session.commit(edit)
	# The controls go to where the ramp is now, and the slider says what the ramp is.
	_refresh()
