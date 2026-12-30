class_name LevelEditorPickedTile
extends VBoxContainer
## The tile the draw tile tool places, beside the tool while the tiles panel is shut: its
## picture alone, ringed as the picked tile is in the panel, drawn live and turned as it
## will be placed, with its name as a tip and the keys of the tool one over another under
## it. With no tile it shows a plus. A press on the picture asks for the tiles. It reads
## no key, and lights each key while its owner says its action is held. EDIT-08, TILE-07,
## ARC-21.

## The person pressed the picture, to pick another tile.
signal pressed

## The key of a shortcut.
const KEY_HINT: PackedScene = preload("res://lib/ui/components/ui_key_hint.tscn")
## The tip of the picture while there is no tile.
const NO_TILE_HINT: String = "editor.tiles.pick"

## The tile it shows, or null for none.
var tile: CourseTile:
	set(value):
		tile = value
		_show_tile()
## How many quarter turns the tile is shown turned.
var quarter_turns: int = 0:
	set(value):
		quarter_turns = value
		_show_tile()
## The keys of the tool, listed under the picture.
var shortcuts: Array[UiShortcut] = []:
	set(value):
		shortcuts = value
		_show_shortcuts()
## The actions held now: the shortcut of each has its key lit.
var held_actions: Array[StringName] = []:
	set(value):
		held_actions = value
		_show_held()

## The key of each shortcut, in the order of the shortcuts.
var _keys: Array[UiKeyHint] = []

@onready var _thumbnail: UiThumbnail = %Thumbnail
@onready var _plus: Control = %Plus
@onready var _preview: LevelEditorTilePreview = %Preview
@onready var _shortcuts: GridContainer = %Shortcuts


func _ready() -> void:
	_thumbnail.picture = _preview.get_texture()
	_thumbnail.pressed.connect(pressed.emit)
	_show_tile()
	_show_shortcuts()


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED:
		_show_theme()


## Returns the picture of the tile, which takes the press.
func get_thumbnail() -> UiThumbnail:
	return _thumbnail


## Returns the preview that draws the picture.
func get_preview() -> LevelEditorTilePreview:
	return _preview


## Returns the key of the shortcut at [param index] of the shortcuts.
func get_key(index: int) -> UiKeyHint:
	return _keys[index]


## Draws its picture again, in the colours of another biome.
func redraw() -> void:
	_preview.redraw()


func _show_tile() -> void:
	if not is_node_ready():
		return
	# The preview bakes its tile each time it is given one: only a change is worth it.
	if _preview.quarter_turns != quarter_turns:
		_preview.quarter_turns = quarter_turns
	if _preview.tile != tile:
		_preview.tile = tile
	_thumbnail.hint = NO_TILE_HINT if tile == null else tile.display_name
	_plus.visible = tile == null


## Makes a row for each shortcut: what the key does, then the key, the keys in a column.
func _show_shortcuts() -> void:
	if not is_node_ready():
		return
	for child: Node in _shortcuts.get_children():
		_shortcuts.remove_child(child)
		child.queue_free()
	_keys.clear()
	for shortcut: UiShortcut in shortcuts:
		var words := Label.new()
		words.theme_type_variation = UiThemeConfig.CAPTION
		words.text = shortcut.words
		words.size_flags_horizontal = SIZE_SHRINK_END
		_shortcuts.add_child(words)
		var key: UiKeyHint = KEY_HINT.instantiate()
		key.key = shortcut.key
		key.size_flags_horizontal = SIZE_SHRINK_BEGIN
		_shortcuts.add_child(key)
		_keys.append(key)
	_show_held()
	_show_theme()


func _show_held() -> void:
	if not is_node_ready():
		return
	for index: int in _keys.size():
		_keys[index].is_lit = shortcuts[index].action in held_actions


## Shows the keys only where there is a keyboard.
func _show_theme() -> void:
	if is_node_ready():
		_shortcuts.visible = UiThemeConfig.has_keyboard_in(self) and not shortcuts.is_empty()
