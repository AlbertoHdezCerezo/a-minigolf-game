class_name LevelEditorTileOptions
extends MarginContainer
## The options of the Tiles tool, beside it in the editor's HUD: a line to search the
## tiles on, their kinds, the tiles themselves as pictures to pick one from, each with a
## star that marks a favourite, and under them whether a press draws or erases, a button
## that turns the tile, the walls a new tile comes with, and a mode in which a press on
## an edge of a tile adds or takes away its wall. It lists the tiles it is given, each
## drawn live by a preview of its own, and hides those the search and the kind leave out;
## it says what the person picks and keeps it, the favourites too. A tile picked that has
## not the walls picked before takes its first: its owner reads them once the tile is
## said. ARC-21.

## The person picked the tile called [param id].
signal tile_picked(id: StringName)
## The person marked the tile called [param id] as a favourite, or took the mark away.
signal favourite_toggled(id: StringName, is_favourite: bool)
## The person picked drawing, or erasing.
signal erasing_picked(is_erasing: bool)
## The person asked to turn the tile a quarter turn.
signal turn_requested
## The person picked the walls called [param variant] for the picked tile.
signal variant_picked(variant: String)
## The person turned the edges mode on or off.
signal edges_toggled(is_on: bool)

## The picture of a tile.
const THUMBNAIL: PackedScene = preload("res://lib/ui/components/ui_thumbnail.tscn")
## Every kind, in place of one.
const EVERY_KIND: int = -1
## The favourites alone, in place of a kind.
const FAVOURITES: int = -2
## What the kinds are called, in the order they are listed.
const KINDS: Dictionary[int, String] = {
	EVERY_KIND: "All",
	FAVOURITES: "Starred",
	CourseTile.Kind.FLAT: "Floors",
	CourseTile.Kind.TURN: "Turns",
	CourseTile.Kind.RAMP: "Ramps",
	CourseTile.Kind.OBSTACLE: "Obstacles",
}

## The tiles to pick from, in the order they are listed.
@export var tiles: Array[CourseTile] = []:
	set(value):
		tiles = value
		_show_tiles()
## The ids of the tiles marked as favourites.
@export var favourites: Array[StringName] = []:
	set(value):
		favourites = value
		_show_tiles()
## The id of the picked tile.
@export var picked_tile: StringName = &"":
	set(value):
		picked_tile = value
		_show_picked()
## Whether a press erases.
@export var is_erasing: bool = false:
	set(value):
		is_erasing = value
		_show_modes()
## The walls the picked tile is placed with, one of the names of its sets of walls.
@export var picked_variant: String = "":
	set(value):
		picked_variant = value
		_show_picked()
## Whether a press switches the wall of an edge.
@export var is_editing_edges: bool = false:
	set(value):
		is_editing_edges = value
		_show_modes()

## The kind whose tiles show, and the words searched for.
var _kind: int = EVERY_KIND
var _words: String = ""
## The picture of each tile listed, in the order of the tiles.
var _cells: Array[UiThumbnail] = []
## The preview that draws each of those pictures.
var _previews: Array[LevelEditorTilePreview] = []

@onready var _search: UiSearchField = %Search
@onready var _kinds: UiSelect = %Kinds
@onready var _grid: UiGridList = %Tiles
@onready var _mode: UiChoice = %Mode
@onready var _turn: UiIconButton = %Turn
@onready var _walls: UiSelect = %Walls
@onready var _walls_title: Label = %WallsTitle
@onready var _edges: UiButton = %Edges


func _ready() -> void:
	_kinds.options = PackedStringArray(KINDS.values())
	_search.text_edited.connect(_on_search_text_edited)
	_kinds.picked.connect(_on_kinds_picked)
	_grid.picked.connect(_on_grid_picked)
	_mode.picked.connect(_on_mode_picked)
	_turn.pressed.connect(turn_requested.emit)
	_walls.picked.connect(_on_walls_picked)
	_edges.pressed.connect(_on_edges_pressed)
	_show_tiles()
	_show_modes()


## Returns the picture of the tile at [param index] of the tiles.
func get_cell(index: int) -> UiThumbnail:
	return _cells[index]


## Returns the preview that draws the tile at [param index] of the tiles.
func get_preview(index: int) -> LevelEditorTilePreview:
	return _previews[index]


## Draws every tile again: the colours of the biome changed.
func redraw_tiles() -> void:
	for preview: LevelEditorTilePreview in _previews:
		preview.redraw()


## Makes a picture for each tile. Only what the tiles are does: a pick or a search keeps
## the pictures.
func _show_tiles() -> void:
	if not is_node_ready():
		return
	while _cells.size() > tiles.size():
		var cell: UiThumbnail = _cells.pop_back()
		_previews.pop_back()
		_grid.remove_child(cell)
		cell.queue_free()
	while _cells.size() < tiles.size():
		var cell: UiThumbnail = THUMBNAIL.instantiate()
		cell.can_be_marked = true
		_grid.add_child(cell)
		cell.marked.connect(_on_cell_marked.bind(cell))
		var preview := LevelEditorTilePreview.new()
		cell.add_child(preview)
		cell.picture = preview.get_texture()
		_previews.append(preview)
		_cells.append(cell)
	for index: int in tiles.size():
		var tile: CourseTile = tiles[index]
		var cell: UiThumbnail = _cells[index]
		if _previews[index].tile != tile:
			_previews[index].tile = tile
		cell.hint = tile.display_name
		cell.is_marked = tile.id in favourites
	_show_filtered()
	_show_picked()


## Hides the tiles the kind and the words searched for leave out.
func _show_filtered() -> void:
	for index: int in mini(_cells.size(), tiles.size()):
		_cells[index].visible = _is_listed(tiles[index])


func _is_listed(tile: CourseTile) -> bool:
	if _kind == FAVOURITES and tile.id not in favourites:
		return false
	if _kind >= 0 and tile.kind != _kind:
		return false
	return _words.is_empty() or tile.display_name.to_lower().contains(_words)


## Marks the picked tile and lists the walls it can be placed with.
func _show_picked() -> void:
	if not is_node_ready():
		return
	var picked: int = _find(picked_tile)
	_grid.picked_index = picked
	var variants: PackedStringArray = []
	if picked >= 0:
		variants = PackedStringArray(tiles[picked].wall_variants.keys())
	if _walls.options != variants:
		_walls.options = variants
	_walls.visible = not variants.is_empty()
	_walls_title.visible = _walls.visible
	var shown: int = maxi(variants.find(picked_variant), 0)
	_walls.picked_index = shown
	# The walls picked are always some the tile has: its first, or none.
	var walls: String = variants[shown] if shown < variants.size() else ""
	if picked_variant != walls:
		picked_variant = walls


func _show_modes() -> void:
	if not is_node_ready():
		return
	_mode.picked_index = 1 if is_erasing else 0
	_edges.is_on = is_editing_edges


## Returns where the tile called [param id] is among the tiles, or -1.
func _find(id: StringName) -> int:
	for index: int in tiles.size():
		if tiles[index].id == id:
			return index
	return -1


func _on_search_text_edited(text: String) -> void:
	_words = text.strip_edges().to_lower()
	_show_filtered()


func _on_kinds_picked(index: int) -> void:
	_kind = KINDS.keys()[index]
	_show_filtered()


func _on_grid_picked(index: int) -> void:
	picked_tile = tiles[index].id
	tile_picked.emit(picked_tile)


func _on_cell_marked(is_marked: bool, cell: UiThumbnail) -> void:
	var id: StringName = tiles[_cells.find(cell)].id
	if is_marked and id not in favourites:
		favourites.append(id)
	elif not is_marked:
		favourites.erase(id)
	_show_filtered()
	favourite_toggled.emit(id, is_marked)


func _on_mode_picked(index: int) -> void:
	is_erasing = index == 1
	erasing_picked.emit(is_erasing)


func _on_walls_picked(index: int) -> void:
	picked_variant = _walls.options[index]
	variant_picked.emit(picked_variant)


func _on_edges_pressed() -> void:
	is_editing_edges = _edges.is_on
	edges_toggled.emit(is_editing_edges)
