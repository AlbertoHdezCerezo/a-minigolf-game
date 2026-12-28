class_name UiListRow
extends UiPressable
## A row of a list: something in front, a name, a note, and something behind. A press on
## the row says pressed; a press on a button inside it is the button's. Its name is cut
## where the row has no room for it, unless it is told to be as wide as its name. Picked, it is
## filled with the ink. One that can be put in order is dragged up or down: when the finger
## leaves it above or below it says so, once a frame, and its list moves it back under
## the finger. ARC-21, ARC-11.

## A drag that puts it in order began.
signal drag_started
## It passed a row: -1 is up, 1 is down.
signal moved(by: int)
## The drag is over. Not kept, it was called off and the row goes back where it was.
signal drag_ended(is_kept: bool)

## Its name, shown as it is given: a key is not translated.
@export var title: String = "":
	set(value):
		title = value
		_show()
## A note after its name, in a quieter ink.
@export var note: String = "":
	set(value):
		note = value
		_show()
## Whether it is the one picked in its list.
@export var is_picked: bool = false:
	set(value):
		is_picked = value
		is_on = value
## Whether it is as wide as its name needs, where it would otherwise cut the name.
@export var fits_title: bool = false:
	set(value):
		fits_title = value
		_show()
## Whether it is put in order by dragging.
@export var is_draggable: bool = false:
	set(value):
		is_draggable = value
		_show_keeps_drag()
## How tall it is, as a step of the theme's control sizes.
@export var size_step: UiScalesConfig.ControlSize = UiScalesConfig.ControlSize.MD:
	set(value):
		size_step = value
		_show()

var _has_moved: bool = false
## The frame it last said it moved in: its list lays it out again before it says more.
var _moved_frame: int = -1

@onready var _leading: HBoxContainer = %Leading
@onready var _title: Label = %Title
@onready var _note: Label = %Note
@onready var _trailing: HBoxContainer = %Trailing


func _ready() -> void:
	super()
	_press.moved.connect(_on_press_moved)
	_show_keeps_drag()


## Returns where to put what leads the row: a picture, an icon button.
func get_leading() -> HBoxContainer:
	return _leading


## Returns where to put what trails the row: a chip, an icon button.
func get_trailing() -> HBoxContainer:
	return _trailing


func _show() -> void:
	super()
	if not is_node_ready():
		return
	custom_minimum_size.y = UiThemeConfig.control_height_in(self, size_step)
	_title.text = title
	_title.text_overrun_behavior = (
		TextServer.OVERRUN_NO_TRIMMING if fits_title else TextServer.OVERRUN_TRIM_ELLIPSIS
	)
	_title.add_theme_color_override(UiThemeConfig.FONT_COLOR, get_content_color())
	_note.text = note
	_note.visible = not note.is_empty()
	var quiet: Color = get_content_color(UiThemeConfig.INK_QUIET)
	_note.add_theme_color_override(UiThemeConfig.FONT_COLOR, quiet)


func _counts_as_press() -> bool:
	return not _has_moved


## One put in order keeps its drags when the box it is in would scroll.
func _show_keeps_drag() -> void:
	_press.keeps_finger = is_draggable


func _on_press_went_down(at: Vector2) -> void:
	_has_moved = false
	_moved_frame = -1
	super(at)


func _on_press_moved(at: Vector2) -> void:
	var frame: int = Engine.get_process_frames()
	if not is_draggable or frame == _moved_frame:
		return
	var on_screen: Rect2 = get_global_transform_with_canvas() * Rect2(Vector2.ZERO, size)
	var by: int = 0
	if at.y < on_screen.position.y:
		by = -1
	elif at.y > on_screen.end.y:
		by = 1
	if by == 0:
		return
	if not _has_moved:
		_has_moved = true
		drag_started.emit()
	_moved_frame = frame
	moved.emit(by)


func _on_press_lifted(at: Vector2) -> void:
	super(at)
	if _has_moved:
		drag_ended.emit(true)


func _on_press_called_off() -> void:
	super()
	if _has_moved:
		drag_ended.emit(false)
