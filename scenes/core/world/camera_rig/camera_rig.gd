class_name CameraRig
extends Node3D
## The raised isometric camera: it stands at the centre of the hole and frames the whole of it
## inside the safe area of the screen, the same at every angle. Its CameraPivot turns the
## view as its TurnDrag is dragged with a double press, anywhere on screen. Told to, it zooms
## in, easing: the view leaves the middle of the hole for its subject, the ball, and keeps it
## in the middle of the screen while zoomed. At full zoom-out it shows the whole hole and
## never moves by itself. Its picture can be slid on the screen, which moves nothing in the
## world: behind the menu the hole lies elsewhere.
## SCN-02, SCN-03, SCN-04, SCN-08, LVL-03, PLAT-07, DBG-01, ARC-06, FLOW-08.

## The zoom the view is heading for changed: 1 is the whole hole (SCN-08).
signal zoom_changed(zoom: float)
## The view moved a little on its way to its zoom, or after its subject.
signal view_moved

## The closest thing the camera shows. The far end comes from CameraConfig.view_depth.
const NEAR: float = 0.05

## Angles, turning, settling and framing. Changes show at once (DBG-01).
@export var config: CameraConfig
## What a zoomed view centres on and follows: the ball. Without one, it zooms on the middle
## of the hole.
@export var subject: Node3D
## The furthest zoom. In the game that is the whole hole, 1; the level editor goes further.
@export_range(0.05, 1.0, 0.05) var zoom_min: float = 1.0

## The screen it frames the hole on. Without one, the one its viewport is shown on.
var screen: DeviceScreen

var _bounds: AABB
## The settings that show the whole hole: the zoom starts from them.
var _fit: CameraFrameSettings
var _zoom: CameraZoom
## The zoom last told to the listeners.
var _told_zoom: float = 1.0
## How far down its picture is slid: in the viewport's pixels, and in metres of height.
var _slid_pixels: float = 0.0
var _slid_metres: float = 0.0
## How far up its picture is lifted on top of that, in the viewport's pixels.
var _lifted_pixels: float = 0.0
## How large its picture is, as a share of its own size.
var _picture_size: float = 1.0

@onready var _pivot: CameraPivot = %CameraPivot
@onready var _camera: Camera3D = %Camera3D
@onready var _turn_drag: Draggable = %TurnDrag


func _ready() -> void:
	# The view turns on screen frames, not physics ticks: interpolated, the camera would
	# project screen points from where it was a tick ago.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_pivot.config = config
	_zoom = CameraZoom.new(config)
	_zoom.zoom_min = zoom_min
	set_process(false)
	config.changed.connect(_refresh)
	get_viewport().size_changed.connect(_refresh)
	_turn_drag.drag_moved.connect(_on_turn_drag_drag_moved)
	_turn_drag.drag_ended.connect(_on_turn_drag_drag_ended)
	_turn_drag.drag_cancelled.connect(_on_turn_drag_drag_cancelled)


## Eases the zoom and keeps the subject in view, on screen frames. Off once the whole hole
## shows, in the middle.
func _process(delta: float) -> void:
	var is_easing: bool = _zoom.step(delta)
	_apply_zoom(_zoom.ease_weight(delta))
	var is_back: bool = is_zero_approx(_zoom.centring) and _pivot.position.is_zero_approx()
	if not is_easing and is_back:
		_pivot.position = Vector3.ZERO
		set_process(false)
	view_moved.emit()


## Frames [param bounds] from the first rest view, at full zoom-out: the whole box stays on
## screen at every angle (SCN-03, SCN-04). Called once the hole is in place, with its
## playing bounds.
func frame(bounds: AABB) -> void:
	_bounds = bounds
	position = bounds.get_center()
	_pivot.reset()
	_zoom.reset(false)
	_refresh()
	_tell_zoom()


## Zooms by [param factor], above 1 to zoom in. The view eases there, and may pass either end
## of the zoom a little until [method settle_zoom] (SCN-08).
func zoom_by(factor: float) -> void:
	_zoom.zoom_by(factor)
	_follow_zoom()


## Eases to [param zoom], or to the nearest end of the zoom.
func zoom_to(zoom: float) -> void:
	_zoom.zoom_by(zoom / _zoom.target_zoom)
	settle_zoom()


## Eases to the zoom at which the screen is [param metres] of the world tall.
func zoom_to_height(metres: float) -> void:
	zoom_to(_fit.size / metres)


## Brings a zoom that passed an end back to it, as when the fingers of a pinch lift (SCN-08).
func settle_zoom() -> void:
	_zoom.settle()
	_follow_zoom()


## Eases back to the whole hole (SCN-08).
func reset_zoom() -> void:
	_zoom.reset()
	_follow_zoom()


## Eases the view back to how the hole is first seen. With [param is_eased] off, the turn is
## there at once (FLOW-08).
func turn_back(is_eased: bool = true) -> void:
	_pivot.turn_back(is_eased)
	reset_zoom()


## Gives [param camera] the view it has now.
func copy_view_to(camera: Camera3D) -> void:
	camera.projection = _camera.projection
	camera.size = _camera.size
	camera.h_offset = _camera.h_offset
	camera.v_offset = _camera.v_offset
	camera.near = _camera.near
	camera.far = _camera.far
	camera.global_transform = _camera.global_transform


## Slides the picture down the screen by [param pixels], up if negative, and down by as much as
## a hole [param metres] lower would show, and shows it [param share] as large, as from further
## away. Nothing in the world moves (FLOW-08).
func slide_picture(pixels: float, metres: float, share: float = 1.0) -> void:
	_slid_pixels = pixels
	_slid_metres = metres
	_picture_size = share
	if _fit:
		_apply_zoom(0.0)


## Shows the hole [param pixels] higher on the screen than [method slide_picture] puts it: whoever
## lifts it needs not know who slides it (FLOW-09).
func lift_picture(pixels: float) -> void:
	_lifted_pixels = pixels
	if _fit:
		_apply_zoom(0.0)


## Returns the screen the hole is framed on, with the part it must stay in (PLAT-07).
func _device_screen() -> DeviceScreen:
	return screen if screen else DeviceScreen.of(get_viewport())


func _on_turn_drag_drag_moved(drag: DragData) -> void:
	_pivot.drag(drag.delta.x)


func _on_turn_drag_drag_ended(drag: DragData) -> void:
	_pivot.release(drag.velocity.x)


## A turn cut short settles where it is, without a flick.
func _on_turn_drag_drag_cancelled(_drag: DragData) -> void:
	_pivot.release(0.0)


## Starts easing to the zoom's new target, and tells it.
func _follow_zoom() -> void:
	set_process(_fit != null)
	_tell_zoom()


## Says the zoom the view is heading for, between its ends, when it changed.
func _tell_zoom() -> void:
	var heading_for: float = clampf(_zoom.target_zoom, zoom_min, config.zoom_max)
	if is_equal_approx(heading_for, _told_zoom):
		return
	_told_zoom = heading_for
	zoom_changed.emit(heading_for)


## Shows the hole as large as the zoom says. Zoomed in, the pivot leaves the middle of the
## hole for the subject, so the view centres on it and a turn goes around it. The pivot
## covers [param weight] of the way there, from 0 to 1: eased, the view glides after a
## subject that rolls, or one put back on the tee, and never jumps.
func _apply_zoom(weight: float = 1.0) -> void:
	var shown: float = 1.0 / (_zoom.zoom * _picture_size)
	_camera.size = _fit.size * shown
	_camera.h_offset = _fit.offset.x * shown
	_camera.v_offset = _fit.offset.y * shown + _slide()
	var to_subject := Vector3.ZERO
	if subject:
		# Where the subject is drawn, between two physics ticks.
		to_subject = subject.get_global_transform_interpolated().origin - global_position
	_pivot.position = _pivot.position.lerp(to_subject * _zoom.centring, weight)
	# Half the depth back from the middle of the hole, wherever the pivot stands, so the
	# camera sees the same depth of the hole at every zoom.
	_camera.far = _depth()
	_camera.position.z = _camera.far / 2.0 - _pivot.position.dot(_pivot.basis.z)


## Returns how deep the camera sees: deeper as it goes further than the whole hole, where more
## of what is around it shows.
func _depth() -> float:
	return config.view_depth / clampf(_zoom.zoom, zoom_min, 1.0)


## Returns how far up the camera looks for its picture to be slid down, in metres.
func _slide() -> float:
	var metres_per_pixel: float = _camera.size / get_viewport().get_visible_rect().size.y
	var seen_height: float = cos(deg_to_rad(config.elevation_degrees))
	return (_slid_pixels - _lifted_pixels) * metres_per_pixel + _slid_metres * seen_height


func _refresh() -> void:
	if not _bounds.has_surface():
		return
	_fit = CameraFrameSettings.to_fit_bounds(
		_bounds, deg_to_rad(config.elevation_degrees), _device_screen(), config.frame_margin
	)
	_fit.apply_to(_camera)
	_camera.near = NEAR
	# A closest zoom tuned below the zoom shown brings the view back inside it.
	settle_zoom()
	_apply_zoom()
