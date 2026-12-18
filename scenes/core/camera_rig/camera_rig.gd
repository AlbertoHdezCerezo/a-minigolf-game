class_name CameraRig
extends Node3D
## The raised isometric camera: it stands at the centre of the hole and frames the whole of it
## inside the safe area of the screen, the same at every angle. Its CameraPivot turns the
## view as its TurnDrag is dragged with a double press, anywhere on screen. It never moves by
## itself. SCN-02, SCN-03, SCN-04, LVL-03, PLAT-07, DBG-01, ARC-06.

## The closest thing the camera shows. The far end comes from CameraConfig.view_depth.
const NEAR: float = 0.05

## Angles, turning, settling and framing. Changes show at once (DBG-01).
@export var config: CameraConfig

var _bounds: AABB

@onready var _pivot: CameraPivot = %CameraPivot
@onready var _camera: Camera3D = %Camera3D
@onready var _turn_drag: Draggable = %TurnDrag


func _ready() -> void:
	# The view turns on screen frames, not physics ticks: interpolated, the camera would
	# project screen points from where it was a tick ago.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_pivot.config = config
	config.changed.connect(_refresh)
	get_viewport().size_changed.connect(_refresh)
	_turn_drag.drag_moved.connect(_on_turn_drag_drag_moved)
	_turn_drag.drag_ended.connect(_on_turn_drag_drag_ended)
	_turn_drag.drag_cancelled.connect(_on_turn_drag_drag_cancelled)


## Frames [param bounds] from the first rest view: the whole box stays on screen at every
## angle (SCN-03, SCN-04). Called once the course is in place, with its playing bounds.
func frame(bounds: AABB) -> void:
	_bounds = bounds
	position = bounds.get_center()
	_pivot.reset()
	_refresh()


## Returns the screen the hole is framed on, with the part it must stay in (PLAT-07).
func _device_screen() -> DeviceScreen:
	return DeviceScreen.of(get_viewport())


func _on_turn_drag_drag_moved(drag: DragData) -> void:
	_pivot.drag(drag.delta.x)


func _on_turn_drag_drag_ended(drag: DragData) -> void:
	_pivot.release(drag.velocity.x)


## A turn cut short settles where it is, without a flick.
func _on_turn_drag_drag_cancelled(_drag: DragData) -> void:
	_pivot.release(0.0)


func _refresh() -> void:
	if not _bounds.has_surface():
		return
	var settings: CameraFrameSettings = CameraFrameSettings.to_fit_bounds(
		_bounds, deg_to_rad(config.elevation_degrees), _device_screen(), config.frame_margin
	)
	settings.apply_to(_camera)
	_camera.near = NEAR
	_camera.far = config.view_depth
	# Half the depth back, so the hole sits in the middle of what the camera sees.
	_camera.position.z = config.view_depth / 2.0
