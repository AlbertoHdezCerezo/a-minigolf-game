class_name LevelEditorRampTool
extends LevelEditorTool
## The ramp tool: it joins two groups of tiles on two layers with a flexible ramp. A drag over
## tiles picks them, and a click the nearest of their free sides: the side the ramp starts
## from. A click with nothing picked takes the tile under the pointer and its nearest side at
## once. The same again on another layer says where the ramp ends, and adds it: it shows before
## that click. What stops a click is known before it. A press that erases removes the ramp
## under the pointer. A ramp added or removed is one step of the level's history. EDIT-06,
## EDIT-09, ARC-24.

## What the tool shows over the level changed.
signal changed

## What the tool waits for.
enum Step {
	START_TILES,
	START_SIDE,
	END_TILES,
	END_SIDE,
}

## Why no ramp can start or end where the pointer is.
enum Problem {
	NONE,
	NO_TILE,
	NO_FREE_SIDE,
	SAME_LAYER,
	TOO_FAR,
}

## How a new ramp bends and climbs.
const NEW_CURVE: float = 0.45
const NEW_SLOPE: float = 0.6
## How far out of the tiles the middle of a side is taken to be, in tiles: a pointer over the
## tiles is then nearest the side it leans to.
const SIDE_REACH: float = 0.3

## The ramp a press that erases removes, as its place among those of the level, or -1. Whoever
## owns the tool says which: a ramp is found as it shows on the screen.
var ramp_to_remove: int = -1:
	set(value):
		if value != ramp_to_remove:
			ramp_to_remove = value
			changed.emit()
## The open level the ramp is made in, or null before the tool is first picked.
var tab: LevelEditorTabData
## The side the ramp starts from, once it is picked.
var start: HoleRampEnd
## On the layer being edited, the cells being dragged over, the tiles picked by the drag, or
## with neither the tile under the pointer. No area when there are none.
var tiles: Rect2i
## The free sides of those tiles, as GridSide flags. None during a drag.
var free_sides: int = 0
## The free side nearest the pointer: the one a click picks.
var near_side: int = 0

var _library: CourseTileLibrary
## The free sides of the layer being edited, or null until they are asked for after a change.
var _layer_sides: LevelEditorFreeSides
var _anchor: Vector2i
## Where the pointer was last: infinite before it has been over the level.
var _pointer: Vector2 = Vector2.INF
var _is_dragging: bool = false
## Whether a drag picked the tiles: they no longer follow the pointer.
var _are_picked: bool = false
var _is_erasing: bool = false
## The layers the start and the tiles are on, wherever those go.
var _start_layer: RefCounted
var _tiles_layer: RefCounted


## A tool that joins the tiles of [param library].
func _init(library: CourseTileLibrary) -> void:
	_library = library


func press(opened: LevelEditorTabData, point: Vector2, is_erasing: bool) -> void:
	tab = opened
	_pointer = point
	_is_erasing = is_erasing
	if is_erasing:
		_remove()
	elif _are_picked:
		_near()
		_pick_side()
	else:
		_anchor = LevelEditorGrid.cell_of(point)
		_tiles_layer = tab.hole.layers[tab.active_layer].identity
		tiles = Rect2i(_anchor, Vector2i.ONE)
		free_sides = 0
		near_side = 0
		_is_dragging = true
	changed.emit()


func drag(point: Vector2, is_erasing: bool) -> void:
	var is_same_cell: bool = (
		_pointer.is_finite()
		and is_erasing == _is_erasing
		and LevelEditorGrid.cell_of(point) == LevelEditorGrid.cell_of(_pointer)
	)
	_pointer = point
	_is_erasing = is_erasing
	if _is_dragging and is_erasing:
		# It does its opposite now: what was being picked is called off.
		_hover()
	elif _is_dragging:
		tiles = Rect2i(_anchor, Vector2i.ONE).merge(
			Rect2i(LevelEditorGrid.cell_of(point), Vector2i.ONE)
		)
	elif _are_picked or is_same_cell:
		_near()
	else:
		_hover()
	changed.emit()


## The tiles dragged over are picked, when a ramp can join a side of them. For a click on one
## tile that is its nearest side too.
func release() -> void:
	if not _is_dragging:
		return
	_is_dragging = false
	var is_click: bool = tiles.size == Vector2i.ONE
	tiles = _sides().tiles_within(tiles)
	_find_free_sides()
	if is_click:
		if get_problem() == Problem.NONE:
			_pick_side()
	elif free_sides != 0:
		_are_picked = true
	else:
		_hover()
	changed.emit()


## Starts the ramp over.
func cancel() -> void:
	start = null
	ramp_to_remove = -1
	_hover()
	changed.emit()


func is_drawing() -> bool:
	return start != null or _are_picked or _is_dragging


## What is picked goes with its layer, and is let go when a ramp can no longer join it. The
## tiles are let go when another layer is edited.
func follow(opened: LevelEditorTabData, point: Vector2) -> void:
	tab = opened
	_pointer = point
	_layer_sides = null
	# The ramps are not in the places they were, or are those of another level.
	ramp_to_remove = -1
	if start != null:
		var layer: int = opened.hole.layers.find_custom(
			func(each: HoleLayer) -> bool: return each.identity == _start_layer
		)
		if layer >= 0:
			start = HoleRampEnd.new(layer, start.cells, start.side)
		var sides: int = (
			LevelEditorFreeSides.new(opened.hole, layer, _library).of(start.cells)
			if layer >= 0
			else 0
		)
		if sides & start.side == 0:
			start = null
	var is_same_layer: bool = opened.hole.layers[opened.active_layer].identity == _tiles_layer
	if _are_picked and is_same_layer:
		_find_free_sides()
	var is_kept: bool = _is_dragging or (_are_picked and free_sides != 0)
	if not is_same_layer or not is_kept:
		_hover()
	changed.emit()


## Returns what the tool waits for now.
func get_step() -> Step:
	if start == null:
		return Step.START_SIDE if _are_picked else Step.START_TILES
	return Step.END_SIDE if _are_picked else Step.END_TILES


## Returns why a click would pick no side here.
func get_problem() -> Problem:
	if _is_dragging or _is_erasing or not _pointer.is_finite():
		return Problem.NONE
	if not tiles.has_area():
		return Problem.NO_TILE
	if start != null and start.layer == tab.active_layer:
		return Problem.SAME_LAYER
	if free_sides == 0:
		return Problem.NO_FREE_SIDE
	return Problem.TOO_FAR if start != null and get_ramp() == null else Problem.NONE


## Returns the cells to mark: the tiles, or the empty cell under the pointer. No area when
## there is nothing to show.
func get_marked() -> Rect2i:
	if get_problem() == Problem.NO_TILE:
		return Rect2i(LevelEditorGrid.cell_of(_pointer), Vector2i.ONE)
	return tiles


## Returns the tile that is marked when it is one alone, or null.
func get_tile() -> PlacedTile:
	return _sides().tile_over(tiles.position) if tiles.size == Vector2i.ONE else null


## Returns the ramp a click would add, or null.
func get_ramp() -> HoleRamp:
	if start == null or near_side == 0:
		return null
	var end := HoleRampEnd.new(tab.active_layer, tiles, near_side)
	if start.middle().distance_to(end.middle()) > HoleRampFormat.MAX_REACH:
		return null
	var width: float = minf(start.length(), end.length())
	return HoleRamp.new(start, end, NEW_CURVE, NEW_SLOPE, width)


func _pick_side() -> void:
	if start == null:
		start = HoleRampEnd.new(tab.active_layer, tiles, near_side)
		_start_layer = _tiles_layer
		_hover()
		return
	var ramp: HoleRamp = get_ramp()
	if ramp == null:
		return
	start = null
	_hover()
	_run(LevelCommandLibrary.add_ramp(ramp))


func _remove() -> void:
	if ramp_to_remove >= 0:
		_run(LevelCommandLibrary.remove_ramp(ramp_to_remove))


func _run(command: LevelCommand) -> void:
	tab.history.run(command)
	tab.history.commit()


## Lets go of the tiles picked, and finds the one under the pointer.
func _hover() -> void:
	_is_dragging = false
	_are_picked = false
	tiles = Rect2i()
	if tab != null and _pointer.is_finite() and not _is_erasing:
		_tiles_layer = tab.hole.layers[tab.active_layer].identity
		tiles = _sides().tiles_within(Rect2i(LevelEditorGrid.cell_of(_pointer), Vector2i.ONE))
	_find_free_sides()


## A ramp joins two layers: tiles on the one it starts from have no side for its end.
func _find_free_sides() -> void:
	var is_start_here: bool = start != null and start.layer == tab.active_layer
	free_sides = 0 if is_start_here or not tiles.has_area() else _sides().of(tiles)
	_near()


## Finds the free side nearest the pointer.
func _near() -> void:
	near_side = 0
	var least: float = INF
	for side: int in GridSide.SIDES:
		if free_sides & side == 0:
			continue
		var end := HoleRampEnd.new(tab.active_layer, tiles, side)
		var distance: float = _pointer.distance_to(end.middle() + end.outward() * SIDE_REACH)
		if distance < least:
			least = distance
			near_side = side


func _sides() -> LevelEditorFreeSides:
	if _layer_sides == null:
		_layer_sides = LevelEditorFreeSides.new(tab.hole, tab.active_layer, _library)
	return _layer_sides
