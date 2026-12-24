class_name LevelEditorLoop
extends Loop
## The level editor: a loop of the game, for the desktop, that shows one level in one 3D
## view and changes it. Every change goes through the session as an edit, so the buttons,
## the keyboard and the text commands share one undo. It ends with CLOSED when the person
## goes back to the game, after asking about changes not yet saved.

## The outcome the editor ends with.
const CLOSED: StringName = &"closed"
## The key of the level to open in the start data: a LevelData. Without one the editor opens
## the level file at `level_path`, or an empty level.
const LEVEL: StringName = &"level"
## How much darker than the rim of the sky the screen is round the phone while playing.
const PLAY_SHADE: float = 0.35
## How far over what they float above a tool's floating controls stand, in pixels.
const FLOAT_RISE: float = 12.0
## The least room left between what floats over the level and the edges of the screen.
const FLOAT_MARGIN: float = 8.0
const TILESET: CourseTileset = preload("res://resources/core/tilesets/course_tiles.tres")

## The level file the editor opens when it is started without a level: the person's own
## copy of it, when they saved one.
@export_file("*.json") var level_path: String
## The size the window takes while the editor is open, or zero to leave it as it is. The
## game's own window has the shape of a phone.
@export var window_size: Vector2i = Vector2i(1280, 800)

## What the editor is working on.
var session: LevelEditorSession = LevelEditorSession.new(TILESET)
## The editor's tools, in the order of their buttons.
var tools: Array[LevelEditorTool] = [
	LevelEditorAreaTool.new(session),
	LevelEditorPencilTool.new(session),
	LevelEditorRampTool.new(session),
	LevelEditorMoveTool.new(session),
	LevelEditorGroundTool.new(session),
]
## The editor's levels as files: the one being edited, and the levels window's work.
var documents: LevelEditorDocuments = LevelEditorDocuments.new(session)
## The editor's biomes: the level's, and the person's own.
var biomes: LevelEditorBiomes = LevelEditorBiomes.new(session)
## The editor in words: what the console runs, on the same history as the tools.
var commands: LevelCommandLine = LevelCommandLine.new(session, documents)
## What is wrong with the level, as last checked: empty when it can be played.
var issues: Array[LevelIssue] = []
## The tool the pointer works with.
var active_tool: LevelEditorTool = tools[0]

var _window_size_before: Vector2i
var _design_size_before: Vector2i
## The edit a drag of a layer is making, until the drag ends.
var _layer_drag: LevelEdit
var _is_pressing: bool = false
var _are_marks_stale: bool = false
## Whether the issues are listed: from a save or a play-test that found some, until the
## level has none.
var _lists_issues: bool = false
var _are_issues_stale: bool = false
## The issue whose tiles are marked, or -1.
var _picked_issue: int = -1
## The point of the grid under the pointer, or null when the pointer has not been seen yet.
var _hovered: Variant = null

@onready var _view: LevelEditorView = %LevelEditorView
@onready var _hud: LevelEditorHud = %LevelEditorHud
@onready var _controller: LevelEditorController = %LevelEditorController
@onready var _play_test: LevelEditorPlayTest = %LevelEditorPlayTest
@onready var _levels: LevelEditorLevelsWindow = %LevelEditorLevelsWindow
@onready var _biome_panel: LevelEditorBiomePanel = %LevelEditorBiomePanel
@onready var _console: LevelEditorConsole = %LevelEditorConsole


func _ready() -> void:
	_view.biomes = biomes.library
	_view.show_session(session)
	for tool: LevelEditorTool in tools:
		tool.view = _view
	session.level_changed.connect(_marks_changed)
	session.level_changed.connect(_on_level_changed)
	session.hidden_layers_changed.connect(_marks_changed)
	_view.view_changed.connect(_marks_changed)
	session.active_layer_changed.connect(_marks_changed)
	_view.view_changed.connect(_refresh_view_controls)
	get_viewport().size_changed.connect(_on_size_changed)
	session.history.changed.connect(_refresh_history)
	# A change that is kept may move what floats over the level: a slider let go.
	session.history.changed.connect(_marks_changed)
	session.level_changed.connect(_refresh_layers)
	session.active_layer_changed.connect(_refresh_layers)
	session.active_layer_changed.connect(_refresh_cursor)
	session.hidden_layers_changed.connect(_refresh_layers)
	_controller.zoom_requested.connect(_view.zoom_by)
	_controller.turn_requested.connect(_on_turn_requested)
	_controller.undo_requested.connect(session.undo)
	_controller.redo_requested.connect(session.redo)
	_controller.close_requested.connect(_on_close_requested)
	_controller.save_requested.connect(save)
	_controller.play_requested.connect(play)
	_hud.save_requested.connect(save)
	_hud.play_requested.connect(play)
	_play_test.finished.connect(_on_play_test_finished)
	session.level_opened.connect(_on_level_opened)
	_controller.levels_requested.connect(show_levels)
	_hud.levels_requested.connect(show_levels)
	biomes.list_changed.connect(_refresh_biomes)
	_hud.biome_picked.connect(biomes.pick)
	_hud.biome_new_requested.connect(_on_biome_new_requested)
	_hud.biome_edit_requested.connect(change_biome)
	_biome_panel.save_wanted.connect(biomes.save)
	_biome_panel.delete_requested.connect(_on_biome_delete_requested)
	_biome_panel.closed.connect(_on_biome_panel_closed)
	_biome_panel.changed.connect(_refresh_view_controls)
	documents.show_in(_levels)
	commands.biomes = biomes.library
	_console.line_entered.connect(_on_console_line_entered)
	_controller.console_requested.connect(_console.toggle_console)
	_biome_panel.reparent(_hud.biome_editor_slot, false)
	documents.window_shown.connect(_on_levels_shown)
	_levels.closed.connect(func() -> void: _controller.is_behind_window = false)
	documents.save_failed.connect(_hud.show_save_failed)
	_hud.name_changed.connect(rename)
	_hud.issue_picked.connect(pick_issue)
	_controller.gesture_cancelled.connect(_call_off_gesture)
	_controller.pointer_pressed.connect(_on_pointer_pressed)
	_controller.pointer_moved.connect(_on_pointer_moved)
	_controller.pointer_released.connect(_on_pointer_released)
	_controller.rotate_requested.connect(func() -> void: active_tool.rotate())
	_hud.tool_picked.connect(pick_tool)
	_hud.undo_requested.connect(session.undo)
	_hud.redo_requested.connect(session.redo)
	_hud.close_requested.connect(_on_close_requested)
	_hud.grid_toggled.connect(func(is_shown: bool) -> void: _view.is_grid_visible = is_shown)
	_hud.zoom_changed.connect(func(zoom: float) -> void: _view.zoom = zoom)
	_hud.layer_stack.layer_picked.connect(func(index: int) -> void: session.active_layer = index)
	_hud.layer_stack.layer_added.connect(add_layer)
	_hud.layer_stack.layer_removed.connect(remove_layer)
	_hud.layer_stack.layer_moved.connect(move_layer)
	_hud.layer_stack.drag_ended.connect(_on_layer_drag_ended)
	_hud.layer_stack.layer_hidden_changed.connect(session.set_layer_hidden)
	_refresh_history()
	_refresh_layers()
	_refresh_view_controls()
	_show_tools()
	pick_tool(0)


func _process(_delta: float) -> void:
	if _are_issues_stale:
		_are_issues_stale = false
		_refresh_issues()
	if _are_marks_stale:
		_are_marks_stale = false
		_refresh_marks()


func _start(data: Dictionary) -> void:
	biomes.refresh()
	var given: Variant = data.get(LEVEL)
	if given is LevelData:
		var level: LevelData = given
		documents.path = ""
		session.open(level)
	elif not level_path.is_empty():
		documents.open_file(documents.store.own_copy_of(level_path))
	if window_size != Vector2i.ZERO:
		_take_the_window()
	_show_pointer()


func _end() -> void:
	_give_back_the_window()


## A loop can be freed without ending: what it took of the game's goes back all the same.
func _exit_tree() -> void:
	_give_back_the_window()


## Gives the game its pointer back, and its window when the editor took it.
func _give_back_the_window() -> void:
	Cursors.show_over_game(Input.CURSOR_ARROW)
	if _window_size_before != Vector2i.ZERO:
		get_window().size = _window_size_before
		get_window().content_scale_size = _design_size_before
		_window_size_before = Vector2i.ZERO


## Gives the window the editor's size, a frame late: the loop played before this one is
## still being put away, and must not see the window change.
func _take_the_window() -> void:
	await get_tree().process_frame
	if is_running and is_inside_tree():
		_window_size_before = get_window().size
		_design_size_before = get_window().content_scale_size
		get_window().size = window_size
		# The editor is laid out for its own screen, not for the game's phone: one unit of
		# its controls is one pixel of a window of the size it asks for.
		get_window().content_scale_size = window_size


## Leaves the editor for the game, after asking about changes not yet saved.
func close() -> void:
	documents.leave(end.bind(CLOSED))


## Opens the levels window: where levels are opened, started, copied and deleted.
func show_levels() -> void:
	if not is_playing():
		documents.show_levels()


## Saves the level in its file, whether or not it can be played yet, and lists what is
## wrong with it.
func save() -> Error:
	_hud.commit_name()
	_call_off_gesture()
	var error: Error = documents.save()
	check()
	return error


## Saves the level and plays it inside the phone frame, with the editor put away. A level
## that cannot be played does not start: its issues are listed instead. Returns whether it
## started.
func play() -> bool:
	if _play_test.is_playing():
		return true
	_biome_panel.close_panel()
	save()
	if not issues.is_empty():
		return false
	_hud.show_playing(true, _shade_round_the_phone())
	_console.close_console()
	_view.visible = false
	var phone: Rect2 = _view.phone_rect(_hud.size, 1.0)
	_hud.phone_frame.phone = phone
	_play_test.start(session.level, phone)
	_show_pointer()
	# The keyboard and the mouse are the game's now, but for the keys that stop it.
	_controller.is_behind_game = true
	return true


## Stops the play-test and shows the editor again, as it was left.
func stop_playing() -> void:
	_play_test.stop()


func is_playing() -> bool:
	return _play_test.is_playing()


## Opens the biome editor on the level's biome, when it is one of the person's own. The
## level shows every change at once.
func change_biome() -> void:
	var draft: BiomeConfig = biomes.start_changing()
	if draft != null:
		_view.show_biome_draft(draft)
		_hud.show_changing_biome(true)
		_biome_panel.open_panel(draft)
		_refresh_biomes()


## Checks the level and lists what is wrong with it under the Save button. The list
## follows the level until nothing is wrong. Returns whether the level can be played.
func check() -> bool:
	_lists_issues = true
	_refresh_issues()
	return issues.is_empty()


## Gives the level the name [param text], as one step of undo.
func rename(text: String) -> void:
	session.make("Rename level", func(edit: LevelEdit) -> void: edit.set_name(text))


## Marks the tiles of the issue at [param index] of `issues`, or stops marking them when it
## is picked again.
func pick_issue(index: int) -> void:
	if index < 0 or index >= issues.size():
		return
	_picked_issue = -1 if index == _picked_issue else index
	_show_issues()
	_refresh_marks()


## Works with the tool at [param index] of `tools`.
func pick_tool(index: int) -> void:
	active_tool.back_out()
	# Its floating controls go with it.
	active_tool.floating = null
	_is_pressing = false
	var picked: int = clampi(index, 0, tools.size() - 1)
	active_tool = tools[picked]
	_hud.show_picked_tool(picked, active_tool.has_picker)
	_hud.clear_options()
	active_tool.add_options(_hud.options)
	_hud.show_floating(active_tool.floating)
	_marks_changed()
	if is_running:
		_show_pointer()


## Adds an empty layer at [param index], 0 being the bottom, and works on it.
func add_layer(index: int) -> void:
	var added: LevelEdit = session.make(
		"Add layer", func(edit: LevelEdit) -> void: edit.add_layer(index)
	)
	# A level with every layer it can have gets none, and goes on with the one it had.
	if not added.is_empty():
		session.active_layer = index


## Removes the layer at [param index] with its tiles.
func remove_layer(index: int) -> void:
	session.make("Remove layer", func(edit: LevelEdit) -> void: edit.remove_layer(index))


## Moves the layer at [param from] to [param to], and keeps working on it. A drag of the
## layer stack moves its layer a row at a time: the whole drag is one edit.
func move_layer(from: int, to: int) -> void:
	var edit: LevelEdit = _layer_drag
	if edit == null:
		edit = session.begin("Move layer")
	var before: Array[LevelLayer] = session.level.layers.duplicate()
	edit.move_layer(from, to)
	if session.level.layers != before:
		session.active_layer = to
	if _hud.layer_stack.is_dragging():
		_layer_drag = edit
	else:
		session.commit(edit)


func _show_tools() -> void:
	var names := PackedStringArray()
	var icons: Array[StringName] = []
	var hints := PackedStringArray()
	for tool: LevelEditorTool in tools:
		names.append(tool.label)
		icons.append(tool.icon)
		hints.append(tool.hint)
	_hud.show_tools(names, icons, hints)


func _refresh_history() -> void:
	_hud.show_history(session.history, documents.path.get_file())


func _refresh_layers() -> void:
	var hidden: Array[bool] = []
	for index: int in session.level.layers.size():
		hidden.append(session.is_layer_hidden(index))
	_hud.layer_stack.show_layers(session.level.layers.size(), session.active_layer, hidden)


func _refresh_view_controls() -> void:
	_refresh_cursor()
	_hud.show_zoom(_view.zoom)
	# While the level is played the frame is the game's, at its own size.
	if not _play_test.is_playing():
		_hud.phone_frame.phone = _view.phone_rect(_hud.size)
	var biome: BiomeConfig = _view.get_biome()
	if biome != null and biome.sky != null:
		_hud.show_over(biome.sky.center_color)
		_view.show_grid_over(biome.sky.center_color, _hud.ink)
		_console.theme = _hud.theme


## The picked tool's marked cells are drawn again, once, at the end of the frame: a drag
## changes the level many times in one.
func _marks_changed() -> void:
	_are_marks_stale = true


## Marks the tiles of the picked issue, or else what the picked tool wants marked.
func _refresh_marks() -> void:
	var cells: Array[Vector3i] = active_tool.marked_cells()
	var are_wrong: bool = active_tool.are_marks_wrong
	var note: String = active_tool.get_mark_note(cells.size())
	var place: LevelEditorOverlay.NotePlace = active_tool.mark_note_place
	if _picked_issue >= 0 and _picked_issue < issues.size():
		cells = issues[_picked_issue].cells
		are_wrong = true
		note = issues[_picked_issue].message
		place = LevelEditorOverlay.NotePlace.BESIDE
	var outlines: Array[PackedVector2Array] = []
	for cell: Vector3i in cells:
		outlines.append(_view.cell_outline(Vector2i(cell.x, cell.y), cell.z))
	_hud.overlay.show_marks(outlines, are_wrong, note, place)
	_refresh_selection()
	_refresh_guides()
	_place_floating()


## Draws the picked tool's guides where its points of the world show on the screen.
func _refresh_guides() -> void:
	var outlines: Array[PackedVector2Array] = []
	for outline: PackedVector3Array in active_tool.guide_outlines:
		outlines.append(_on_screen(outline))
	_hud.overlay.show_guides(
		_on_screen(active_tool.guide_edges),
		_on_screen(active_tool.guide_strong_edges),
		outlines,
		_on_screen(active_tool.guide_remove_at)
	)
	var areas: Array[PackedVector2Array] = []
	for area: PackedVector3Array in active_tool.guide_areas:
		areas.append(_on_screen(area))
	var faint_areas: Array[PackedVector2Array] = []
	for area: PackedVector3Array in active_tool.guide_faint_areas:
		faint_areas.append(_on_screen(area))
	_hud.overlay.show_guide_areas(areas, faint_areas)
	_view.preview_ramp = active_tool.preview


## Keeps the picked tool's floating controls over the points it names: centred on the
## first, above the highest of them on the screen. Where the top bar leaves no room above,
## they go under the lowest, and they never leave the screen.
func _place_floating() -> void:
	var control: Control = active_tool.floating
	if control == null:
		return
	var over: PackedVector2Array = _on_screen(active_tool.floating_over)
	control.visible = not over.is_empty()
	if over.is_empty():
		return
	var top: float = over[0].y
	var bottom: float = over[0].y
	for point: Vector2 in over:
		top = minf(top, point.y)
		bottom = maxf(bottom, point.y)
	control.reset_size()
	var room: Rect2 = _hud.floating.get_rect().grow(-FLOAT_MARGIN)
	room = room.grow_side(SIDE_TOP, -(LevelEditorHud.TOP + LevelEditorWidgets.BAR_SIZE))
	var place := Vector2(over[0].x - control.size.x * 0.5, top - FLOAT_RISE - control.size.y)
	if place.y < room.position.y:
		place.y = bottom + FLOAT_RISE
	var last: Vector2 = (room.end - control.size).max(room.position)
	control.position = place.clamp(room.position, last).round()


func _on_screen(points: PackedVector3Array) -> PackedVector2Array:
	var seen := PackedVector2Array()
	for point: Vector3 in points:
		seen.append(_view.screen_position(point))
	return seen


## The pointer over the level is the picked tool's; while the level is played it is the
## game's.
func _show_pointer() -> void:
	Cursors.show_over_game(Input.CURSOR_ARROW if is_playing() else active_tool.pointer_shape)


## Shows the block the picked tool's drag covers, with the lines between its cells.
func _refresh_selection() -> void:
	var area: Rect2i = active_tool.gesture_area
	if not area.has_area():
		_hud.overlay.show_selection(PackedVector2Array())
		return
	var layer: int = session.active_layer
	var last: Vector2i = area.end - Vector2i.ONE
	var north: PackedVector2Array = _view.cell_outline(area.position, layer)
	var east: PackedVector2Array = _view.cell_outline(Vector2i(last.x, area.position.y), layer)
	var south: PackedVector2Array = _view.cell_outline(last, layer)
	var west: PackedVector2Array = _view.cell_outline(Vector2i(area.position.x, last.y), layer)
	var corners := PackedVector2Array([north[0], east[1], south[2], west[3]])
	var lines := PackedVector2Array()
	for column: int in range(1, area.size.x):
		var share: float = float(column) / area.size.x
		lines.append(corners[0].lerp(corners[1], share))
		lines.append(corners[3].lerp(corners[2], share))
	for row: int in range(1, area.size.y):
		var share: float = float(row) / area.size.y
		lines.append(corners[0].lerp(corners[3], share))
		lines.append(corners[1].lerp(corners[2], share))
	_hud.overlay.show_selection(
		corners, lines, active_tool.gesture_note, active_tool.is_gesture_removing
	)


func _refresh_issues() -> void:
	var picked: StringName = issues[_picked_issue].kind if _picked_issue >= 0 else &""
	issues = LevelChecks.run(session.level, session.tileset)
	_picked_issue = -1
	for index: int in issues.size():
		if issues[index].kind == picked:
			_picked_issue = index
	if issues.is_empty():
		_lists_issues = false
	_show_issues()
	_marks_changed()


func _show_issues() -> void:
	var messages := PackedStringArray()
	if _lists_issues:
		for issue: LevelIssue in issues:
			messages.append(issue.message)
	_hud.show_issues(messages, _picked_issue)


## The levels window has the screen: the gesture in progress is called off, and the keys
## are the window's.
func _on_levels_shown() -> void:
	# A name still being typed is the level's before another one is opened over it.
	_hud.commit_name()
	_call_off_gesture()
	_controller.is_behind_window = true


## Another level is in the editor: nothing said about the one before holds.
func _on_level_opened() -> void:
	issues = []
	_picked_issue = -1
	_lists_issues = false
	_show_issues()
	_hud.show_name(session.level.name)


func _refresh_biomes() -> void:
	_hud.show_biomes(
		biomes.get_labels(), biomes.get_picked(), biomes.can_change(), biomes.get_skies()
	)


func _on_biome_new_requested() -> void:
	_biome_panel.close_panel()
	if biomes.make_new().is_empty():
		_refresh_biomes()
	else:
		change_biome()


func _on_biome_delete_requested() -> void:
	_biome_panel.close_panel()
	biomes.delete()


func _on_biome_panel_closed() -> void:
	biomes.stop_changing()
	_view.show_biome_draft(null)
	_hud.show_changing_biome(false)
	_refresh_biomes()


func _on_level_changed() -> void:
	_hud.show_name(session.level.name)
	_refresh_biomes()
	# An undo can take the level out of the biome being changed.
	if biomes.draft != null and not biomes.is_changing_the_levels():
		_biome_panel.close_panel()
	if _lists_issues:
		_are_issues_stale = true


func _refresh_cursor() -> void:
	if _hovered is not Vector2:
		return
	var point: Vector2 = _hovered
	var cell: Vector2i = LevelEditorTool.cell_of(point)
	var side: int = active_tool.edge_under(point)
	if side != 0:
		_hud.overlay.cursor = _view.edge_outline(cell, session.active_layer, side)
	else:
		_hud.overlay.cursor = _view.cell_outline(cell, session.active_layer)


func _on_pointer_pressed(at: Vector2, is_alternate: bool) -> void:
	if is_playing():
		return
	_is_pressing = true
	# A press on the level takes the keyboard back from a text field, and calls off a
	# gesture whose release never came.
	get_viewport().gui_release_focus()
	active_tool.cancel()
	active_tool.press(_view.grid_point_at(at), is_alternate)
	_marks_changed()


func _on_layer_drag_ended() -> void:
	if _layer_drag != null:
		session.commit(_layer_drag)
		_layer_drag = null


## Ends whatever the pointer was in the middle of: a gesture on the level is called off,
## so the level is as it was before it, and a layer being dragged stays where it is. A
## release that comes late does nothing.
func _call_off_gesture() -> void:
	_is_pressing = false
	_hud.layer_stack.end_drag()
	active_tool.cancel()
	_marks_changed()


func _on_pointer_moved(at: Vector2, is_alternate: bool) -> void:
	if is_playing():
		return
	_hovered = _view.grid_point_at(at)
	_refresh_cursor()
	if _is_pressing:
		active_tool.drag(_view.grid_point_at(at), is_alternate)
		_marks_changed()
	elif active_tool.hover(_view.grid_point_at(at), is_alternate):
		_marks_changed()


func _on_pointer_released() -> void:
	if _is_pressing:
		_is_pressing = false
		active_tool.release()
		_marks_changed()


func _on_console_line_entered(line: String) -> void:
	_console.show_reply(commands.run(line))


func _on_size_changed() -> void:
	if _play_test.is_playing():
		var phone: Rect2 = _view.phone_rect(_hud.size, 1.0)
		_hud.phone_frame.phone = phone
		_play_test.place(phone)
	_refresh_view_controls()


func _on_play_test_finished() -> void:
	_view.visible = true
	# The game painted its own sky: the editor's is put back.
	_view.is_sky_round = true
	_hud.show_playing(false)
	_show_pointer()
	_refresh_view_controls()
	_controller.is_behind_game = false


## The colour round the phone while the level is played: the rim of the biome's sky, darker.
func _shade_round_the_phone() -> Color:
	var biome: BiomeConfig = _view.get_biome()
	if biome == null or biome.sky == null:
		return Color.BLACK
	var rim: Color = biome.sky.top_color.lerp(biome.sky.bottom_color, 0.5)
	return rim.lerp(Color.BLACK, PLAY_SHADE)


## Esc calls off the question the levels window asks, or closes that window, or stops a
## play-test, or steps back out of what the picked tool is in the middle of, or leaves the
## editor when there is none of them.
func _on_close_requested() -> void:
	if _levels.visible:
		_levels.go_back()
	elif is_playing():
		stop_playing()
	elif _hud.biome_picker.is_open():
		_hud.biome_picker.set_open(false)
	elif _biome_panel.visible:
		_biome_panel.close_panel()
	elif active_tool.back_out():
		_is_pressing = false
		_marks_changed()
	else:
		close()


func _on_turn_requested(degrees: float) -> void:
	_view.yaw_degrees += degrees
