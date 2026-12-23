@abstract class_name Cursors
## The game's own mouse pointers, in place of the system's: a pointer, a hand over what can
## be pressed, a closed hand while a shot is aimed, a cross where a press draws, four
## arrows where a drag moves and two where it moves up and down. Godot is given one picture
## for each of its cursor shapes, once; controls and tools then only name a shape. The
## pictures are in `assets/cursors`, named by what they are for: another set is other
## files there and their hot spots here. The line over a text field stays the system's.

## The picture of each cursor shape the game uses.
const PICTURES: Dictionary[Input.CursorShape, Texture2D] = {
	Input.CURSOR_ARROW: preload("res://assets/cursors/pointer.png"),
	Input.CURSOR_POINTING_HAND: preload("res://assets/cursors/point.png"),
	Input.CURSOR_DRAG: preload("res://assets/cursors/drag.png"),
	Input.CURSOR_CROSS: preload("res://assets/cursors/cross.png"),
	Input.CURSOR_MOVE: preload("res://assets/cursors/move.png"),
	Input.CURSOR_VSIZE: preload("res://assets/cursors/resize_vertical.png"),
}

## The point of each picture that is where the mouse is: the tip of the pointer and of the
## finger, the middle of the others.
const HOT_SPOTS: Dictionary[Input.CursorShape, Vector2] = {
	Input.CURSOR_ARROW: Vector2(4.0, 2.0),
	Input.CURSOR_POINTING_HAND: Vector2(9.0, 2.0),
	Input.CURSOR_DRAG: Vector2(16.0, 16.0),
	Input.CURSOR_CROSS: Vector2(16.0, 16.0),
	Input.CURSOR_MOVE: Vector2(16.0, 16.0),
	Input.CURSOR_VSIZE: Vector2(16.0, 16.0),
}

## The shape shown over the game itself, where no control is under the mouse.
static var shown: Input.CursorShape = Input.CURSOR_ARROW


## Gives Godot the game's pictures. Called once, when the game starts.
static func apply() -> void:
	# A phone has no pointer to draw.
	if not DisplayServer.has_feature(DisplayServer.FEATURE_CUSTOM_CURSOR_SHAPE):
		return
	for shape: Input.CursorShape in PICTURES:
		Input.set_custom_mouse_cursor(PICTURES[shape], shape, HOT_SPOTS[shape])


## Shows [param shape] wherever the mouse is over the game itself and not over a control.
static func show_over_game(shape: Input.CursorShape) -> void:
	if shown == shape:
		return
	shown = shape
	if DisplayServer.has_feature(DisplayServer.FEATURE_CURSOR_SHAPE):
		Input.set_default_cursor_shape(shape)


## Shows the closed hand while a shot is aimed, and the pointer again when it is let go.
static func show_dragging(is_dragging: bool) -> void:
	show_over_game(Input.CURSOR_DRAG if is_dragging else Input.CURSOR_ARROW)
