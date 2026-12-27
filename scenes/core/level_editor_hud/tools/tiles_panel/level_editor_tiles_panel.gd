class_name LevelEditorTilesPanel
extends MarginContainer
## The tiles panel of the level editor, beside the Tiles tool: a browser panel of the
## tiles it is given, kept by their categories. It turns the tiles into the items the
## browser lists, puts the preview of each in the tree, and leaves the browser the rest: the
## search, the stars, the pick. It has no large picture of the picked tile: the level
## shows it. It shows only while its status is open. It reads no key and changes no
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

## The item of each tile, in the order of the tiles.
var _items: Array[LevelEditorTileBrowserItem] = []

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


## Returns the browser that lists the tiles.
func get_browser() -> UiBrowserPanel:
	return _browser


## Returns the preview that draws the tile at [param index] of the tiles.
func get_preview(index: int) -> LevelEditorTilePreview:
	return _items[index].preview


## Gives the browser an item for each tile, and puts the preview of each in the tree,
## where it draws. An item is kept for as long as its tile is at its place, so tiles given
## again keep their pictures.
func _show_tiles() -> void:
	if not is_node_ready():
		return
	var items: Array[LevelEditorTileBrowserItem] = []
	for index: int in tiles.size():
		if index < _items.size() and _items[index].tile == tiles[index]:
			items.append(_items[index])
			continue
		var item := LevelEditorTileBrowserItem.new(tiles[index])
		_previews.add_child(item.preview)
		items.append(item)
	for item: LevelEditorTileBrowserItem in _items:
		if item not in items:
			_previews.remove_child(item.preview)
			item.preview.queue_free()
	_items = items
	var listed: Array[UiBrowserItem] = []
	listed.assign(_items)
	_browser.items = listed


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
