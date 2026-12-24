class_name LevelEditorPencilTool
extends LevelEditorTool
## The Pencil tool: a click or a drag places the picked tile on each cell it passes, in
## place of what was there, and Shift or its Erase option removes the tile under the
## pointer. Its picker lists the tileset by kind as small pictures, with a search, the
## person's favourites, the tile's wall variants and its turn (R). In its Edges mode a
## click on an edge of a tile switches the wall there: walls are never automatic.

## Every tile, in place of one kind.
const EVERY_KIND: int = -1
## The picker's kinds, in the order of their pills.
const KINDS: Dictionary[int, String] = {
	EVERY_KIND: "All",
	CourseTile.Kind.FLAT: "Floors",
	CourseTile.Kind.RAMP: "Ramps",
	CourseTile.Kind.TURN: "Turns",
	CourseTile.Kind.OBSTACLE: "Obstacles",
	CourseTile.Kind.WATER: "Water",
}
## The icon of each kind's pill.
const KIND_ICONS: Dictionary[int, StringName] = {
	EVERY_KIND: LevelEditorIcons.KIND_ALL,
	CourseTile.Kind.FLAT: LevelEditorIcons.KIND_FLOORS,
	CourseTile.Kind.RAMP: LevelEditorIcons.KIND_RAMPS,
	CourseTile.Kind.TURN: LevelEditorIcons.KIND_TURNS,
	CourseTile.Kind.OBSTACLE: LevelEditorIcons.KIND_OBSTACLES,
	CourseTile.Kind.WATER: LevelEditorIcons.KIND_WATER,
}
## The wall variant a newly picked tile starts with, when it has it.
const DEFAULT_VARIANT: String = "Open"

## The tile the pencil places.
var tile_id: StringName = &"floor"
## How the placed tile is turned, in quarter turns clockwise.
var turns: int = 0
## The picked wall variant of the tile, by its name, or empty for no walls.
var variant: String = DEFAULT_VARIANT
## Whether a click switches the wall of an edge instead of placing a tile.
var is_edge_mode: bool = false
## What the picker's search holds. While it holds something every kind is searched.
var search: String = ""
## The kind the picker shows, or EVERY_KIND.
var kind: int = EVERY_KIND
## The tiles the person marked with a star.
var favourites: LevelEditorFavourites = LevelEditorFavourites.new()

# The cell the stroke in progress last reached.
var _at: Vector2i
var _picker: LevelEditorTilePicker
# The tiles' pictures, kept from one picker to the next, and the biome they were drawn in,
# as its file's text.
var _pictures: Dictionary[String, Texture2D] = {}
var _pictured_biome: String = ""


func _init(editor_session: LevelEditorSession) -> void:
	super(editor_session)
	label = "Pencil"
	icon = LevelEditorIcons.PENCIL
	hint = "Pencil: place or replace one tile at a time"
	has_picker = true


## The tiles of [param tileset] the picker shows: those of [param tile_kind], or of any
## kind when it is EVERY_KIND, whose name, id or kind's name holds [param text], whatever
## its case.
static func matching(
	tileset: CourseTileset, text: String, tile_kind: int = EVERY_KIND
) -> Array[CourseTile]:
	var wanted: String = text.strip_edges().to_lower()
	var found: Array[CourseTile] = []
	for tile: CourseTile in tileset.tiles:
		if tile_kind != EVERY_KIND and tile.kind != tile_kind:
			continue
		var kind_name: String = KINDS.get(tile.kind, "")
		var is_match: bool = (
			wanted.is_empty()
			or tile.display_name.to_lower().contains(wanted)
			or String(tile.id).contains(wanted)
			or kind_name.to_lower().contains(wanted)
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


func press(point: Vector2, is_alternate: bool) -> void:
	if is_edge_mode:
		var layer: int = session.active_layer
		session.make(
			"Switch wall",
			func(edit: LevelEdit) -> void:
				switch_wall(
					edit, session.level, session.tileset, layer, cell_of(point), nearest_side(point)
				)
		)
		return
	_edit = session.begin("Remove tiles" if erases(is_alternate) else "Place tiles")
	_at = cell_of(point)
	drag(point, is_alternate)


func drag(point: Vector2, is_alternate: bool) -> void:
	var to: Vector2i = cell_of(point)
	if _edit == null or not _takes_step(to, is_alternate):
		return
	var layer: int = session.active_layer
	var placed: LevelTile = null if erases(is_alternate) else placed_tile()
	# Every cell since the last step: a fast stroke leaves no gap.
	var stroke: Array[Vector2i] = Geometry2D.bresenham_line(_at, to)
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
## variant, and goes back to the open one, or to the tile's only one, when it has not.
func pick(id: StringName) -> void:
	tile_id = id
	var tile: CourseTile = session.tileset.find(id)
	if tile == null or not tile.wall_variants.has(variant):
		variant = _starting_variant(tile)
	_refresh_options()


## The tile as the pencil places it now: turned, with the walls of its variant.
func placed_tile() -> LevelTile:
	var tile: CourseTile = session.tileset.find(tile_id)
	var sides: int = tile.wall_variants.get(variant, 0) if tile != null else 0
	return LevelTile.new(tile_id, turns, GridSide.rotated(sides, turns))


## The tiles the picker lists: those the search finds among every kind, or those of the
## picked kind when nothing is searched for.
func shown_tiles() -> Array[CourseTile]:
	var is_searching: bool = not search.strip_edges().is_empty()
	return matching(session.tileset, search, EVERY_KIND if is_searching else kind)


func add_options(host: Control) -> void:
	_picker = LevelEditorTilePicker.new()
	_picker.name = &"TilePicker"
	_picker.tileset = session.tileset
	_picker.thumbnails.pictures = _pictures
	_picker.search_changed.connect(_on_search_changed)
	_picker.kind_picked.connect(_on_kind_picked)
	_picker.tile_picked.connect(pick)
	_picker.favourite_toggled.connect(_on_favourite_toggled)
	_picker.erasing_picked.connect(_on_erasing_picked)
	_picker.turn_requested.connect(rotate)
	_picker.variant_picked.connect(_on_variant_picked)
	_picker.edges_toggled.connect(_on_edges_toggled)
	host.add_child(_picker)
	_forget_stale_pictures()
	if view != null and not view.view_changed.is_connected(_on_view_changed):
		view.view_changed.connect(_on_view_changed)
	_refresh_options()


## Shows the picker as things are: the tiles that match, the picked tile, its turn and
## its walls, and how the pencil works.
func _refresh_options() -> void:
	if _picker == null or not is_instance_valid(_picker):
		return
	_picker.show_search(search)
	_picker.show_kinds(KINDS, KIND_ICONS, kind)
	var listed: Array[CourseTile] = shown_tiles()
	_picker.show_tiles(listed, favourites.among(session.tileset.tiles), tile_id, turns)
	_picker.show_modes(is_erasing, is_edge_mode)
	var picked: CourseTile = session.tileset.find(tile_id)
	var variants := PackedStringArray()
	if picked != null:
		variants = PackedStringArray(picked.wall_variants.keys())
	_picker.show_variants(variants, variant)


## The walls [param tile] starts with: its open variant, or the first it has.
func _starting_variant(tile: CourseTile) -> String:
	if tile == null or tile.wall_variants.is_empty():
		return ""
	if tile.wall_variants.has(DEFAULT_VARIANT):
		return DEFAULT_VARIANT
	return tile.wall_variants.keys()[0]


## Forgets the tiles' pictures when the level no longer shows in the biome they were drawn
## in. Returns whether it forgot them.
func _forget_stale_pictures() -> bool:
	var biome: BiomeConfig = view.get_biome() if view != null else null
	var text: String = BiomeFile.to_text(biome) if biome != null else ""
	if text == _pictured_biome:
		return false
	_pictured_biome = text
	_pictures.clear()
	return true


func _on_search_changed(text: String) -> void:
	search = text
	_refresh_options()


## Picking a kind ends the search: the kind's tiles are what shows.
func _on_kind_picked(shown: int) -> void:
	kind = shown
	search = ""
	_refresh_options()


func _on_favourite_toggled(id: StringName) -> void:
	var error: Error = favourites.toggle(id)
	if error != OK:
		push_warning("The favourite tiles could not be saved: %s." % error_string(error))
	_refresh_options()


func _on_erasing_picked(is_on: bool) -> void:
	is_erasing = is_on
	_refresh_options()


func _on_variant_picked(variant_name: String) -> void:
	variant = variant_name
	_refresh_options()


func _on_edges_toggled(is_on: bool) -> void:
	is_edge_mode = is_on


func _on_view_changed() -> void:
	if _picker != null and is_instance_valid(_picker) and _forget_stale_pictures():
		_picker.redraw_thumbnails()
