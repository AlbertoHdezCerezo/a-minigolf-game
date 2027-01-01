class_name LevelEditorDrawTileTool
extends RefCounted
## The draw tile tool: a press or a drag places the picked tile on each cell it passes, in
## place of the tiles its own cells cover, or removes the tile there. All of one drag is one
## step of the level's history. It works on cells: whoever owns it reads the pointer.
## EDIT-06, EDIT-08, ARC-24.

## Which tile is picked and how it is turned: what the tiles panel shows.
var status := LevelEditorTilesPanelStatus.new()

var _library: CourseTileLibrary
## How many cells away from its first one a tile can reach.
var _reach: int = 0
## The open level being drawn on, or null between drags.
var _tab: LevelEditorTabData
## The cell the drag last reached, and whether it removed there.
var _at: Vector2i
var _was_erasing: bool
## The cells this drag has put a tile on: a tile of two cells does not replace the one the
## same drag placed a cell before.
var _drawn: Dictionary[Vector2i, bool] = {}


## A tool that draws the tiles of [param library]. The first one is picked.
func _init(library: CourseTileLibrary) -> void:
	_library = library
	status.picked_id = library.tiles[0].id
	for tile: CourseTile in library.tiles:
		_reach = maxi(_reach, maxi(tile.size.x, tile.size.y) - 1)


## Starts a drag on [param cell] of the layer being edited in [param tab]. It removes tiles
## when [param is_erasing].
func press(tab: LevelEditorTabData, cell: Vector2i, is_erasing: bool) -> void:
	release()
	_tab = tab
	_drawn.clear()
	_at = cell
	_was_erasing = is_erasing
	_apply(cell, is_erasing)


## Takes the drag to [param cell], through every cell on the way: a fast one leaves no gap.
func drag(cell: Vector2i, is_erasing: bool) -> void:
	if not is_drawing() or (cell == _at and is_erasing == _was_erasing):
		return
	var way: Vector2i = cell - _at
	var steps: int = maxi(absi(way.x), absi(way.y))
	for step: int in range(mini(1, steps), steps + 1):
		_apply(_at + Vector2i((Vector2(way) * step / maxi(steps, 1)).round()), is_erasing)
	_at = cell
	_was_erasing = is_erasing


## Ends the drag, and keeps what it did as one step.
func release() -> void:
	if is_drawing():
		_tab.history.commit()
		_tab = null


## Calls the drag off: the level is as it was before it.
func cancel() -> void:
	if is_drawing():
		_tab.history.cancel()
		_tab = null


## Whether a drag is going on.
func is_drawing() -> bool:
	return _tab != null


## Turns the picked tile a quarter turn, clockwise.
func turn() -> void:
	status.quarter_turns = (status.quarter_turns + 1) % GridSide.TURNS


## Returns the tile that covers [param cell] of the layer being edited in [param tab], or null.
## One the library does not have covers its own cell.
func tile_over(tab: LevelEditorTabData, cell: Vector2i) -> PlacedTile:
	var anchors: Array[Vector2i] = _anchors_over(tab, [cell])
	if anchors.is_empty():
		return null
	var placed: HoleTile = tab.hole.tile_at(tab.active_layer, anchors[0])
	var tile: CourseTile = _library.find(placed.tile)
	if tile == null:
		tile = CourseTile.new()
	return PlacedTile.new(tile, placed, anchors[0], tab.active_layer, _library.grid)


## Returns the picked tile, turned as it is, to be placed.
func next_tile() -> HoleTile:
	return HoleTile.new(status.picked_id, status.quarter_turns)


func _apply(cell: Vector2i, is_erasing: bool) -> void:
	if is_erasing:
		_remove(_anchors_over(_tab, [cell]))
		_drawn.clear()
		return
	var tile: CourseTile = _library.find(status.picked_id)
	var cells: Array[Vector2i] = []
	for step: Vector2i in tile.cells_at(status.quarter_turns):
		cells.append(cell + step)
	if cells.any(func(covered: Vector2i) -> bool: return covered in _drawn):
		return
	var replaced: Array[Vector2i] = _anchors_over(_tab, cells)
	replaced.erase(cell)
	# The new tile first: the step is known by its first command.
	var placed: HoleTile = next_tile()
	_tab.history.run(LevelCommandLibrary.place_tile(_tab.active_layer, cell, placed))
	if _tab.hole.tile_at(_tab.active_layer, cell) != placed:
		# A full level took no more: what is there stays.
		return
	_remove(replaced)
	for covered: Vector2i in cells:
		_drawn[covered] = true


func _remove(anchors: Array[Vector2i]) -> void:
	for anchor: Vector2i in anchors:
		_tab.history.run(LevelCommandLibrary.remove_tile(_tab.active_layer, anchor))


## Returns the cells the tiles that cover any of [param cells] are placed on: a tile is kept
## on its first cell, and can cover more.
func _anchors_over(tab: LevelEditorTabData, cells: Array[Vector2i]) -> Array[Vector2i]:
	var anchors: Array[Vector2i] = []
	var tiles: Dictionary[Vector2i, HoleTile] = tab.hole.layers[tab.active_layer].tiles
	# Only the cells near enough are looked at: a level can have thousands of tiles.
	var near := Rect2i(cells[0], Vector2i.ONE)
	for cell: Vector2i in cells:
		near = near.merge(Rect2i(cell, Vector2i.ONE))
	near = near.grow(_reach)
	for x: int in range(near.position.x, near.end.x):
		for y: int in range(near.position.y, near.end.y):
			var anchor := Vector2i(x, y)
			if anchor in tiles and _covers_any(tiles[anchor], anchor, cells):
				anchors.append(anchor)
	return anchors


func _covers_any(placed: HoleTile, anchor: Vector2i, cells: Array[Vector2i]) -> bool:
	var tile: CourseTile = _library.find(placed.tile)
	# A tile the library does not have covers the cell it is on.
	if tile == null:
		return anchor in cells
	return tile.cells_at(placed.turns).any(
		func(step: Vector2i) -> bool: return anchor + step in cells
	)
