extends Control
## The UI style guide: every component of the UI library on one page, to look at and to
## press (ARC-21, ARC-20, DBG-01). The first row changes the page itself: the theme, the
## game's or the dense one of the tools; a dark or a light sky behind it; less motion; and
## the size of the text. Run it from the editor, or with:
##
## godot --path . res://scenes/debug/ui_style_guide/ui_style_guide.tscn
##
## The search field filters the grid of tiles, and the button the grid shows when none is
## left shows them all again. The tabs are picked, closed and added. The rows of the list
## are put in order by dragging. The name of the form is refused while it is "con". The
## Delete button opens the window.

## The tiles of the browser panel that count as warm: the others are cool.
const WARM_TILES: PackedStringArray = ["Coral", "Rose", "Sand"]
## The name the form refuses, to show a row with a problem.
const REFUSED_NAME: String = "con"

## The name of a tab that is added.
const NEW_TAB: String = "Untitled level"

## The dense theme of the tools.
@export var editor_theme: UiThemeConfig
## The theme of the game.
@export var game_theme: UiThemeConfig
## The sky behind the page when it is dark.
@export var dark_sky: Color = Color("#2A2F4A")
## The sky behind the page when it is light.
@export var light_sky: Color = Color("#E9D9C4")

var _settings: UiSettings = UiSettings.new()
## The names of the tabs, from the left, the one with a dot and the one picked.
var _tab_names: Array[String] = ["First tiles", "Tower stair", "Over the bridge", "Windmill"]
var _dotted_tab: String = "Tower stair"
var _picked_tab: int = 0

@onready var _sky: ColorRect = %Sky
@onready var _root: UiRoot = %Root
@onready var _theme_choice: UiChoice = %Theme
@onready var _sky_choice: UiChoice = %SkySide
@onready var _less_motion: UiSwitch = %LessMotion
@onready var _text_scale: UiSlider = %TextScale
@onready var _search: UiSearchField = %Search
@onready var _tiles: UiGridList = %Tiles
@onready var _browser: UiBrowserPanel = %Browser
@onready var _tabs: UiTabStrip = %Tabs
@onready var _layers: UiDividedList = %Layers
@onready var _name_row: UiFormRow = %NameRow
@onready var _name: UiTextField = %Name
@onready var _open_window: UiButton = %ButtonDanger
@onready var _tooltip: UiTooltip = %Tooltip
@onready var _window: UiWindow = %Window
@onready var _cancel: UiButton = %Cancel
@onready var _delete: UiButton = %Delete


func _ready() -> void:
	_root.settings = _settings
	_root.ui_theme = editor_theme
	_show_sky(dark_sky)
	UiTooltip.connect_all_in(self, _tooltip)
	_theme_choice.picked.connect(_on_theme_picked)
	_sky_choice.picked.connect(_on_sky_picked)
	_less_motion.toggled.connect(_on_less_motion_toggled)
	_text_scale.value_changed.connect(_on_text_scale_changed)
	_search.text_edited.connect(_on_search_text_edited)
	_browser.items = _make_browser_items()
	_tiles.empty_action_pressed.connect(_on_tiles_empty_action_pressed)
	_name.text_edited.connect(_on_name_text_edited)
	_on_name_text_edited(_name.text)
	_tabs.picked.connect(_on_tab_picked)
	_tabs.close_requested.connect(_on_tab_close_requested)
	_tabs.new_requested.connect(_on_tab_new_requested)
	_show_tabs()
	for row: Node in _layers.get_children():
		(row as UiListRow).moved.connect(_on_layer_moved.bind(row))
	_open_window.pressed.connect(_window.open)
	_cancel.pressed.connect(_window.close)
	_delete.pressed.connect(_window.close)


## Returns an item for each tile of the grid, for the browser panel to list.
func _make_browser_items() -> Array[UiBrowserItem]:
	var items: Array[UiBrowserItem] = []
	for cell: UiPressable in _tiles.get_cells():
		var is_warm: bool = cell.hint in WARM_TILES
		var item := UiBrowserItem.new()
		item.id = StringName(cell.hint)
		item.title = cell.hint
		item.note = "Warm" if is_warm else "Cool"
		item.tags = [&"warm" if is_warm else &"cool"]
		item.picture = (cell as UiThumbnail).picture
		items.append(item)
	return items


func _show_sky(sky: Color) -> void:
	_sky.color = sky
	_root.background = sky
	_show_window_theme()


## The window's card keeps its own colours, so what is on it has the theme for them.
func _show_window_theme() -> void:
	var card: UiSurfaceConfig = _root.ui_theme.card
	_window.content_theme = (
		_root.theme_over(card.own_background) if card.has_own_colours else null
	)


func _on_theme_picked(index: int) -> void:
	_root.ui_theme = editor_theme if index == 0 else game_theme
	_show_window_theme()


func _on_sky_picked(index: int) -> void:
	_show_sky(dark_sky if index == 0 else light_sky)


func _on_less_motion_toggled(is_on: bool) -> void:
	_settings.reduces_motion = is_on
	_show_window_theme()


func _on_text_scale_changed(value: float) -> void:
	_settings.text_scale = value
	_show_window_theme()


func _on_search_text_edited(text: String) -> void:
	for cell: UiPressable in _tiles.get_cells():
		cell.visible = text.is_empty() or cell.hint.containsn(text)


func _on_tiles_empty_action_pressed() -> void:
	_search.text = ""
	_on_search_text_edited("")


func _on_name_text_edited(text: String) -> void:
	_name_row.problem = "That name is taken" if text == REFUSED_NAME else ""


func _show_tabs() -> void:
	var dotted: PackedInt32Array = [_tab_names.find(_dotted_tab)]
	_tabs.show_tabs(PackedStringArray(_tab_names), _picked_tab, dotted)


func _on_tab_picked(index: int) -> void:
	_picked_tab = index
	_show_tabs()


func _on_tab_close_requested(index: int) -> void:
	_tab_names.remove_at(index)
	if _picked_tab > index or _picked_tab >= _tab_names.size():
		_picked_tab -= 1
	_show_tabs()


func _on_tab_new_requested() -> void:
	_tab_names.append(NEW_TAB)
	_picked_tab = _tab_names.size() - 1
	_show_tabs()


func _on_layer_moved(by: int, row: Node) -> void:
	var place: int = clampi(row.get_index() + by, 0, _layers.get_child_count() - 1)
	_layers.move_child(row, place)
