class_name SkyShapeFormat
extends JsonFormat
## The format of a sky design's file: one JSON text a person or an agent can read and write
## by hand, with a name and the shape's kind and settings. A setting left out keeps its
## default.
##
## [codeblock]
## {
##   "version": 1,
##   "name": "Rays from above",
##   "shape": { "kind": "rays", "spread": 0.8, "repeats": 5.0 }
## }
## [/codeblock]
##
## The name of a design that comes with the game is the key of its text, as
## "sky.rays_from_above"; one saved on the device has the name it was given.
##
## A file that is not the shape of a sky is refused whole, with a reason (see ConfigValues).
## It knows nothing of the disk: [SkyShapeStore] loads and saves. EDIT-13.

const VERSION: int = 1
const MAX_NAME_LENGTH: int = 64
## The key that names the kind of a shape among its settings.
const KIND: String = "kind"
## The kind of a shape whose file names none.
const PLAIN_KIND: String = "bands"

const _KEYS: Array[String] = ["version", "name", "shape"]


## Reads a shape from its kind and settings, as a file holds them. No kind is bands.
static func shape_of(values: Dictionary) -> Parsed:
	var word: Variant = values.get(KIND, PLAIN_KIND)
	var made: SkyShapeConfig = SkyShapeFactory.named(str(word)) if word is String else null
	if made == null:
		return Parsed.refused("kind is one of: %s." % ", ".join(SkyShapeFactory.KINDS.keys()))
	var reason: String = ConfigValues.read_into(made, values, PackedStringArray([KIND]))
	if not reason.is_empty():
		return Parsed.refused(reason)
	return Parsed.of(made)


## The kind and every setting of [param shape], as a file holds them.
static func values_of(shape: SkyShapeConfig) -> Dictionary:
	var values: Dictionary = {KIND: SkyShapeFactory.word_of(shape)}
	values.merge(ConfigValues.of(shape))
	return values


func _to_text(value: Variant) -> String:
	if value is not SkyShapeConfig:
		return ""
	var shape: SkyShapeConfig = value
	var data: Dictionary = {
		"version": VERSION, "name": shape.resource_name, "shape": values_of(shape)
	}
	return JSON.stringify(data, "  ", false) + "\n"


func _read(source: Dictionary) -> Parsed:
	for key: Variant in source:
		if key is not String or not _KEYS.has(key):
			return Parsed.refused('A sky file has no "%s".' % key)
	var version: Variant = source.get("version")
	if version is not float or not is_equal_approx(float(str(version)), VERSION):
		return Parsed.refused("version is %d." % VERSION)
	var name: Variant = source.get("name", "")
	if name is not String or str(name).length() > MAX_NAME_LENGTH:
		return Parsed.refused("name is a text of at most %d characters." % MAX_NAME_LENGTH)
	var values: Variant = source.get("shape", {})
	if values is not Dictionary:
		return Parsed.refused("shape is an object.")
	var shape_values: Dictionary = values
	var parsed: Parsed = shape_of(shape_values)
	if parsed.value != null:
		var shape: SkyShapeConfig = parsed.value
		shape.resource_name = name
	return parsed
