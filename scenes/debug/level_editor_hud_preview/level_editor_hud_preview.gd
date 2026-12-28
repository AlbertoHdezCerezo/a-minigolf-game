extends Control
## The level editor's HUD over a sky, under the tabs of a few made-up levels, filled with
## what a level would give it, to look at and to press. It keeps the layers the HUD shows,
## so they are added, named, picked, moved and removed as the HUD asks, and they are the
## same under every tab, as is the biome, whose sky it shows as the HUD says it. It opens
## and closes the levels as the tabs ask, and saves none before closing it; a level that
## is named or saved shows so on its tab; nothing else listens to it. The game stretches
## its picture to the window, which blurs fine lines: while it is shown, this scene draws
## the window at the screen's own scale, a whole number, as the editor will. Debug only.

const ICONS: String = "res://scenes/core/level_editor_hud/icons/"
const OPTIONS: String = "res://scenes/core/level_editor_hud/tool_options/"
const TOOLS: PackedStringArray = ["tool_tile", "tool_area", "tool_ramp", "tool_move", "tool_ground"]
const TOOL_HINTS: PackedStringArray = ["Draw tile", "Areas", "Ramps", "Move", "Ground"]
const TOOL_KEYS: PackedStringArray = ["1", "2", "3", "4", "5"]
const TOOL_OPTIONS: Array[PackedScene] = [
	preload("res://scenes/core/level_editor_hud/tools/tiles_panel/level_editor_tiles_panel.tscn"),
	preload(OPTIONS + "level_editor_area_options.tscn"),
	preload(OPTIONS + "level_editor_ramp_options.tscn"),
	preload(OPTIONS + "level_editor_move_options.tscn"),
	preload(OPTIONS + "level_editor_ground_options.tscn"),
]
const RAMP_HINT: String = "Drag over the tiles the ramp starts from"
## The actions of the draw tile tool's keys, by key.
const TILE_KEYS: Dictionary[Key, StringName] = {KEY_SHIFT: &"erase", KEY_R: &"turn"}
## The keys that open the tiles and shut them.
const OPEN_TILES_KEY: Key = KEY_T
const SHUT_TILES_KEY: Key = KEY_ESCAPE
const TURN: StringName = &"turn"
## The names of the levels open at the start, and which of them has changes not saved.
const LEVELS: PackedStringArray = ["First tiles", "Tower stair", "Over the bridge"]
const NOT_SAVED_LEVEL: int = 1
const TILES: CourseTileLibrary = preload("res://resources/core/tile_libraries/course_tiles.tres")

## The layers shown, from the top: their heights, their names, which are hidden and
## which is picked.
var _heights: Array[int] = [2, 1, 0]
var _names: Array[String] = ["", "", ""]
var _shut: Array[bool] = [true, false, false]
var _picked: int = 1
## The options of each tool, of which the picked tool's show.
var _options: Array[Control] = []

## How the window stretched its picture before the scene, to put back after it.
var _mode_before: Window.ContentScaleMode
var _factor_before: float = 1.0

## What the tiles panel shows: the scene holds it, as the editor's HUD will.
var _tiles_status: LevelEditorTilesPanelStatus = LevelEditorTilesPanelStatus.new()
## The tiles panel, the options of the draw tile tool.
var _tiles: LevelEditorTilesPanel

@onready var _tabs: LevelEditorTabs = %Tabs
@onready var _hud: LevelEditorHud = _tabs.get_hud()
@onready var _biome: Biome = %Biome


func _enter_tree() -> void:
	var window: Window = get_window()
	_mode_before = window.content_scale_mode
	_factor_before = window.content_scale_factor
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	window.content_scale_factor = maxf(roundf(DisplayServer.screen_get_scale()), 1.0)


func _exit_tree() -> void:
	var window: Window = get_window()
	window.content_scale_mode = _mode_before
	window.content_scale_factor = _factor_before


## Lights the tiles panel's keys as they are held, turns the picked tile, and opens and
## shuts the tiles, as the editor will. Debug only: the editor reads its keys through its
## input config.
func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	# A key let go is always read, so none stays lit after another tool is picked.
	if key == null or key.echo or (key.pressed and not _tiles.visible):
		return
	if key.pressed and key.keycode in [OPEN_TILES_KEY, SHUT_TILES_KEY]:
		_tiles_status.is_open = key.keycode == OPEN_TILES_KEY and not _tiles_status.is_open
		return
	if key.keycode not in TILE_KEYS:
		return
	var action: StringName = TILE_KEYS[key.keycode]
	if key.pressed and action == TURN:
		_tiles_status.quarter_turns = (_tiles_status.quarter_turns + 1) % GridSide.TURNS
	var held: Array[StringName] = _tiles.held_actions.duplicate()
	held.erase(action)
	if key.pressed:
		held.append(action)
	_tiles.held_actions = held


func _ready() -> void:
	_hud.biome_changed.connect(_on_hud_biome_changed)
	_hud.biome_id = BiomeLibrary.DEFAULT
	_hud.can_undo = true
	_open_levels()
	_connect_layers()
	_show_layers()
	var icons: Array[Texture2D] = []
	for tool_name: String in TOOLS:
		icons.append(load(ICONS + tool_name + ".svg"))
	var tools: LevelEditorTools = _hud.get_tools()
	tools.icons = icons
	tools.hints = TOOL_HINTS
	tools.keys = TOOL_KEYS
	_add_options(tools)
	tools.picked.connect(_show_options)
	_show_options(tools.picked_index)


## Makes the options of every tool, beside the tools.
func _add_options(tools: LevelEditorTools) -> void:
	for scene: PackedScene in TOOL_OPTIONS:
		var options: Control = scene.instantiate()
		tools.get_options().add_child(options)
		_options.append(options)
		var ramp: LevelEditorRampOptions = options as LevelEditorRampOptions
		var move: LevelEditorMoveOptions = options as LevelEditorMoveOptions
		var tile: LevelEditorTilesPanel = options as LevelEditorTilesPanel
		if tile != null:
			_tiles_status.picked_id = TILES.tiles[0].id
			tile.status = _tiles_status
			tile.tiles = TILES.tiles
			tile.shortcuts = [_shortcut("Shift", "Erase", &"erase"), _shortcut("R", "Turn", TURN)]
			_tiles = tile
		if ramp != null:
			ramp.step_hint = RAMP_HINT
		if move != null:
			move.outside_count = 3


## Opens the levels of the scene, shows the first, and does what the tabs ask.
func _open_levels() -> void:
	var first: LevelEditorTabData
	for index: int in LEVELS.size():
		var tab := LevelEditorTabData.new()
		tab.level.name = LEVELS[index]
		tab.file_name = LEVELS[index].to_snake_case() + ".json"
		tab.is_saved = index != NOT_SAVED_LEVEL
		_tabs.open(tab)
		if index == 0:
			first = tab
	# One already open is shown again.
	_tabs.open(first)
	_tabs.new_requested.connect(_on_tabs_new_requested)
	_tabs.close_requested.connect(_tabs.close.unbind(1))
	_tabs.shown_changed.connect(_on_tabs_shown_changed)
	_hud.get_level_name().name_typed.connect(_on_level_name_typed)
	_hud.save_requested.connect(_on_save_requested)


func _shortcut(key: String, words: String, action: StringName) -> UiShortcut:
	var shortcut := UiShortcut.new()
	shortcut.key = key
	shortcut.words = words
	shortcut.action = action
	return shortcut


## Shows the options of the picked tool.
func _show_options(tool_index: int) -> void:
	for index: int in _options.size():
		_options[index].visible = index == tool_index


func _connect_layers() -> void:
	var layers: LevelEditorLayerStack = _hud.get_layers()
	layers.layer_add_requested.connect(_on_layer_add_requested)
	layers.layer_remove_requested.connect(_on_layer_remove_requested)
	layers.layer_picked.connect(_on_layer_picked)
	layers.layer_moved.connect(_on_layer_moved)
	layers.layer_name_typed.connect(_on_layer_name_typed)
	layers.layer_shown_changed.connect(_on_layer_shown_changed)


func _show_layers() -> void:
	var hidden: PackedInt32Array = []
	for index: int in _shut.size():
		if _shut[index]:
			hidden.append(index)
	_hud.get_layers().show_layers(
		PackedInt32Array(_heights), _picked, hidden, PackedStringArray(_names)
	)


func _on_layer_add_requested(is_above: bool) -> void:
	var at: int = 0 if is_above else _heights.size()
	_heights.insert(at, _heights[0] + 1 if is_above else _heights[-1] - 1)
	_names.insert(at, "")
	_shut.insert(at, false)
	if is_above:
		_picked += 1
	_show_layers()


func _on_layer_remove_requested(index: int) -> void:
	_heights.remove_at(index)
	_names.remove_at(index)
	_shut.remove_at(index)
	if _picked > index or _picked >= _heights.size():
		_picked -= 1
	_show_layers()


func _on_layer_picked(index: int) -> void:
	_picked = index
	_show_layers()


## A layer that is moved takes the place of another: their names and eyes go with them,
## and the heights stay in order.
func _on_layer_moved(index: int, by: int) -> void:
	var is_picked: bool = _picked == index
	var layer_name: String = _names.pop_at(index)
	var is_shut: bool = _shut.pop_at(index)
	_names.insert(index + by, layer_name)
	_shut.insert(index + by, is_shut)
	if is_picked:
		_picked = index + by
	_show_layers()


func _on_layer_name_typed(index: int, text: String) -> void:
	_names[index] = text
	_show_layers()


func _on_layer_shown_changed(index: int, is_shown: bool) -> void:
	_shut[index] = not is_shown


## A new level has no name yet: its name is ready to type.
func _on_tabs_new_requested() -> void:
	var tab := LevelEditorTabData.new()
	tab.is_saved = false
	_tabs.open(tab)
	_hud.get_level_name().start_renaming()


## The editor is never left with no level: a new one takes the place of the last.
func _on_tabs_shown_changed() -> void:
	if _tabs.get_shown() == null:
		_on_tabs_new_requested()


func _on_level_name_typed(text: String) -> void:
	_tabs.get_shown().level.name = text
	_tabs.get_shown().is_saved = false
	_tabs.show_changes()


func _on_save_requested() -> void:
	_tabs.get_shown().is_saved = true
	_tabs.show_changes()


## The tabs and the HUD are told what is behind them, so their inks are the ones that read
## over that sky.
func _on_hud_biome_changed(biome: BiomeConfig) -> void:
	_biome.config = biome
	if biome != null and biome.sky != null:
		_tabs.background = biome.sky.center_color
