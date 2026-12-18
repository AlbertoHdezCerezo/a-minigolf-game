class_name CameraFrameSettings
extends RefCounted
## The settings a camera with no perspective needs to show the whole of a box inside the
## safe area of a screen, at every angle of a full turn around the box, and how to put them
## on a camera. SCN-03, SCN-04, LVL-03, PLAT-07.

## The smallest part of the screen, in pixels, the box is fitted into when the margins and
## the safe area leave no room.
const MIN_USABLE_PIXELS: float = 1.0

## Metres of the world shown over the screen's height.
var size: float
## How far the view slides, right and up in metres, so the box sits in the middle of the
## safe area instead of the middle of the screen.
var offset: Vector2


## Returns the settings that fit [param bounds], seen from [param elevation] radians above
## the horizon, inside the safe area of [param screen], leaving [param margin] of the screen
## free on each side. The fit holds at every angle of a full turn, so the box keeps its size
## on screen while the view turns (SCN-04).
static func to_fit_bounds(
	bounds: AABB, elevation: float, screen: DeviceScreen, margin: float
) -> CameraFrameSettings:
	var extent: Vector2 = _extent_over_a_full_turn(bounds, elevation)
	var usable: Vector2 = screen.safe_area.size - 2.0 * margin * screen.size
	usable = usable.max(Vector2(MIN_USABLE_PIXELS, MIN_USABLE_PIXELS))
	var metres_per_pixel: float = maxf(extent.x / usable.x, extent.y / usable.y)
	var off_center: Vector2 = screen.safe_area.get_center() - screen.size / 2.0
	var settings := CameraFrameSettings.new()
	settings.size = metres_per_pixel * screen.size.y
	# Screen pixels grow downwards: a safe area lower on the screen moves the view up.
	settings.offset = Vector2(-off_center.x, off_center.y) * metres_per_pixel
	return settings


## Returns the metres, across and up the screen, that [param bounds] covers at its widest
## and tallest while the view turns around it. Turning, the box sweeps a cylinder: this is
## what the cylinder covers from [param elevation].
static func _extent_over_a_full_turn(bounds: AABB, elevation: float) -> Vector2:
	var radius: float = Vector2(bounds.size.x, bounds.size.z).length() / 2.0
	var half_height: float = radius * sin(elevation) + bounds.size.y / 2.0 * cos(elevation)
	return 2.0 * Vector2(radius, half_height)


## Sets [param camera] to these settings. Where the camera stands and looks is left alone.
func apply_to(camera: Camera3D) -> void:
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = size
	camera.h_offset = offset.x
	camera.v_offset = offset.y
