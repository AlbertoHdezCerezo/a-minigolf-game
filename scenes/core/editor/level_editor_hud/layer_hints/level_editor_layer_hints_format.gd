class_name LevelEditorLayerHintsFormat
extends JsonFormat
## The format of the hints of the layers: one JSON text that says which ones show. One left
## out shows; a wrong one refuses the whole text, with a reason. EDIT-05.
##
## [codeblock]
## { "version": 1, "active_layer": true, "layer_numbers": false,
##   "layers_below": true, "placement_height": true }
## [/codeblock]

## The version of the format this code writes and reads.
const VERSION: int = 1

const _KEYS: Array[String] = [
	"version", "active_layer", "layer_numbers", "layers_below", "placement_height"
]


func _to_text(value: Variant) -> String:
	if value is not LevelEditorLayerHints:
		return ""
	var hints: LevelEditorLayerHints = value
	var data: Dictionary = {
		"version": VERSION,
		"active_layer": hints.is_active_layer_highlighted,
		"layer_numbers": hints.are_layers_numbered,
		"layers_below": hints.are_layers_below_set_apart,
		"placement_height": hints.is_placement_height_shown,
	}
	return JSON.stringify(data, "\t", false) + "\n"


func _read(source: Dictionary) -> Parsed:
	if _has_unknown_key(source, _KEYS):
		return Parsed.refused("The hints hold only %s." % ", ".join(_KEYS))
	if _whole(source.get("version")) != VERSION:
		return Parsed.refused("Only version %d is understood." % VERSION)
	for key: String in _KEYS.slice(1):
		if source.get(key, true) is not bool:
			return Parsed.refused("%s is true or false." % key)
	var hints := LevelEditorLayerHints.new()
	hints.is_active_layer_highlighted = source.get("active_layer", true)
	hints.are_layers_numbered = source.get("layer_numbers", true)
	hints.are_layers_below_set_apart = source.get("layers_below", true)
	hints.is_placement_height_shown = source.get("placement_height", true)
	return Parsed.of(hints)
