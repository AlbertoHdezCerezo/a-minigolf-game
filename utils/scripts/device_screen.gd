class_name DeviceScreen
extends RefCounted
## A screen as the game sees it: its size and the part free to draw on. On phones that part
## is the screen without the Dynamic Island and the home indicator. PLAT-07.

## The feature of the exports whose screens have a Dynamic Island or a home indicator.
const PHONE_FEATURE: StringName = &"mobile"

## The whole screen, in viewport pixels.
var size: Vector2
## The part of the screen free to draw on, in viewport pixels.
var safe_area: Rect2


## Returns the screen [param viewport] is shown on. Desktops report their whole monitor as
## safe, so off a phone the whole viewport is.
static func of(viewport: Viewport) -> DeviceScreen:
	var viewport_size: Vector2 = viewport.get_visible_rect().size
	if not OS.has_feature(PHONE_FEATURE):
		return DeviceScreen.new(viewport_size, Rect2(Vector2.ZERO, viewport_size))
	var safe: Rect2 = window_to_viewport(
		Rect2(DisplayServer.get_display_safe_area()),
		Vector2(DisplayServer.window_get_size()),
		viewport_size
	)
	return DeviceScreen.new(viewport_size, safe)


## Returns [param display_safe], given as the display reports it in the pixels of a window
## of [param window_size], in the pixels of a viewport of [param viewport_size]. A display
## that reports nothing usable gives the whole viewport.
static func window_to_viewport(
	display_safe: Rect2, window_size: Vector2, viewport_size: Vector2
) -> Rect2:
	var whole := Rect2(Vector2.ZERO, viewport_size)
	if window_size.x <= 0.0 or window_size.y <= 0.0:
		return whole
	var scale: Vector2 = viewport_size / window_size
	var safe := Rect2(display_safe.position * scale, display_safe.size * scale)
	safe = safe.intersection(whole)
	return safe if safe.has_area() else whole


func _init(screen_size: Vector2, screen_safe_area: Rect2) -> void:
	size = screen_size
	safe_area = screen_safe_area
