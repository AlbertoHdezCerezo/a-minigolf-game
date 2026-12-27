class_name LevelEditorTilesPanel
extends VBoxContainer
## The tiles panel of the level editor, beside the Tiles tool: on a card that keeps the
## press from the level behind it, a line to search the tiles on and their categories;
## the starred tiles as a column at the left, whatever is searched; the tiles themselves
## as pictures to pick one from, each with a star; the picked tile large at the right,
## with a slot under it that its owner fills with the tile's options; and the keys of the
## tool at the bottom, shown where there is a keyboard. It draws what its status says,
## and writes to it only what the person does. It reads no key, and lights each key while
## its owner says its action is held. It lists the tiles it is given, each drawn live by
## a preview of its own. EDIT-08, ARC-21.

## The person picked the tile called [param id].
signal tile_picked(id: StringName)

## The picture of a tile, and the key of a shortcut.
const THUMBNAIL: PackedScene = preload("res://lib/ui/components/ui_thumbnail.tscn")
const KEY_HINT: PackedScene = preload("res://lib/ui/components/ui_key_hint.tscn")
## What the categories are called, in the order they are listed.
const CATEGORIES: Dictionary[int, String] = {
	LevelEditorTilesPanelStatus.EVERY_CATEGORY: "All",
	CourseTile.Kind.FLAT: "Floors",
	CourseTile.Kind.TURN: "Turns",
	CourseTile.Kind.RAMP: "Ramps",
	CourseTile.Kind.OBSTACLE: "Obstacles",
}
## The property of a tile the search looks in.
const SEARCHED: StringName = &"display_name"
## The space after a shortcut, before the next.
const SHORTCUT_GAP: float = 10.0
## How thick the lines between its areas are.
const DIVIDER_WIDTH: float = 1.0

## The tiles to pick from, in the order they are listed.
@export var tiles: Array[CourseTile] = []:
	set(value):
		tiles = value
		_show_tiles()
## What it shows. Given none, it makes its own, open.
@export var status: LevelEditorTilesPanelStatus:
	set(value):
		if status != null:
			status.changed.disconnect(_show_status)
		status = value if value != null else _make_own_status()
		status.changed.connect(_show_status)
		_show_status()
## The keys of the tool, listed at the bottom.
@export var shortcuts: Array[UiShortcut] = []:
	set(value):
		shortcuts = value
		_show_shortcuts()
## The actions held now: the shortcut of each has its key lit.
@export var held_actions: Array[StringName] = []:
	set(value):
		held_actions = value
		_show_held()

## The picture of each tile listed, in the order of the tiles, and its small one among
## the starred.
var _cells: Array[UiThumbnail] = []
var _starred_cells: Array[UiThumbnail] = []
## The preview that draws both pictures of each tile.
var _previews: Array[LevelEditorTilePreview] = []
## The key of each shortcut, in the order of the shortcuts.
var _keys: Array[UiKeyHint] = []

@onready var _card: UiPanel = %Card
@onready var _search: UiSearchField = %Search
@onready var _categories: UiChoice = %Categories
@onready var _areas: HBoxContainer = %Areas
@onready var _star_icon: UiIcon = %StarIcon
@onready var _starred: UiGridList = %StarredTiles
@onready var _none_starred: UiPressable = %NoneStarred
@onready var _grid: UiGridList = %Tiles
@onready var _nothing_picked: UiBlankSlate = %NothingPicked
@onready var _picked: Control = %Picked
@onready var _picked_picture: TextureRect = %PickedPicture
@onready var _picked_name: Label = %PickedName
@onready var _picked_category: Label = %PickedCategory
@onready var _details: Control = %Details
@onready var _shortcuts: HBoxContainer = %Shortcuts


func _ready() -> void:
	# A panel lets a press through: this one is a menu over the level, so it keeps it.
	_card.mouse_filter = MOUSE_FILTER_STOP
	_categories.options = PackedStringArray(CATEGORIES.values())
	_search.text_edited.connect(_on_search_text_edited)
	_categories.picked.connect(_on_categories_picked)
	_grid.picked.connect(_on_tile_picked)
	_grid.empty_action_pressed.connect(_on_grid_empty_action_pressed)
	_starred.picked.connect(_on_tile_picked)
	_areas.draw.connect(_draw_dividers)
	_areas.sort_children.connect(_areas.queue_redraw)
	# The pictures first: showing a status reads them.
	_show_tiles()
	if status == null:
		status = _make_own_status()
	_show_shortcuts()


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED:
		_show_theme()


## Returns the slot under the picked tile, which the owner fills with the tile's options.
## It shows only while a tile is picked.
func get_details() -> Control:
	return _details


## Returns the picture of the tile at [param index] of the tiles.
func get_cell(index: int) -> UiThumbnail:
	return _cells[index]


## Returns the small picture, among the starred, of the tile at [param index] of the tiles.
func get_starred_cell(index: int) -> UiThumbnail:
	return _starred_cells[index]


## Returns the preview that draws the tile at [param index] of the tiles.
func get_preview(index: int) -> LevelEditorTilePreview:
	return _previews[index]


## Returns the key of the shortcut at [param index] of the shortcuts.
func get_key(index: int) -> UiKeyHint:
	return _keys[index]


## Makes the pictures of each tile. Only what the tiles are does: a pick, a star or a
## search keeps the pictures.
func _show_tiles() -> void:
	if not is_node_ready():
		return
	while _cells.size() > tiles.size():
		for cell: UiThumbnail in [_cells.pop_back(), _starred_cells.pop_back()]:
			cell.get_parent().remove_child(cell)
			cell.queue_free()
		_previews.pop_back()
	while _cells.size() < tiles.size():
		var cell: UiThumbnail = THUMBNAIL.instantiate()
		cell.can_be_marked = true
		_grid.add_child(cell)
		cell.marked.connect(_on_cell_marked.bind(cell))
		var preview := LevelEditorTilePreview.new()
		cell.add_child(preview)
		cell.picture = preview.get_texture()
		var starred_cell: UiThumbnail = THUMBNAIL.instantiate()
		starred_cell.picture = cell.picture
		_starred.add_child(starred_cell)
		_previews.append(preview)
		_cells.append(cell)
		_starred_cells.append(starred_cell)
	for index: int in tiles.size():
		var tile: CourseTile = tiles[index]
		if _previews[index].tile != tile:
			_previews[index].tile = tile
		_cells[index].hint = tile.display_name
		_starred_cells[index].hint = tile.display_name
	_show_status()


## Shows what the status says: whether it is open, the words and the category, the tiles
## they leave, the stars and the picked tile.
func _show_status() -> void:
	if not is_node_ready() or status == null:
		return
	visible = status.is_open
	_search.text = status.fuzzy_search_input
	_categories.picked_index = maxi(CATEGORIES.keys().find(status.filtered_tile_category), 0)
	var listed: Array = (
		Filter
		. filter(
			tiles,
			[
				FuzzySearchCriterion.new(status.fuzzy_search_input, SEARCHED),
				FilterCriterion.new(status.filtered_tile_category, _is_in_category),
			]
		)
	)
	for index: int in tiles.size():
		var is_starred: bool = tiles[index].id in status.starred_tile_ids
		_cells[index].visible = tiles[index] in listed
		_cells[index].is_marked = is_starred
		_starred_cells[index].visible = is_starred
	_none_starred.visible = not _starred_cells.any(_is_shown)
	_show_picked()


func _show_picked() -> void:
	var index: int = _find(status.picked_tile_id)
	_grid.picked_index = index
	_starred.picked_index = index
	_nothing_picked.visible = index < 0
	_picked.visible = index >= 0
	if index < 0:
		_picked_picture.texture = null
		return
	_picked_picture.texture = _cells[index].picture
	_picked_name.text = tiles[index].display_name
	_picked_category.text = CATEGORIES.get(tiles[index].kind, "")


## Makes a key and its words for each shortcut.
func _show_shortcuts() -> void:
	if not is_node_ready():
		return
	for child: Node in _shortcuts.get_children():
		_shortcuts.remove_child(child)
		child.queue_free()
	_keys.clear()
	for shortcut: UiShortcut in shortcuts:
		var key: UiKeyHint = KEY_HINT.instantiate()
		key.key = shortcut.key
		_shortcuts.add_child(key)
		_keys.append(key)
		var words := Label.new()
		words.theme_type_variation = UiThemeConfig.CAPTION
		words.text = shortcut.words
		_shortcuts.add_child(words)
		var gap := Control.new()
		gap.custom_minimum_size.x = SHORTCUT_GAP
		gap.mouse_filter = MOUSE_FILTER_IGNORE
		_shortcuts.add_child(gap)
	_show_held()
	_show_theme()


func _show_held() -> void:
	if not is_node_ready():
		return
	for index: int in _keys.size():
		_keys[index].is_lit = shortcuts[index].action in held_actions


## Shows the keys only where there is a keyboard, and the star in the quiet ink.
func _show_theme() -> void:
	if not is_node_ready():
		return
	_shortcuts.visible = UiThemeConfig.has_keyboard_in(self) and not shortcuts.is_empty()
	_star_icon.self_modulate = UiThemeConfig.ink_in(self, UiThemeConfig.INK_QUIET)
	_areas.queue_redraw()


## Draws a hairline in the middle of the gap between each two of its areas.
func _draw_dividers() -> void:
	var ink: Color = UiThemeConfig.ink_in(self, UiThemeConfig.INK_FAINT)
	var before: Control = null
	for child: Node in _areas.get_children():
		var area: Control = child as Control
		if before != null:
			var middle: float = (before.position.x + before.size.x + area.position.x) / 2.0
			var line := Rect2(middle - DIVIDER_WIDTH / 2.0, 0.0, DIVIDER_WIDTH, _areas.size.y)
			_areas.draw_rect(line, ink)
		before = area


func _make_own_status() -> LevelEditorTilesPanelStatus:
	var own := LevelEditorTilesPanelStatus.new()
	own.is_open = true
	return own


func _is_in_category(tile: CourseTile, category: int) -> bool:
	return category == LevelEditorTilesPanelStatus.EVERY_CATEGORY or tile.kind == category


func _is_shown(cell: UiThumbnail) -> bool:
	return cell.visible


## Returns where the tile called [param id] is among the tiles, or -1.
func _find(id: StringName) -> int:
	for index: int in tiles.size():
		if tiles[index].id == id:
			return index
	return -1


func _on_search_text_edited(text: String) -> void:
	status.fuzzy_search_input = text


func _on_categories_picked(index: int) -> void:
	status.filtered_tile_category = CATEGORIES.keys()[index]


## A pick among the tiles or among the starred: both list every tile, in the same order.
func _on_tile_picked(index: int) -> void:
	var id: StringName = tiles[index].id
	status.picked_tile_id = id
	tile_picked.emit(id)


func _on_grid_empty_action_pressed() -> void:
	status.fuzzy_search_input = ""
	status.filtered_tile_category = LevelEditorTilesPanelStatus.EVERY_CATEGORY


func _on_cell_marked(is_marked: bool, cell: UiThumbnail) -> void:
	status.set_starred(tiles[_cells.find(cell)].id, is_marked)
