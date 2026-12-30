class_name LevelEditorTilesPanel
extends MarginContainer
## The tiles panel of the level editor, beside the draw tile tool: a browser panel of the
## tiles it is given, kept by their categories. It turns the tiles into the items the
## browser lists, puts the preview of each in the tree, and leaves the browser the rest: the
## search, the stars, the pick. Its browser shows only while its status is open, and a
## pick shuts it: the picked tile alone is then in its place, turned as its status says,
## and a press on it opens the browser again. It reads no key and changes no level.
## EDIT-08, TILE-07, ARC-21.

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
			status.changed.disconnect(_show_picked)
		status = value if value != null else _make_own_status()
		status.changed.connect(_show_picked)
		_show_status()
## The keys of the tool, listed in its browser and under the picked tile.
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
@onready var _picked: LevelEditorPickedTile = %Picked
@onready var _previews: Node = %Previews


func _ready() -> void:
	_browser.filters = LevelEditorTileBrowserItem.CATEGORY_NAMES
	_browser.item_picked.connect(_on_browser_item_picked)
	_picked.pressed.connect(_on_picked_pressed)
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


## Returns the picked tile, shown while the browser is shut.
func get_picked() -> LevelEditorPickedTile:
	return _picked


## Returns the preview that draws the tile at [param index] of the tiles.
func get_preview(index: int) -> LevelEditorTilePreview:
	return _items[index].preview


## Draws the pictures of the tiles again, in the colours of another biome.
func redraw() -> void:
	for item: LevelEditorTileBrowserItem in _items:
		item.preview.redraw()
	_picked.redraw()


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
	_show_picked()


func _show_status() -> void:
	if not is_node_ready():
		return
	_browser.status = status
	_show_picked()


## Shows the picked tile, turned, in the place of the browser while it is shut.
func _show_picked() -> void:
	if not is_node_ready():
		return
	_picked.visible = not status.is_open
	_picked.quarter_turns = status.quarter_turns
	var tile: CourseTile = null
	for item: LevelEditorTileBrowserItem in _items:
		if item.id == status.picked_id:
			tile = item.tile
			break
	_picked.tile = tile


func _show_shortcuts() -> void:
	if is_node_ready():
		_browser.shortcuts = shortcuts
		_picked.shortcuts = shortcuts


func _show_held() -> void:
	if is_node_ready():
		_browser.held_actions = held_actions
		_picked.held_actions = held_actions


func _make_own_status() -> LevelEditorTilesPanelStatus:
	var own := LevelEditorTilesPanelStatus.new()
	own.is_open = true
	return own


## A pick is what the browser was opened for: it shuts.
func _on_browser_item_picked(id: StringName) -> void:
	status.is_open = false
	tile_picked.emit(id)


func _on_picked_pressed() -> void:
	status.is_open = true
