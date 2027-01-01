class_name LevelEditorViewControls
extends VBoxContainer
## How the level is looked at, at the bottom left of the editor's HUD: a button that
## shows or hides the grid, one that shows or hides the outline of a phone, and a slider
## for the zoom between a smaller and a larger magnifier. It shows what it is told and
## says what the person changes. ARC-21.

## The person showed or hid the grid.
signal grid_toggled(is_shown: bool)
## The person showed or hid the outline of the phone.
signal phone_frame_toggled(is_shown: bool)
## The person moved the zoom.
signal zoom_changed(zoom: float)

## Whether the grid shows.
@export var is_grid_shown: bool = true:
	set(value):
		is_grid_shown = value
		_show()
## Whether the outline of the phone shows.
@export var is_phone_frame_shown: bool = false:
	set(value):
		is_phone_frame_shown = value
		_show()
## The least and the most the view zooms.
@export var min_zoom: float = 0.2:
	set(value):
		min_zoom = value
		_show()
@export var max_zoom: float = 3.0:
	set(value):
		max_zoom = value
		_show()
## The zoom of the view: 1 is the whole level.
@export var zoom: float = 1.0:
	set(value):
		zoom = value
		_show()

@onready var _grid: UiIconButton = %Grid
@onready var _phone_frame: UiIconButton = %PhoneFrame
@onready var _zoom: UiSlider = %Zoom
@onready var _zoom_out: TextureRect = %ZoomOut
@onready var _zoom_in: TextureRect = %ZoomIn


func _ready() -> void:
	_grid.pressed.connect(toggle_grid)
	_phone_frame.pressed.connect(toggle_phone_frame)
	_zoom.value_changed.connect(_on_zoom_value_changed)
	_show()


## Shows the grid, or hides it, as a press on its button does.
func toggle_grid() -> void:
	is_grid_shown = not is_grid_shown
	grid_toggled.emit(is_grid_shown)


## Shows the outline of the phone, or hides it, as a press on its button does.
func toggle_phone_frame() -> void:
	is_phone_frame_shown = not is_phone_frame_shown
	phone_frame_toggled.emit(is_phone_frame_shown)


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED:
		_show()


func _show() -> void:
	if not is_node_ready():
		return
	_grid.is_on = is_grid_shown
	_phone_frame.is_on = is_phone_frame_shown
	_zoom.min_value = min_zoom
	_zoom.max_value = max_zoom
	_zoom.value = zoom
	var quiet: Color = UiThemeConfig.ink_in(self, UiThemeConfig.INK_QUIET)
	_zoom_out.self_modulate = quiet
	_zoom_in.self_modulate = quiet


func _on_zoom_value_changed(value: float) -> void:
	zoom = value
	zoom_changed.emit(value)
