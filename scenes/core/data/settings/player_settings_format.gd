class_name PlayerSettingsFormat
extends JsonFormat
## The format of a player's settings: one JSON text. A volume left out is that of a new player; a
## wrong one refuses the whole text, with a reason. SAVE-04, ARC-42.
##
## [codeblock]
## { "version": 1, "volumes": { "effects": 4, "nature": 5, "music": 0 } }
## [/codeblock]

## The version of the format this code writes and reads.
const VERSION: int = 1

const _KEYS: Array[String] = ["version", "volumes"]
const _SOUNDS: Dictionary[String, PlayerSettings.Sound] = {
	"effects": PlayerSettings.Sound.EFFECTS,
	"nature": PlayerSettings.Sound.NATURE,
	"music": PlayerSettings.Sound.MUSIC,
}


func _to_text(value: Variant) -> String:
	if value is not PlayerSettings:
		return ""
	var settings: PlayerSettings = value
	var volumes: Dictionary = {}
	for name: String in _SOUNDS:
		volumes[name] = settings.get_volume(_SOUNDS[name])
	return JSON.stringify({"version": VERSION, "volumes": volumes}, "\t", false) + "\n"


func _read(source: Dictionary) -> Parsed:
	if _has_unknown_key(source, _KEYS):
		return Parsed.refused("The settings hold only %s." % ", ".join(_KEYS))
	if _whole(source.get("version")) != VERSION:
		return Parsed.refused("Only version %d is understood." % VERSION)
	var data: Variant = source.get("volumes", {})
	if data is not Dictionary:
		return Parsed.refused("volumes is an object.")
	var volumes: Dictionary = data
	var names: Array[String] = []
	names.assign(_SOUNDS.keys())
	if _has_unknown_key(volumes, names):
		return Parsed.refused("volumes holds only %s." % ", ".join(names))
	var settings := PlayerSettings.new()
	for name: String in volumes:
		var volume: int = _whole(volumes[name])
		if volume < 0 or volume > PlayerSettings.FULL_VOLUME:
			return Parsed.refused(
				"%s is a whole number from 0 to %d." % [name, PlayerSettings.FULL_VOLUME]
			)
		settings.set_volume(_SOUNDS[name], volume)
	return Parsed.of(settings)
