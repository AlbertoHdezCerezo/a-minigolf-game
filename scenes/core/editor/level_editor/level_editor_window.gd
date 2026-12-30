class_name LevelEditorWindow
extends Node
## Gives the level editor a window of its own kind while this is in the tree, and puts the
## game's back after it. The game's window has the shape of a phone and stretches its picture,
## which blurs fine lines: the editor's is wide, and drawn at the screen's own scale, a whole
## number. Make it the last child of its scene: it then leaves the tree first, while the nodes
## that follow the size of the window can still do so. ARC-24.

## The size the window takes, at a scale of 1, or zero to leave it as it is.
@export var size: Vector2i = Vector2i.ZERO

var _size_before: Vector2i
var _position_before: Vector2i
var _mode_before: Window.ContentScaleMode
var _factor_before: float


func _enter_tree() -> void:
	var window: Window = get_window()
	_size_before = window.size
	_position_before = window.position
	_mode_before = window.content_scale_mode
	_factor_before = window.content_scale_factor
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	window.content_scale_factor = maxf(roundf(DisplayServer.screen_get_scale()), 1.0)
	if size != Vector2i.ZERO:
		window.size = Vector2i(Vector2(size) * window.content_scale_factor)
		window.move_to_center()


func _exit_tree() -> void:
	var window: Window = get_window()
	window.content_scale_mode = _mode_before
	window.content_scale_factor = _factor_before
	if size != Vector2i.ZERO:
		window.size = _size_before
		window.position = _position_before
