class_name LevelEditorTilesPanel
extends MarginContainer
## The tiles panel of the level editor, beside the Tiles tool: a browser panel of the
## tiles it is given, each drawn live by a preview of its own, kept by their categories.
## It turns the tiles into the items the browser lists, and leaves it the rest: the
## search, the stars, the pick. Its owner fills the slot under the picked tile with the
## tile's options. It shows only while its status is open. It reads no key and changes no
## level. EDIT-08, ARC-21.

## The person picked the tile called [param id].
signal tile_picked(id: StringName)

## The tiles to pick from, in the order they are listed.
@export var tiles: Array[CourseTile] = []:
	set(value):
		tiles = value
		_show_tiles()
## What it shows. Given none, it makes its own, open.
@export var status: LevelEditorTilesPanelStatus:
	set(value):
		if status != null:
			status.changed.disconnect(_show_open)
		status = value if value != null else _make_own_status()
		status.changed.connect(_show_open)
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

## The preview that draws each tile, in the order of the tiles.
var _tile_previews: Array[LevelEditorTilePreview] = []

@onready var _browser: UiBrowserPanel = %Browser
@onready var _previews: Node = %Previews


func _ready() -> void:
	_browser.filters = LevelEditorTileBrowserItem.CATEGORY_NAMES
	_browser.item_picked.connect(tile_picked.emit)
	if status == null:
		status = _make_own_status()
	else:
		_show_status()
	_show_tiles()
	_show_shortcuts()
	_show_held()


## Returns the slot under the picked tile, which the owner fills with the tile's options
## (its walls, its turn). It shows only while a tile is picked.
func get_details() -> Control:
	return _browser.get_details()


## Returns the browser that lists the tiles.
func get_browser() -> UiBrowserPanel:
	return _browser


## Returns the preview that draws the tile at [param index] of the tiles.
func get_preview(index: int) -> LevelEditorTilePreview:
	return _tile_previews[index]


## Gives the browser an item for each tile. A preview is kept for as long as there is a
## tile at its place, so tiles given again keep their pictures.
func _show_tiles() -> void:
	if not is_node_ready():
		return
	while _tile_previews.size() > tiles.size():
		var preview: LevelEditorTilePreview = _tile_previews.pop_back()
		_previews.remove_child(preview)
		preview.queue_free()
	while _tile_previews.size() < tiles.size():
		var preview := LevelEditorTilePreview.new()
		_previews.add_child(preview)
		_tile_previews.append(preview)
	var items: Array[UiBrowserItem] = []
	for index: int in tiles.size():
		var preview: LevelEditorTilePreview = _tile_previews[index]
		if preview.tile != tiles[index]:
			preview.tile = tiles[index]
		items.append(LevelEditorTileBrowserItem.new(tiles[index], preview.get_texture()))
	_browser.items = items


func _show_status() -> void:
	if not is_node_ready():
		return
	_browser.status = status
	_show_open()


## It takes no room beside the tools while its browser is shut.
func _show_open() -> void:
	if is_node_ready():
		visible = status.is_open


func _show_shortcuts() -> void:
	if is_node_ready():
		_browser.shortcuts = shortcuts


func _show_held() -> void:
	if is_node_ready():
		_browser.held_actions = held_actions


func _make_own_status() -> LevelEditorTilesPanelStatus:
	var own := LevelEditorTilesPanelStatus.new()
	own.is_open = true
	return own
