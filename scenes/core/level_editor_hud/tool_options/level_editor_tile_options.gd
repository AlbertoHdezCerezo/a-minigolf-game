class_name LevelEditorTileOptions
extends VBoxContainer
## The options of the Tiles tool, beside it in the editor's HUD. On a card that keeps the
## press from the level behind it: a line to search the tiles on, their kinds, and the
## tiles themselves as pictures to pick one from, each with a star that marks a favourite.
## Under the card, the keys that erase and turn the tile, shown where there is a keyboard:
## it reads none of them, and lights each while its owner says its key is held. It lists
## the tiles it is given, each drawn live by a preview of its own, and hides those the
## search and the kind leave out; it says what the person picks and keeps it, the
## favourites too. ARC-21.

## The person picked the tile called [param id].
signal tile_picked(id: StringName)
## The person marked the tile called [param id] as a favourite, or took the mark away.
signal favourite_toggled(id: StringName, is_favourite: bool)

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
## Whether the key that erases is held, and the one that turns the tile: each lights its
## key under the card.
@export var is_erase_held: bool = false:
	set(value):
		is_erase_held = value
		_show_keys()
@export var is_turn_held: bool = false:
	set(value):
		is_turn_held = value
		_show_keys()

## The kind whose tiles show, and the words searched for.
var _kind: int = EVERY_KIND
var _words: String = ""
## The picture of each tile listed, in the order of the tiles.
var _cells: Array[UiThumbnail] = []
## The preview that draws each of those pictures.
var _previews: Array[LevelEditorTilePreview] = []

@onready var _card: UiPanel = %Card
@onready var _search: UiSearchField = %Search
@onready var _kinds: UiChoice = %Kinds
@onready var _grid: UiGridList = %Tiles
@onready var _shortcuts: Control = %Shortcuts
@onready var _erase_key: UiKeyHint = %EraseKey
@onready var _turn_key: UiKeyHint = %TurnKey


func _ready() -> void:
	# A panel lets a press through: this one is a menu over the level, so it keeps it.
	_card.mouse_filter = MOUSE_FILTER_STOP
	_kinds.options = PackedStringArray(KINDS.values())
	_search.text_edited.connect(_on_search_text_edited)
	_kinds.picked.connect(_on_kinds_picked)
	_grid.picked.connect(_on_grid_picked)
	_show_tiles()
	_show_shortcuts()
	_show_keys()


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED:
		_show_shortcuts()


## Returns the picture of the tile at [param index] of the tiles.
func get_cell(index: int) -> UiThumbnail:
	return _cells[index]


## Returns the preview that draws the tile at [param index] of the tiles.
func get_preview(index: int) -> LevelEditorTilePreview:
	return _previews[index]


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
	for index: int in tiles.size():
		_cells[index].visible = _is_listed(tiles[index])


func _is_listed(tile: CourseTile) -> bool:
	if _kind == FAVOURITES and tile.id not in favourites:
		return false
	if _kind >= 0 and tile.kind != _kind:
		return false
	return _words.is_empty() or tile.display_name.to_lower().contains(_words)


func _show_picked() -> void:
	if is_node_ready():
		_grid.picked_index = _find(picked_tile)


## Shows the keys only where there is a keyboard.
func _show_shortcuts() -> void:
	if is_node_ready():
		_shortcuts.visible = UiThemeConfig.has_keyboard_in(self)


func _show_keys() -> void:
	if is_node_ready():
		_erase_key.is_lit = is_erase_held
		_turn_key.is_lit = is_turn_held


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
