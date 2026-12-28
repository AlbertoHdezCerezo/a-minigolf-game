class_name DeviceMotion
extends RefCounted
## What the player's device says about motion. PLAT-11.

## What the device answers when it is set to reduce motion; it can also say no or not know.
const _REDUCE: int = 1


## Returns whether the player asked their device for less motion.
static func is_reduced() -> bool:
	return DisplayServer.accessibility_should_reduce_animation() == _REDUCE
