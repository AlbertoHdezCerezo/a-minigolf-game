class_name LevelEditorLoop
extends Loop
## The level editor: a loop of the game, for the desktop, that shows the levels open in it,
## each in a tab, and changes the one shown. Every change is a command run by the history of
## its level, whoever asks for it. It shows the HUD and the view what they need after each
## one. EDIT-01, EDIT-03, EDIT-05, EDIT-15, EDIT-18, EDIT-19, EDIT-20, ARC-24.

const TILES_PANEL: PackedScene = preload(
	"res://scenes/core/editor/level_editor_hud/tools/tiles_panel/level_editor_tiles_panel.tscn"
)
const RAMP_OPTIONS: PackedScene = preload(
	"res://scenes/core/editor/level_editor_hud/tool_options/level_editor_ramp_options.tscn"
)
const TOOL_ICONS: Array[Texture2D] = [
	preload("res://scenes/core/editor/level_editor_hud/icons/tool_tile.svg"),
	preload("res://scenes/core/editor/level_editor_hud/icons/tool_ramp.svg"),
]
const TOOL_HINTS: PackedStringArray = ["editor.tiles.draw", "editor.ramp.join"]
## What the ramp tool waits for, in words.
const RAMP_STEPS: Dictionary[LevelEditorRampTool.Step, StringName] = {
	LevelEditorRampTool.Step.START_TILES: &"editor.ramp.start_tiles",
	LevelEditorRampTool.Step.START_SIDE: &"editor.ramp.start_side",
	LevelEditorRampTool.Step.END_TILES: &"editor.ramp.end_tiles",
	LevelEditorRampTool.Step.END_SIDE: &"editor.ramp.end_side",
}
## What is said of a level that could not be saved, with the reason in the gap.
const NOT_KEPT: StringName = &"editor.details.not_kept"
## No cell of a level.
const NOWHERE: Vector2i = Vector2i.MAX

## The hole the editor opens with, by its id.
@export var hole_id: StringName

## Where holes are read from and saved.
var library := HoleLibrary.new()
## Where the hints of the layers a person wants are kept.
var hints_path: String = "user://editor/layer_hints.json"

var _tile_tool := LevelEditorDrawTileTool.new(LevelEditorView.TILES)
var _ramp_tool := LevelEditorRampTool.new(LevelEditorView.TILES)
## The tools, in the order of their buttons, and the one picked.
var _tools: Array[LevelEditorTool] = [_tile_tool, _ramp_tool]
var _tool: LevelEditorTool = _tile_tool
## Where the pointer last was over the level, in the pixels of the viewport.
var _pointer: Vector2 = Vector2.INF
## The cell the cursor of the tiles shows on.
var _pointed_cell: Vector2i = NOWHERE

@onready var _view: LevelEditorView = %View
@onready var _tabs: LevelEditorTabs = %Tabs
@onready var _hud: LevelEditorHud = _tabs.get_hud()
@onready var _levels: LevelEditorLevelsWindow = _tabs.get_levels_window()
@onready var _tiles_panel: LevelEditorTilesPanel = TILES_PANEL.instantiate()
@onready var _ramp_options: LevelEditorRampOptions = RAMP_OPTIONS.instantiate()
@onready var _ramp_guide := LevelEditorRampGuide.new()
@onready var _phone_frame := LevelEditorPhoneFrame.new()
@onready var _controller: LevelEditorController = %Controller


func _ready() -> void:
	_controller.undo_requested.connect(_undo)
	_controller.redo_requested.connect(_redo)
	_controller.save_requested.connect(_on_save_requested)
	_controller.levels_requested.connect(_open_levels)
	_controller.pointer_pressed.connect(_on_controller_pointer_pressed)
	_controller.pointer_moved.connect(_on_controller_pointer_moved)
	_controller.pointer_released.connect(_on_controller_pointer_released)
	_controller.enabled_changed.connect(_on_controller_enabled_changed.unbind(1))
	_controller.tiles_requested.connect(_on_controller_tiles_requested)
	_controller.cancel_requested.connect(_on_controller_cancel_requested)
	_controller.action_held.connect(_on_controller_action_held)
	_hud.undo_requested.connect(_undo)
	_hud.redo_requested.connect(_redo)
	_hud.save_requested.connect(_on_save_requested)
	_hud.biome_changed.connect(_on_hud_biome_changed)
	_hud.biome_used.connect(_on_hud_biome_used)
	_hud.get_level_name().name_typed.connect(_on_level_name_typed)
	_hud.get_level_name().levels_requested.connect(_open_levels)
	_levels.library = library
	_levels.level_requested.connect(open_hole)
	_levels.new_requested.connect(open_new)
	_levels.level_deleted.connect(_on_level_deleted)
	var layers: LevelEditorLayerStack = _hud.get_layers()
	layers.layer_picked.connect(_on_layer_picked)
	layers.layer_add_requested.connect(_on_layer_add_requested)
	layers.layer_remove_requested.connect(_on_layer_remove_requested)
	layers.layer_moved.connect(_on_layer_moved)
	_connect_view_controls()
	_show_hints()
	_add_tools()
	_tabs.shown_changed.connect(_on_tabs_shown_changed)
	_tabs.new_requested.connect(open_new)
	_tabs.close_requested.connect(_on_tabs_close_requested)
	if get_tree().current_scene == self:
		# Run on its own, with no GameLoop to start it.
		start()
		has_focus = true


func _start(_data: Dictionary) -> void:
	open_hole(hole_id)
	if _tabs.get_shown() == null:
		open_new()


## Opens the hole [param id] in a tab. A file that is not a hole is refused with an error.
func open_hole(id: StringName) -> void:
	var parsed: Parsed = library.read(id)
	if parsed.value == null:
		push_error("LevelEditorLoop: %s is not a hole. %s" % [id, parsed.error])
		return
	var hole: HoleData = parsed.value
	var tab := LevelEditorTabData.new(hole)
	tab.file_name = library.path_of(id).get_file()
	_open(tab)


## Opens an empty level in a tab, with its name ready to type.
func open_new() -> void:
	var hole := HoleData.new()
	hole.biome = BiomeLibrary.DEFAULT
	var tab := LevelEditorTabData.new(hole)
	tab.is_saved = false
	_open(tab)
	_hud.get_level_name().start_renaming()


func _open_levels() -> void:
	_list_levels()
	_levels.open()


## Lists every level in the window of the levels. What is under way ends first: a drag, and
## a name being typed.
func _list_levels() -> void:
	_tool.release()
	get_viewport().gui_release_focus()
	var changed: Array[StringName] = []
	for tab: LevelEditorTabData in _tabs.get_open_tabs():
		if not tab.is_saved:
			changed.append(tab.file_name.get_basename())
	_levels.list_levels(_tabs.get_shown().file_name.get_basename(), changed)


func _open(tab: LevelEditorTabData) -> void:
	tab.history.changed.connect(_on_history_changed)
	_tabs.open(tab)


## Makes the change of [param command] on the level shown, as one step.
func _run(command: LevelCommand) -> void:
	var history: LevelEditHistory = _tabs.get_shown().history
	history.run(command)
	history.commit()


## Saves the level of [param tab] in the file named after it, and returns whether it could.
## One whose name changed leaves its old file, unless that is one of the game's.
func _save(tab: LevelEditorTabData) -> bool:
	var before: StringName = tab.file_name.get_basename()
	var id: StringName = library.id_for(tab.hole.name, before)
	var error: Error = library.save(id, tab.hole)
	tab.is_saved = error == OK
	tab.problem = "" if error == OK else tr(NOT_KEPT).format({reason = error_string(error)})
	if error == OK:
		tab.file_name = library.path_of(id).get_file()
		if before != id:
			library.delete(before)
	_tabs.show_changes()
	return error == OK


## A drag going on ends first: it is the step undone.
func _undo() -> void:
	_tool.release()
	_tabs.get_shown().history.undo()


func _redo() -> void:
	_tool.release()
	_tabs.get_shown().history.redo()


## Edits the layer at [param layer] of the level shown.
func _edit_layer(layer: int) -> void:
	_tabs.get_shown().active_layer = layer
	_show_layers()


## The stack lists the layers from the top, the level has them from the bottom.
func _show_layers() -> void:
	var tab: LevelEditorTabData = _tabs.get_shown()
	_view.active_layer = tab.active_layer
	var heights: Array = range(tab.hole.layers.size() - 1, -1, -1)
	_hud.get_layers().show_layers(PackedInt32Array(heights), _from_the_other_end(tab.active_layer))
	_tool.follow(tab, _place())
	_show_cursor()


## Turns a place in the stack into a layer of the level shown, and back.
func _from_the_other_end(index: int) -> int:
	return _tabs.get_shown().hole.layers.size() - 1 - index


func _connect_view_controls() -> void:
	var controls: LevelEditorViewControls = _hud.get_view_controls()
	var camera_rig: CameraRig = _view.get_camera_rig()
	controls.min_zoom = camera_rig.zoom_min
	controls.max_zoom = camera_rig.config.zoom_max
	controls.zoom_changed.connect(camera_rig.zoom_to)
	camera_rig.zoom_changed.connect(func(zoom: float) -> void: controls.zoom = zoom)
	camera_rig.view_moved.connect(_on_view_moved)
	controls.grid_toggled.connect(_view.show_grid_lines)
	controls.phone_frame_toggled.connect(_show_phone)
	_controller.grid_toggle_requested.connect(controls.toggle_grid)
	_controller.phone_toggle_requested.connect(controls.toggle_phone_frame)
	_phone_frame.view = _view
	_phone_frame.visible = controls.is_phone_frame_shown
	# Under the rest of the HUD, and in its inks.
	_hud.add_child(_phone_frame)
	_hud.move_child(_phone_frame, 0)


func _show_phone(is_shown: bool) -> void:
	# The view moves under the pointer: what was being drawn ends here.
	_tool.release()
	_phone_frame.visible = is_shown
	_view.is_phone_shown = is_shown


## Gives the view and the HUD the same hints of the layers: those kept the last time, or all
## of them. They are kept again when one is turned on or off.
func _show_hints() -> void:
	var hints: LevelEditorLayerHints = LevelEditorLayerHints.store.load_from(hints_path).value
	if hints == null:
		hints = LevelEditorLayerHints.new()
	_view.hints = hints
	_hud.get_layer_hints().hints = hints
	hints.changed.connect(_keep_hints.bind(hints))


func _keep_hints(hints: LevelEditorLayerHints) -> void:
	var error: Error = LevelEditorLayerHints.store.save_to(hints, hints_path)
	if error != OK:
		push_warning("The hints of the layers were not kept: %s." % error_string(error))


## Puts the tools and their options in the HUD.
func _add_tools() -> void:
	var tools: LevelEditorTools = _hud.get_tools()
	tools.icons = TOOL_ICONS
	tools.hints = TOOL_HINTS
	tools.picked.connect(_on_tools_picked)
	_tiles_panel.status = _tile_tool.status
	_tile_tool.status.changed.connect(_show_cursor)
	_tiles_panel.tiles = LevelEditorView.TILES.tiles
	_tiles_panel.shortcuts = [
		_shortcut("editor.tiles.erase_key", "editor.tiles.erase", LevelEditorController.ERASE),
		_shortcut("R", "editor.tiles.turn_tile", LevelEditorController.TURN),
	]
	tools.get_options().add_child(_tiles_panel)
	_ramp_options.visible = false
	_ramp_options.start_over_requested.connect(_ramp_tool.cancel)
	tools.get_options().add_child(_ramp_options)
	_ramp_guide.tool = _ramp_tool
	_ramp_guide.grid = LevelEditorView.TILES.grid
	# Under the rest of the HUD, and in its inks.
	_hud.add_child(_ramp_guide)
	_hud.move_child(_ramp_guide, 0)
	_ramp_tool.changed.connect(_on_ramp_tool_changed)
	_on_ramp_tool_changed()


func _shortcut(key: String, words: String, action: StringName) -> UiShortcut:
	var shortcut := UiShortcut.new()
	shortcut.key = key
	shortcut.words = words
	shortcut.action = action
	return shortcut


## Shows the cursor of the picked tool. That of the tiles shows once the pointer has been over
## the level: with the tile to be placed, or with none while the key that erases is held.
func _show_cursor() -> void:
	if _tool == _ramp_tool:
		_view.show_ramp_tool(_ramp_tool)
	elif _pointer.is_finite():
		_pointed_cell = _view.cell_at(_pointer)
		var is_erasing: bool = _is_held(LevelEditorController.ERASE)
		var next: HoleTile = null if is_erasing else _tile_tool.next_tile()
		_view.point_at(_pointed_cell, _tile_tool.tile_over(_tabs.get_shown(), _pointed_cell), next)


## Where the pointer is on the layer being edited, in tiles, or an infinite place before it
## has been over the level.
func _place() -> Vector2:
	return _view.place_at(_pointer) if _pointer.is_finite() else Vector2.INF


## Tells the ramp tool which ramp a press would remove.
func _aim(is_erasing: bool) -> void:
	if _tool == _ramp_tool:
		var is_aiming: bool = is_erasing and _pointer.is_finite()
		_ramp_tool.ramp_to_remove = _view.ramp_at(_pointer) if is_aiming else -1


## Shows the HUD all it needs of the level shown.
func _show_level() -> void:
	var tab: LevelEditorTabData = _tabs.get_shown()
	_tabs.show_changes()
	_hud.can_undo = tab.history.command_to_undo() != null
	_hud.can_redo = tab.history.command_to_redo() != null
	# As in the game, a level with no biome, or one that is not there, shows the default one.
	var biome: StringName = tab.hole.biome
	if not _hud.get_biomes_panel().library.has(biome):
		biome = BiomeLibrary.DEFAULT
	if _hud.biome_id != biome:
		_hud.biome_id = biome
	_show_layers()


## What is under way is part of what is saved: a drag, and a name being typed.
func _on_save_requested() -> void:
	_tool.release()
	get_viewport().gui_release_focus()
	_save(_tabs.get_shown())


func _on_controller_pointer_pressed(at: Vector2, is_erasing: bool) -> void:
	_pointer = at
	_aim(is_erasing)
	_tool.press(_tabs.get_shown(), _place(), is_erasing)


func _on_controller_pointer_moved(at: Vector2, is_erasing: bool) -> void:
	_pointer = at
	_aim(is_erasing)
	_tool.drag(_place(), is_erasing)
	if is_erasing != _is_held(LevelEditorController.ERASE):
		# The key went up or down while another window had the keyboard.
		_hold(LevelEditorController.ERASE, is_erasing)
	elif _tool == _tile_tool and _view.cell_at(at) != _pointed_cell:
		_show_cursor()


## Something else is under a pointer that stays still while the view zooms.
func _on_view_moved() -> void:
	if not _pointer.is_finite():
		return
	if _tool == _ramp_tool:
		_aim(_is_held(LevelEditorController.ERASE))
		_tool.drag(_place(), _is_held(LevelEditorController.ERASE))
	elif _view.cell_at(_pointer) != _pointed_cell:
		_show_cursor()


func _on_controller_pointer_released() -> void:
	_tool.release()


func _on_controller_enabled_changed() -> void:
	_tool.cancel()


## The tiles are those of the draw tile tool: they open while it is picked.
func _on_controller_tiles_requested() -> void:
	if _tool == _tile_tool:
		_tile_tool.status.is_open = not _tile_tool.status.is_open


## What is under way first, then the tiles that are open.
func _on_controller_cancel_requested() -> void:
	if _tool.is_drawing():
		_tool.cancel()
	else:
		_tile_tool.status.is_open = false


func _on_controller_action_held(action: StringName, is_held: bool) -> void:
	if is_held and action == LevelEditorController.TURN and _tool == _tile_tool:
		_tile_tool.turn()
	elif action == LevelEditorController.ERASE:
		_aim(is_held)
		if _tool == _ramp_tool and _pointer.is_finite():
			_tool.drag(_place(), is_held)
	_hold(action, is_held)


func _is_held(action: StringName) -> bool:
	return action in _tiles_panel.held_actions


func _hold(action: StringName, is_held: bool) -> void:
	var held: Array[StringName] = _tiles_panel.held_actions.duplicate()
	held.erase(action)
	if is_held:
		held.append(action)
	_tiles_panel.held_actions = held
	_show_cursor()


## What the tool before had under way ends as it would by itself: a drag is kept, a ramp not
## connected is not.
func _on_tools_picked(index: int) -> void:
	_tool.release()
	_tool.cancel()
	_tool = _tools[index]
	_tiles_panel.visible = _tool == _tile_tool
	_ramp_options.visible = _tool == _ramp_tool
	_tool.follow(_tabs.get_shown(), _place())
	_show_cursor()


func _on_ramp_tool_changed() -> void:
	_ramp_options.step_hint = RAMP_STEPS[_ramp_tool.get_step()]
	_ramp_options.is_begun = _ramp_tool.is_drawing()
	if _tool == _ramp_tool:
		_show_cursor()


## Only the level shown is ever changed. A command can change nothing: then there is no step.
func _on_history_changed() -> void:
	var tab: LevelEditorTabData = _tabs.get_shown()
	if tab.history.command_to_undo() != null or tab.history.command_to_redo() != null:
		tab.is_saved = false
		tab.problem = ""
	_view.refresh()
	_show_level()


## The editor is never left with no level: a new one takes the place of the last.
func _on_tabs_shown_changed() -> void:
	_tool.release()
	_tool.cancel()
	var tab: LevelEditorTabData = _tabs.get_shown()
	if tab == null:
		open_new()
		return
	_view.open(tab.hole)
	_show_level()


## One that could not be saved stays open, so nothing is lost.
func _on_tabs_close_requested(tab: LevelEditorTabData, is_saved_first: bool) -> void:
	if not is_saved_first or _save(tab):
		_tabs.close(tab)


## The tabs and the HUD are told the sky behind them, so their inks read over it.
func _on_hud_biome_changed(biome: BiomeConfig) -> void:
	_view.show_biome(biome)
	_levels.shown_biome = biome
	_tiles_panel.redraw()
	if biome != null and biome.sky != null:
		_tabs.background = biome.sky.center_color


func _on_hud_biome_used(id: StringName) -> void:
	_run(LevelCommandLibrary.set_biome(id))


func _on_level_name_typed(text: String) -> void:
	_run(LevelCommandLibrary.rename_level(text))


## The tab of a level that is deleted goes with it.
func _on_level_deleted(id: StringName) -> void:
	for tab: LevelEditorTabData in _tabs.get_open_tabs():
		if tab.file_name.get_basename() == id:
			_tabs.close(tab)
			_list_levels()
			return


func _on_layer_picked(index: int) -> void:
	_edit_layer(_from_the_other_end(index))


## A layer that is added is the one to edit. A full level takes no more.
func _on_layer_add_requested(is_above: bool) -> void:
	var hole: HoleData = _tabs.get_shown().hole
	var count: int = hole.layers.size()
	var layer: int = count if is_above else 0
	_run(LevelCommandLibrary.add_layer(layer))
	if hole.layers.size() > count:
		_edit_layer(layer)


func _on_layer_remove_requested(index: int) -> void:
	_run(LevelCommandLibrary.remove_layer(_from_the_other_end(index)))


func _on_layer_moved(index: int, by: int) -> void:
	var to: int = _from_the_other_end(index + by)
	_run(LevelCommandLibrary.move_layer(_from_the_other_end(index), to))
