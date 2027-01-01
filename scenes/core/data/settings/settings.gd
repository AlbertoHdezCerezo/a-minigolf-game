class_name Settings
extends RefCounted
## The settings of the game, for anyone in it to ask. Whoever asks does not care where an answer
## comes from: the device, or what the player chose on the page of the settings. Ask when it is
## needed and keep no copy. PLAT-11, PLAT-12, ARC-02, ARC-42.
##
## [codeblock]
## _leaving.play(_FADE if Settings.reduces_motion() else _LEAVE)
## Settings.saved.set_volume(PlayerSettings.Sound.MUSIC, 2)
## [/codeblock]

## What the device says. Only a test puts another in its place.
static var device := DeviceSettings.new()
## What the player chose, kept on the device. Only a test puts another in its place.
static var saved := SavedSettings.new()


## Returns whether nothing should move by itself.
static func reduces_motion() -> bool:
	return device.reduces_motion()


## Returns the language the game is in: the one the player picked, or else that of their device, or
## the first of [constant PlayerSettings.LANGUAGES] when the game does not have it.
static func language() -> StringName:
	if not saved.language.is_empty():
		return saved.language
	var spoken: StringName = device.language()
	return spoken if spoken in PlayerSettings.LANGUAGES else PlayerSettings.LANGUAGES[0]
