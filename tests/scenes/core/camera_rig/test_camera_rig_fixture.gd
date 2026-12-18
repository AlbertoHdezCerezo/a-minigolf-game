extends CameraRig
## A CameraRig on a pretend phone: the safe area of the screen is set by the test instead of
## being read from the display. Test double for the display only.

## The safe area of the screen, in the viewport's pixels. Empty means the whole screen.
var safe_area: Rect2


func _device_screen() -> DeviceScreen:
	if safe_area.has_area():
		return DeviceScreen.new(get_viewport().get_visible_rect().size, safe_area)
	return super()
