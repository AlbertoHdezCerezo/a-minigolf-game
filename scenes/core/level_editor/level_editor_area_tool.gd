class_name LevelEditorAreaTool
extends LevelEditorTool
## The Area tool: a drag marks a rectangle of cells on the active layer. On release every
## empty cell of it holds a floor tile and, when the tool's Walls option is on, the rectangle
## has a wall all the way round its outside. With Shift the drag removes the tiles of the
## rectangle instead.

## The tile an area is filled with.
const TILE: StringName = &"floor"

## Whether the tool draws walls round its rectangle.
var has_walls: bool = true


## Fills [param area] of [param layer] through [param edit]: a floor tile on every empty
## cell, the tiles already there kept. With [param has_walls] every tile of the area gets
## exactly the walls that lie on the rectangle's outside, where a tile of [param tileset]
## can have one.
static func fill(
	edit: LevelEdit,
	level: LevelData,
	tileset: CourseTileset,
	layer: int,
	area: Rect2i,
	with_walls: bool
) -> void:
	for cell: Vector2i in cells_of(area):
		var tile: LevelTile = level.tile_at(layer, cell)
		if tile == null:
			tile = LevelTile.new(TILE)
		if with_walls:
			var known: CourseTile = tileset.find(tile.tile)
			var sides: int = outside_sides(area, cell)
			if known != null:
				sides &= known.wall_sides_at(tile.turns)
			tile = LevelTile.new(tile.tile, tile.turns, sides)
		edit.set_tile(layer, cell, tile)


## Removes every tile of [param area] of [param layer] through [param edit].
static func erase(edit: LevelEdit, layer: int, area: Rect2i) -> void:
	for cell: Vector2i in cells_of(area):
		edit.set_tile(layer, cell, null)


## The sides of [param cell] that lie on the outside of [param area], as GridSide flags.
static func outside_sides(area: Rect2i, cell: Vector2i) -> int:
	var sides: int = 0
	if cell.y == area.position.y:
		sides |= GridSide.NORTH
	if cell.x == area.end.x - 1:
		sides |= GridSide.EAST
	if cell.y == area.end.y - 1:
		sides |= GridSide.SOUTH
	if cell.x == area.position.x:
		sides |= GridSide.WEST
	return sides


func _init(editor_session: LevelEditorSession) -> void:
	super(editor_session)
	label = "Area"
	icon = LevelEditorIcons.AREA
	hint = "Area: drag to draw a block of tiles"


func press(point: Vector2, is_alternate: bool) -> void:
	_begin(point)
	drag(point, is_alternate)


func drag(point: Vector2, is_alternate: bool) -> void:
	var to: Vector2i = cell_of(point)
	var is_removing: bool = erases(is_alternate)
	if _edit == null or not _takes_step(to, is_removing):
		return
	var area: Rect2i = area_between(_from, to)
	var layer: int = session.active_layer
	_edit.label = "Erase area" if is_removing else "Place area"
	_show_gesture(area, "Remove" if is_removing else "", is_removing)
	_remake(
		func() -> void:
			if is_removing:
				erase(_edit, layer, area)
			else:
				fill(_edit, session.level, session.tileset, layer, area, has_walls)
	)


func add_options(host: Control) -> void:
	add_mode_options(host)
	var walls: LevelEditorButton = LevelEditorWidgets.toggle(
		"Walls", "Draw walls round the block", LevelEditorIcons.WALLS
	)
	walls.name = &"Walls"
	walls.button_pressed = has_walls
	walls.toggled.connect(func(is_on: bool) -> void: has_walls = is_on)
	host.add_child(walls)
