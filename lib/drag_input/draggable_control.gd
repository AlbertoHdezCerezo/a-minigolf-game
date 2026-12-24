class_name DraggableControl
extends Draggable
## A Draggable grabbed only on a control as the screen shows it, on an area never smaller
## than a fingertip (InputConfig.min_touch_size), and nowhere while the control is hidden. It
## answers to a press and to a double press alike, so two quick taps on a button are two
## presses. HUD-03, ARC-11.

## The control it is grabbed on.
@export var control: Control
## The size of a fingertip.
@export var input_config: InputConfig


## Takes a press and a double press alike, where it can be grabbed.
func accepts(drag: DragData) -> bool:
	return _can_grab_at(drag.start_position)


## Whether [param screen_position] is on the control, or within a fingertip around a control
## smaller than one.
func is_over(screen_position: Vector2) -> bool:
	if control == null or input_config == null:
		push_error("%s needs a control and an input config." % get_path())
		return false
	if not control.is_visible_in_tree():
		return false
	var on_screen: Rect2 = (
		control.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, control.size)
	)
	var fingertip: float = input_config.min_touch_size * get_viewport().get_visible_rect().size.x
	var missing: Vector2 = (Vector2.ONE * fingertip - on_screen.size).max(Vector2.ZERO) / 2.0
	return on_screen.grow_individual(missing.x, missing.y, missing.x, missing.y).has_point(
		screen_position
	)


func _can_grab_at(screen_position: Vector2) -> bool:
	return is_over(screen_position)
