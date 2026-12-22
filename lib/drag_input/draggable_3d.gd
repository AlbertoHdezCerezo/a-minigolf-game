class_name Draggable3D
extends Draggable
## A Draggable grabbed only within a circle around a 3D node as the camera shows it, never
## smaller than a fingertip (InputConfig.min_touch_size). SHOT-01, ARC-11.

## The node it is grabbed around.
@export var anchor: Node3D
## The size of a fingertip.
@export var input_config: InputConfig
## The anchor's own radius in metres, such as the ball's.
@export_range(0.0, 10.0, 0.001, "suffix:m") var radius: float = 0.0


func _can_grab_at(screen_position: Vector2) -> bool:
	if anchor == null or input_config == null:
		push_error("%s needs an anchor and an input config." % get_path())
		return false
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return false
	var centre: Vector2 = ScreenProjection.world_to_screen(camera, anchor.global_position)
	var edge: Vector2 = ScreenProjection.world_to_screen(
		camera, anchor.global_position + camera.global_basis.x * radius
	)
	var screen_width: float = get_viewport().get_visible_rect().size.x
	var touch_radius: float = input_config.min_touch_size * screen_width / 2.0
	return screen_position.distance_to(centre) <= maxf(centre.distance_to(edge), touch_radius)
