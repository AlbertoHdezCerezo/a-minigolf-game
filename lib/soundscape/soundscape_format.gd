class_name SoundscapeFormat
extends JsonFormat
## The format of a soundscape's file: one JSON text a person or an agent can read and write by
## hand. Each layer is its kind and its settings; a setting left out keeps its default.
##
## [codeblock]
## {
##   "version": 1,
##   "name": "Moon harbour",
##   "volume": 0.45,
##   "layers": [
##     { "kind": "recording", "track": "sea_in_harbour", "volume": 0.5 },
##     { "kind": "music", "instrument": "electric_piano", "volume": 0.18,
##       "chords": [[0, 10, 15, 17], [-5, 5, 12, 15]], "seconds_per_chord": 17 }
##   ]
## }
## [/codeblock]
##
## A file that is not a soundscape, or that names a sound that is not there, is refused whole,
## with a reason. ARC-36.

const VERSION: int = 1
const MAX_NAME_LENGTH: int = 64
const MAX_LAYERS: int = 8
## The key that names the kind of a layer among its settings.
const KIND: String = "kind"
const RECORDING: String = "recording"
const MUSIC: String = "music"

const _KEYS: Array[String] = ["version", "name", "volume", "layers"]
## The keys of a file that are not settings of the soundscape itself.
const _OTHER_KEYS: Array[String] = ["version", "name", "layers"]

var _recordings: String
var _instruments: String


## A format whose layers find their sounds in [param recordings] and [param instruments].
func _init(recordings: String, instruments: String) -> void:
	_recordings = recordings
	_instruments = instruments


func _to_text(value: Variant) -> String:
	if value is not Soundscape:
		return ""
	var soundscape: Soundscape = value
	var layers: Array[Dictionary] = []
	for layer: SoundscapeLayer in soundscape.layers:
		var values: Dictionary = {KIND: _kind_of(layer)}
		values.merge(layer.get_values())
		layers.append(values)
	var data: Dictionary = {"version": VERSION, "name": soundscape.resource_name}
	data.merge(ConfigValues.of(soundscape))
	data["layers"] = layers
	return JSON.stringify(data, "  ", false) + "\n"


func _read(source: Dictionary) -> Parsed:
	if _has_unknown_key(source, _KEYS):
		return Parsed.refused("A soundscape file has only: %s." % ", ".join(_KEYS))
	if _whole(source.get("version")) != VERSION:
		return Parsed.refused("version is %d." % VERSION)
	var name: Variant = source.get("name", "")
	if name is not String or str(name).length() > MAX_NAME_LENGTH:
		return Parsed.refused("name is a text of at most %d characters." % MAX_NAME_LENGTH)
	var soundscape := Soundscape.new()
	soundscape.resource_name = name
	var reason: String = ConfigValues.read_into(soundscape, source, PackedStringArray(_OTHER_KEYS))
	if reason.is_empty():
		reason = _read_layers(soundscape, source.get("layers", []))
	return Parsed.of(soundscape) if reason.is_empty() else Parsed.refused(reason)


## Gives [param soundscape] the layers in [param value]. Returns why they were refused, or an
## empty text.
func _read_layers(soundscape: Soundscape, value: Variant) -> String:
	if value is not Array:
		return "layers is a list of at most %d layers." % MAX_LAYERS
	var list: Array = value
	if list.size() > MAX_LAYERS:
		return "layers is a list of at most %d layers." % MAX_LAYERS
	for index: int in list.size():
		if list[index] is not Dictionary:
			return "layer %d is an object." % (index + 1)
		var values: Dictionary = list[index]
		var layer: SoundscapeLayer = _new_layer(values.get(KIND))
		if layer == null:
			return "layer %d: kind is one of: %s, %s." % [index + 1, RECORDING, MUSIC]
		var reason: String = layer.read_values(values, PackedStringArray([KIND]))
		if reason.is_empty():
			reason = layer.get_problem()
		if not reason.is_empty():
			return "layer %d: %s" % [index + 1, reason]
		soundscape.layers.append(layer)
	return ""


## A new layer of the kind a file calls [param word], or null when there is no such kind.
func _new_layer(word: Variant) -> SoundscapeLayer:
	match word:
		RECORDING:
			var recording := RecordingLayer.new()
			recording.folder = _recordings
			return recording
		MUSIC:
			var music := MusicLayer.new()
			music.folder = _instruments
			return music
		_:
			return null


## The word a file calls the kind of [param layer].
func _kind_of(layer: SoundscapeLayer) -> String:
	if layer is RecordingLayer:
		return RECORDING
	if layer is MusicLayer:
		return MUSIC
	push_error("%s has no kind in a soundscape file." % layer.get_display_name())
	return ""
