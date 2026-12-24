class_name UiSettings
extends Resource
## What the player can adjust about the UI. A theme reads it to give sizes and times
## ([UiThemeConfig]); it never changes the theme. Its defaults are the game's until a settings
## screen sets them. PLAT-11, ARC-20.

## The smallest the text can be made, as a share of its designed size.
const MIN_TEXT_SCALE: float = 0.8
## The largest the text can be made, as a share of its designed size.
const MAX_TEXT_SCALE: float = 1.6

## How large the text is, as a share of its designed size. Kept between the two limits.
@export_range(MIN_TEXT_SCALE, MAX_TEXT_SCALE, 0.05) var text_scale: float = 1.0:
	set(value):
		text_scale = clampf(value, MIN_TEXT_SCALE, MAX_TEXT_SCALE)
		emit_changed()
## Whether the UI moves at once instead of animating. Whoever makes the settings sets it
## from the device's own setting.
@export var reduces_motion: bool = false:
	set(value):
		reduces_motion = value
		emit_changed()
## Whether the device has a keyboard, so the keys that do things are worth showing.
## Whoever makes the settings sets it from the device.
@export var has_keyboard: bool = true:
	set(value):
		has_keyboard = value
		emit_changed()
