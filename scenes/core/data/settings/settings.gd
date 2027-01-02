class_name Settings
extends RefCounted
## The settings of the game, for anyone in it to ask. Whoever asks does not care where an answer
## comes from: the device, or what the player chose on the page of the settings. Ask when it is
## needed and keep no copy. What the player chooses is saved at once. PLAT-11, PLAT-12, SAVE-04,
## ARC-02, ARC-42.
##
## [codeblock]
## _leaving.play(_FADE if Settings.reduces_motion() else _LEAVE)
## Settings.saved.set_volume(PlayerSettings.Sound.MUSIC, 2)
## [/codeblock]

const _PLAYER: StringName = &"player"

## What the device says. Only a test puts another in its place.
static var device := DeviceSettings.new()
## Where what the player chose is kept. Only a test puts another in its place, and [member saved] is
## then read from there.
static var files := FileLibrary.new(PlayerSettings.store, PackedStringArray(["user://settings"])):
	set(value):
		files = value
		saved = null
## What the player chose, read from the device the first time it is asked. Each change is saved at
## once. A file that cannot be read counts as the settings of a new player.
## Never put another in its place, as nothing would save it: give [member files] another.
static var saved: PlayerSettings:
	get:
		if saved == null:
			saved = _load()
		return saved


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


static func _load() -> PlayerSettings:
	var settings: PlayerSettings = null
	if files.is_saved(_PLAYER):
		var parsed: Parsed = files.read(_PLAYER)
		settings = parsed.value
		if settings == null:
			push_warning("Settings: %s is left out. %s" % [files.path_of(_PLAYER), parsed.error])
	if settings == null:
		settings = PlayerSettings.new()
	settings.volume_changed.connect(_save.unbind(1))
	settings.language_changed.connect(_save)
	return settings


static func _save() -> void:
	var error: Error = files.save(_PLAYER, saved)
	if error != OK:
		push_error("Settings: they were not saved: %s." % error_string(error))
