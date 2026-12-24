class_name DraggableControl
extends Draggable
## A Draggable grabbed only on a control as the screen shows it, on an area never smaller
## than a fingertip (InputConfig.min_touch_size), and nowhere while the control is hidden. It
## answers to a press and to a double press alike, so two quick taps on a button are two
## presses. The part of the control a box above it clips away is not grabbed. HUD-03, ARC-11.

## The control it is grabbed on.
@export var control: Control
## The size of a fingertip.
@export var input_config: InputConfig


## Gives [param config] to every DraggableControl under [param root], for whoever wires a
## part of the game to its input.
static func configure_all_in(root: Node, config: InputConfig) -> void:
	for node: Node in root.find_children("*", "DraggableControl", true, false):
		(node as DraggableControl).input_config = config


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
	var grabbed: Rect2 = on_screen.grow_individual(missing.x, missing.y, missing.x, missing.y)
	# What a scrolling box has cut away is not there to be grabbed.
	var holder: Control = control.get_parent_control()
	while holder != null:
		if holder.clip_contents:
			grabbed = grabbed.intersection(
				holder.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, holder.size)
			)
		holder = holder.get_parent_control()
	return grabbed.has_point(screen_position)


func _can_grab_at(screen_position: Vector2) -> bool:
	return is_over(screen_position)
