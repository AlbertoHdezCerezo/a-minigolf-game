class_name GameCursor
extends Node
## The game's own mouse pointer, in place of the system's arrow: one picture. Its size
## follows the window's width, so it reads the same in a small window as on the whole
## screen: full size when the window is as wide as the screen, smaller as the window
## narrows, down to [constant SMALLEST]. A phone has no pointer to draw.

## The pointer at its full size.
const PICTURE: Texture2D = preload("res://assets/cursors/pointer.png")
## The point of the picture that is where the mouse is: the pointer's tip.
const HOT_SPOT: Vector2 = Vector2(4.0, 2.0)
## The smallest the pointer gets, as a share of its full size.
const SMALLEST: float = 0.5

## The share of its full size the pointer was last drawn at; none yet.
var _scale: float = 0.0


## The share of its full size the pointer has in a window [param window_width] wide on a
## screen [param screen_width] wide.
static func scale_for(window_width: float, screen_width: float) -> float:
	if screen_width <= 0.0:
		return 1.0
	return clampf(window_width / screen_width, SMALLEST, 1.0)


## The pointer's picture at [param scale] of its full size.
static func picture_at(scale: float) -> Image:
	# A copy: the texture hands out the same image each time, and resizing changes it.
	var picture := Image.new()
	picture.copy_from(PICTURE.get_image())
	var size: Vector2i = (Vector2(picture.get_size()) * scale).round()
	picture.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
	return picture


func _ready() -> void:
	get_window().size_changed.connect(_resize_proportional_to_screen)
	_resize_proportional_to_screen()


## Draws the pointer at the size the window's width asks for, as a share of the screen's.
func _resize_proportional_to_screen() -> void:
	if not DisplayServer.has_feature(DisplayServer.FEATURE_CUSTOM_CURSOR_SHAPE):
		return
	var window: Window = get_window()
	var screen_width: float = DisplayServer.screen_get_size(window.current_screen).x
	var scale: float = scale_for(window.size.x, screen_width)
	# A window being resized changes size many times over; most change nothing here.
	if is_equal_approx(scale, _scale):
		return
	_scale = scale
	Input.set_custom_mouse_cursor(picture_at(scale), Input.CURSOR_ARROW, HOT_SPOT * scale)
