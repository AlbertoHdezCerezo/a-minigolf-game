class_name DeviceSettings
extends RefCounted
## What the phone or computer says about how the player wants things: the one place that asks the
## system. It is asked each time and never kept, so a change while the game is open is followed.
## PLAT-11.

## What the device answers when it is set to reduce motion; it can also say no or not know.
const _REDUCE: int = 1


## Returns whether the player asked their device for less motion.
func reduces_motion() -> bool:
	return DisplayServer.accessibility_should_reduce_animation() == _REDUCE


## Returns the language of the device, without its country: "es" for "es_MX".
func language() -> StringName:
	return StringName(OS.get_locale_language())
