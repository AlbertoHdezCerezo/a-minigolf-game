class_name LevelEditorLoop
extends Loop
## The level editor: a loop of the game, for the desktop, that shows one level in one 3D
## view and changes it. Every change goes through the session as an edit, so the buttons,
## the keyboard and the text commands share one undo. It ends with CLOSED when the person
## goes back to the game.

## The outcome the editor ends with.
const CLOSED: StringName = &"closed"
## The key of the level to open in the start data: a LevelData. Without one the editor opens
## the level file at `level_path`, or an empty level.
const LEVEL: StringName = &"level"
const TILESET: CourseTileset = preload("res://resources/core/tilesets/course_tiles.tres")

## The level file the editor opens when it is started without a level.
@export_file("*.json") var level_path: String
## The size the window takes while the editor is open, or zero to leave it as it is. The
## game's own window has the shape of a phone.
@export var window_size: Vector2i = Vector2i(1280, 800)

## What the editor is working on.
var session: LevelEditorSession = LevelEditorSession.new(TILESET)

var _window_size_before: Vector2i
var _design_size_before: Vector2i

@onready var _view: LevelEditorView = %LevelEditorView
@onready var _hud: LevelEditorHud = %LevelEditorHud
@onready var _controller: LevelEditorController = %LevelEditorController


func _ready() -> void:
	_view.show_session(session)
	_view.view_changed.connect(_refresh_view_controls)
	get_viewport().size_changed.connect(_refresh_view_controls)
	session.history.changed.connect(_refresh_history)
	session.level_changed.connect(_refresh_layers)
	session.active_layer_changed.connect(_refresh_layers)
	session.hidden_layers_changed.connect(_refresh_layers)
	_controller.zoom_requested.connect(_view.zoom_by)
	_controller.turn_requested.connect(_on_turn_requested)
	_controller.undo_requested.connect(session.undo)
	_controller.redo_requested.connect(session.redo)
	_controller.close_requested.connect(close)
	_controller.gesture_cancelled.connect(_on_gesture_cancelled)
	_hud.undo_requested.connect(session.undo)
	_hud.redo_requested.connect(session.redo)
	_hud.grid_toggled.connect(func(is_shown: bool) -> void: _view.is_grid_visible = is_shown)
	_hud.zoom_changed.connect(func(zoom: float) -> void: _view.zoom = zoom)
	_hud.layer_stack.layer_picked.connect(func(index: int) -> void: session.active_layer = index)
	_hud.layer_stack.layer_added.connect(add_layer)
	_hud.layer_stack.layer_removed.connect(remove_layer)
	_hud.layer_stack.layer_moved.connect(move_layer)
	_hud.layer_stack.layer_hidden_changed.connect(session.set_layer_hidden)
	_refresh_history()
	_refresh_layers()
	_refresh_view_controls()


func _start(data: Dictionary) -> void:
	var given: Variant = data.get(LEVEL)
	if given is LevelData:
		var level: LevelData = given
		session.open(level)
	elif not level_path.is_empty():
		var file: LevelFile = LevelFile.read(level_path)
		if file.level == null:
			push_error("LevelEditorLoop: %s is not a level. %s" % [level_path, file.error])
		else:
			session.open(file.level)
	if window_size != Vector2i.ZERO:
		_take_the_window()


func _end() -> void:
	if _window_size_before != Vector2i.ZERO:
		get_window().size = _window_size_before
		get_window().content_scale_size = _design_size_before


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


## Leaves the editor for the game.
func close() -> void:
	end(CLOSED)


## Adds an empty layer at [param index], 0 being the bottom, and works on it.
func add_layer(index: int) -> void:
	var edit: LevelEdit = session.begin("Add layer")
	edit.add_layer(index)
	session.commit(edit)
	session.active_layer = index


## Removes the layer at [param index] with its tiles.
func remove_layer(index: int) -> void:
	var edit: LevelEdit = session.begin("Remove layer")
	edit.remove_layer(index)
	session.commit(edit)


## Moves the layer at [param from] to [param to], and keeps working on it.
func move_layer(from: int, to: int) -> void:
	var edit: LevelEdit = session.begin("Move layer")
	edit.move_layer(from, to)
	session.commit(edit)
	if not edit.is_empty():
		session.active_layer = to


func _refresh_history() -> void:
	_hud.show_history(session.history)


func _refresh_layers() -> void:
	var hidden: Array[bool] = []
	for index: int in session.level.layers.size():
		hidden.append(session.is_layer_hidden(index))
	_hud.layer_stack.show_layers(session.level.layers.size(), session.active_layer, hidden)


func _refresh_view_controls() -> void:
	_hud.show_zoom(_view.zoom)
	_hud.phone_frame.phone = _view.phone_rect(_hud.size)
	var biome: BiomeConfig = _view.get_biome()
	if biome != null and biome.sky != null:
		_hud.show_over(biome.sky.center_color)
		_view.show_grid_over(biome.sky.center_color, _hud.ink)


func _on_gesture_cancelled() -> void:
	_hud.layer_stack.end_drag()


func _on_turn_requested(degrees: float) -> void:
	_view.yaw_degrees += degrees
