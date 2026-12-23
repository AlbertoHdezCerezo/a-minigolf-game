class_name LevelEditorPencilTool
extends LevelEditorTool
## The Pencil tool: a click or a drag places the picked tile on each cell it passes, in
## place of what was there, and Shift removes the tile under the pointer. Its picker lists
## the tileset by kind, with a search, the tile's wall variants and its turn (R). In its
## Edges mode a click on an edge of a tile switches the wall there: walls are never
## automatic.

## The picker's kinds, in the order of their buttons. -1 shows every tile.
const KINDS: Dictionary[int, String] = {
	-1: "All",
	CourseTile.Kind.FLAT: "Flat",
	CourseTile.Kind.TURN: "Turns",
	CourseTile.Kind.RAMP: "Ramps",
	CourseTile.Kind.OBSTACLE: "Obstacles",
}
## The wall variant a newly picked tile starts with, when it has it.
const DEFAULT_VARIANT: String = "Open"
const PICKER_COLUMNS: int = 3

## The tile the pencil places.
var tile_id: StringName = &"floor"
## How the placed tile is turned, in quarter turns clockwise.
var turns: int = 0
## The picked wall variant of the tile, by its name, or empty for no walls.
var variant: String = DEFAULT_VARIANT
## Whether a click switches the wall of an edge instead of placing a tile.
var is_edge_mode: bool = false
## What the picker's search holds.
var search: String = ""
## The kind the picker shows, or -1 for every tile.
var kind: int = -1

# The cell the stroke in progress last reached.
var _at: Vector2i
var _list: GridContainer
var _variants: OptionButton
var _turn: Button


## The tiles of [param tileset] the picker shows: those of [param tile_kind], or of any
## kind when it is -1, whose name or id holds [param text], whatever its case.
static func matching(
	tileset: CourseTileset, text: String, tile_kind: int = -1
) -> Array[CourseTile]:
	var wanted: String = text.strip_edges().to_lower()
	var found: Array[CourseTile] = []
	for tile: CourseTile in tileset.tiles:
		if tile_kind != -1 and tile.kind != tile_kind:
			continue
		var is_match: bool = (
			wanted.is_empty()
			or tile.display_name.to_lower().contains(wanted)
			or String(tile.id).contains(wanted)
		)
		if is_match:
			found.append(tile)
	return found


## The side of its cell that [param point] of the grid is nearest to.
static func nearest_side(point: Vector2) -> int:
	var within: Vector2 = point - point.round()
	if absf(within.x) > absf(within.y):
		return GridSide.EAST if within.x > 0.0 else GridSide.WEST
	return GridSide.SOUTH if within.y > 0.0 else GridSide.NORTH


## Switches the wall on [param side] of [param cell] of [param layer] through [param edit]:
## a wall there is removed, whichever of the two tiles that share the edge carries it;
## otherwise the tile of the cell gets one, or its neighbour when only that one can.
static func switch_wall(
	edit: LevelEdit,
	session_level: LevelData,
	tileset: CourseTileset,
	layer: int,
	cell: Vector2i,
	side: int
) -> void:
	var beyond: Vector2i = cell + GridSide.offset(side)
	var facing: int = GridSide.opposite(side)
	var here: LevelTile = session_level.tile_at(layer, cell)
	var there: LevelTile = session_level.tile_at(layer, beyond)
	if here != null and here.walls & side != 0:
		edit.set_walls(layer, cell, here.walls & ~side)
	elif there != null and there.walls & facing != 0:
		edit.set_walls(layer, beyond, there.walls & ~facing)
	elif _can_carry(tileset, here, side):
		edit.set_walls(layer, cell, here.walls | side)
	elif _can_carry(tileset, there, facing):
		edit.set_walls(layer, beyond, there.walls | facing)


static func _can_carry(tileset: CourseTileset, placed: LevelTile, side: int) -> bool:
	if placed == null:
		return false
	var tile: CourseTile = tileset.find(placed.tile)
	return tile != null and tile.wall_sides_at(placed.turns) & side != 0


func get_label() -> String:
	return "Pencil"


func get_hint() -> String:
	return "Click or drag to place the picked tile. Shift: remove. R: turn."


func press(point: Vector2, is_alternate: bool) -> void:
	if is_edge_mode:
		var edit: LevelEdit = session.begin("Switch wall")
		switch_wall(
			edit,
			session.level,
			session.tileset,
			session.active_layer,
			cell_of(point),
			nearest_side(point)
		)
		session.commit(edit)
		return
	_edit = session.begin("Remove tiles" if is_alternate else "Place tiles")
	_at = cell_of(point)
	drag(point, is_alternate)


func drag(point: Vector2, is_alternate: bool) -> void:
	var to: Vector2i = cell_of(point)
	if _edit == null or _is_same_step(to, is_alternate):
		return
	var layer: int = session.active_layer
	var placed: LevelTile = null if is_alternate else placed_tile()
	# Every cell since the last step: a fast stroke leaves no gap.
	var stroke: Array[Vector2i] = cells_between(_at, to)
	_at = to
	_edit.batch(
		func() -> void:
			for cell: Vector2i in stroke:
				_edit.set_tile(layer, cell, placed)
	)


## Turns the tile the pencil places by a quarter turn clockwise.
func rotate() -> void:
	turns = (turns + 1) % GridSide.TURNS
	_refresh_options()


func edge_under(point: Vector2) -> int:
	return nearest_side(point) if is_edge_mode else 0


## Picks the tile the pencil places. It keeps the picked walls when the tile has that
## variant, and goes back to the open one when it has not.
func pick(id: StringName) -> void:
	tile_id = id
	var tile: CourseTile = session.tileset.find(id)
	if tile == null or not tile.wall_variants.has(variant):
		variant = (
			DEFAULT_VARIANT if tile != null and tile.wall_variants.has(DEFAULT_VARIANT) else ""
		)
	_refresh_options()


## The tile as the pencil places it now: turned, with the walls of its variant.
func placed_tile() -> LevelTile:
	var tile: CourseTile = session.tileset.find(tile_id)
	var sides: int = tile.wall_variants.get(variant, 0) if tile != null else 0
	return LevelTile.new(tile_id, turns, GridSide.rotated(sides, turns))


func add_options(host: Control) -> void:
	var field := LineEdit.new()
	field.name = &"Search"
	field.placeholder_text = "Search tiles"
	field.text = search
	field.custom_minimum_size.x = 220.0
	field.text_changed.connect(_on_search_changed)
	host.add_child(field)
	var kinds: BoxContainer = LevelEditorWidgets.box(false, 4)
	kinds.name = &"Kinds"
	var group := ButtonGroup.new()
	for shown: int in KINDS:
		var button: Button = LevelEditorWidgets.toggle(KINDS[shown], "", true)
		button.name = KINDS[shown]
		button.button_group = group
		button.set_pressed_no_signal(shown == kind)
		button.pressed.connect(_on_kind_picked.bind(shown))
		kinds.add_child(button)
	host.add_child(kinds)
	_list = GridContainer.new()
	_list.name = &"Tiles"
	_list.columns = PICKER_COLUMNS
	host.add_child(_list)
	var row: BoxContainer = LevelEditorWidgets.box(false)
	_variants = OptionButton.new()
	_variants.name = &"Variants"
	_variants.focus_mode = Control.FOCUS_NONE
	_variants.tooltip_text = "The walls the tile is placed with"
	_variants.item_selected.connect(_on_variant_selected)
	row.add_child(_variants)
	_turn = LevelEditorWidgets.pill("", "Turn the tile a quarter turn (R)")
	_turn.name = &"Turn"
	_turn.pressed.connect(rotate)
	row.add_child(_turn)
	var edges: Button = LevelEditorWidgets.toggle(
		"Edges", "Click an edge of a tile to switch its wall"
	)
	edges.name = &"Edges"
	edges.button_pressed = is_edge_mode
	edges.toggled.connect(func(is_on: bool) -> void: is_edge_mode = is_on)
	row.add_child(edges)
	host.add_child(row)
	_refresh_options()


## Draws the picker again: the tiles that match, the picked tile's variants and its turn.
func _refresh_options() -> void:
	if _list == null or not is_instance_valid(_list):
		return
	for child: Node in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	for tile: CourseTile in matching(session.tileset, search, kind):
		var button: Button = LevelEditorWidgets.toggle(tile.display_name, tile.description, true)
		button.name = String(tile.id)
		button.set_pressed_no_signal(tile.id == tile_id)
		button.pressed.connect(pick.bind(tile.id))
		_list.add_child(button)
	_variants.clear()
	var picked: CourseTile = session.tileset.find(tile_id)
	if picked != null:
		for variant_name: String in picked.wall_variants:
			_variants.add_item(variant_name)
			if variant_name == variant:
				_variants.select(_variants.item_count - 1)
	_variants.visible = _variants.item_count > 0
	_turn.text = "Turn %d°" % (turns * 90)


func _on_search_changed(text: String) -> void:
	search = text
	_refresh_options()


func _on_kind_picked(shown: int) -> void:
	kind = shown
	_refresh_options()


func _on_variant_selected(index: int) -> void:
	variant = _variants.get_item_text(index)
