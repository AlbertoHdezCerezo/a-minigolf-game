class_name PlayerSettingsFormat
extends JsonFormat
## The format of a player's settings: one JSON text. What is left out is as a new player has it;
## what is wrong refuses the whole text, with a reason. SAVE-04, ARC-42.
##
## [codeblock]
## { "version": 1, "volumes": { "effects": 4, "nature": 5, "music": 0 }, "language": "es" }
## [/codeblock]

## The version of the format this code writes and reads.
const VERSION: int = 1

const _KEYS: Array[String] = ["version", "volumes", "language"]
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
	var source: Dictionary = {"version": VERSION, "volumes": volumes}
	if not settings.language.is_empty():
		source["language"] = settings.language
	return JSON.stringify(source, "\t", false) + "\n"


func _read(source: Dictionary) -> Parsed:
	if _has_unknown_key(source, _KEYS):
		return Parsed.refused("The settings hold only %s." % ", ".join(_KEYS))
	if _whole(source.get("version")) != VERSION:
		return Parsed.refused("Only version %d is understood." % VERSION)
	var settings := PlayerSettings.new()
	var refused: String = _read_volumes(source.get("volumes", {}), settings)
	if refused.is_empty():
		refused = _read_language(source.get("language", ""), settings)
	return Parsed.of(settings) if refused.is_empty() else Parsed.refused(refused)


## Gives [param settings] the volumes of [param source], and returns why they are refused, if so.
func _read_volumes(source: Variant, settings: PlayerSettings) -> String:
	if source is not Dictionary:
		return "volumes is an object."
	var volumes: Dictionary = source
	var names: Array[String] = []
	names.assign(_SOUNDS.keys())
	if _has_unknown_key(volumes, names):
		return "volumes holds only %s." % ", ".join(names)
	for name: String in volumes:
		var volume: int = _whole(volumes[name])
		if volume < 0 or volume > PlayerSettings.FULL_VOLUME:
			return "%s is a whole number from 0 to %d." % [name, PlayerSettings.FULL_VOLUME]
		settings.set_volume(_SOUNDS[name], volume)
	return ""


## Gives [param settings] the language [param source], and returns why it is refused, if so.
func _read_language(source: Variant, settings: PlayerSettings) -> String:
	if source is not String:
		return "language is a text."
	var language := StringName(str(source))
	if not language.is_empty() and language not in PlayerSettings.LANGUAGES:
		return "language is one of %s." % ", ".join(PlayerSettings.LANGUAGES)
	settings.language = language
	return ""
