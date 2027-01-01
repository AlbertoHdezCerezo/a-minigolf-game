class_name Settings
extends RefCounted
## The settings of the game, for anyone in it to ask. Whoever asks does not care where an answer
## comes from: today from the device, and once there is a page of settings from what the player
## chose there too. Ask when it is needed and keep no copy. PLAT-11, ARC-02.
##
## [codeblock]
## _leaving.play(_FADE if Settings.reduces_motion() else _LEAVE)
## [/codeblock]

## What the device says. Only a test puts another in its place.
static var device := DeviceSettings.new()


## Returns whether nothing should move by itself.
static func reduces_motion() -> bool:
	return device.reduces_motion()
