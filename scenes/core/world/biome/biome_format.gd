class_name BiomeFormat
extends JsonFormat
## The format of a biome file: one JSON text a person or an agent can read and write by hand,
## with a name, the id of its soundscape and one section per part of the biome (palette, sky,
## sky_shape, ambient, depth, fog), each holding the settings of that part's config under their
## own names. The sky's shape also names its kind (see SkyShapeFormat). A colour is "#RRGGBB",
## a number is a number. A setting left out keeps its default, so a file can hold only what it
## changes.
##
## [codeblock]
## {
##   "version": 1,
##   "name": "Rose terrace",
##   "soundscape": "rose_terrace",
##   "palette": { "ground_top_color": "#FBD3C9", "flag_color": "#FFC93D" },
##   "sky": { "top_color": "#BFE3DC", "center_color": "#E9F4E6" },
##   "sky_shape": { "kind": "arcs", "curve": 1.5 },
##   "depth": { "color": "#7A5AA8", "strength": 0.16 }
## }
## [/codeblock]
##
## A file that is not a biome is refused whole, with a reason: an unknown section or setting,
## a colour that is not a colour, a number outside its setting's range. Nothing is guessed.
## It knows nothing of the disk: [BiomeStore] loads and saves.

const VERSION: int = 1
const MAX_NAME_LENGTH: int = 64
## The parts of a biome, in the order they are written.
const SECTIONS: Array[StringName] = [&"palette", &"sky", &"sky_shape", &"ambient", &"depth", &"fog"]
## The part that is the shape of the sky.
const SKY_SHAPE: StringName = &"sky_shape"

const _KEYS: Array[String] = ["version", "name", "soundscape"]
## The settings a file from before the sky had a shape of its own kept among the sky's
## colours.
const _ONCE_OF_THE_SKY: Array[String] = ["center_height"]


## Returns every setting of every part of [param biome] as a file holds it, by the name of
## its part. A part the biome leaves empty is as a new one.
static func values_of(biome: BiomeConfig) -> Dictionary:
	var values: Dictionary = {}
	for section: StringName in SECTIONS:
		var part: EditableConfig = biome.get(section)
		if part == null:
			part = new_part(section)
		if part is SkyShapeConfig:
			var shape: SkyShapeConfig = part
			values[String(section)] = SkyShapeFormat.values_of(shape)
		else:
			values[String(section)] = ConfigValues.of(part)
	return values


## Returns a new part of a biome for [param section], with its defaults.
static func new_part(section: StringName) -> EditableConfig:
	match section:
		&"palette":
			return PaletteConfig.new()
		&"sky":
			return SkyConfig.new()
		SKY_SHAPE:
			return BandsSkyShapeConfig.new()
		&"ambient":
			return AmbientConfig.new()
		&"depth":
			return DepthConfig.new()
		_:
			return FogConfig.new()


## Returns [param color] as it is written in a file: "#RRGGBB".
static func color_text(color: Color) -> String:
	return ConfigValues.color_text(color)


## Whether [param value] is a colour as it is written in a file.
static func is_color_text(value: Variant) -> bool:
	return ConfigValues.is_color_text(value)


static func _is_version(value: Variant) -> bool:
	if value is not float:
		return false
	var number: float = value
	return is_equal_approx(number, VERSION)


## The text of the file that holds a biome: every setting of every part.
func _to_text(value: Variant) -> String:
	if value is not BiomeConfig:
		return ""
	var config: BiomeConfig = value
	var data: Dictionary = {"version": VERSION, "name": config.resource_name}
	if not config.soundscape.is_empty():
		data["soundscape"] = String(config.soundscape)
	data.merge(values_of(config))
	return JSON.stringify(data, "  ", false) + "\n"


func _read(source: Dictionary) -> Parsed:
	for key: Variant in source:
		if key is not String or not (_KEYS.has(key) or SECTIONS.has(StringName(str(key)))):
			return Parsed.refused('A biome file has no "%s".' % key)
	var refusal: Parsed = _refusal_of_its_own(source)
	if refusal != null:
		return refusal
	for section: StringName in SECTIONS:
		if source.get(String(section), {}) is not Dictionary:
			return Parsed.refused("%s is an object." % section)
	var parts: Dictionary = _with_the_shape_apart(source)
	var biome := BiomeConfig.new()
	biome.resource_name = str(source.get("name", ""))
	biome.soundscape = StringName(str(source.get("soundscape", "")))
	for section: StringName in SECTIONS:
		var values: Dictionary = parts.get(String(section), {})
		var parsed: Parsed = _read_part(section, values)
		if parsed.value == null:
			return Parsed.refused("%s: %s" % [section, parsed.error])
		biome.set(section, parsed.value)
	return Parsed.of(biome)


## Returns the refusal of what [param source] says of the biome itself, beside its parts, or null
## when nothing is wrong with it.
func _refusal_of_its_own(source: Dictionary) -> Parsed:
	if not _is_version(source.get("version")):
		return Parsed.refused("version is %d." % VERSION)
	var name: Variant = source.get("name", "")
	if name is not String or str(name).length() > MAX_NAME_LENGTH:
		return Parsed.refused("name is a text of at most %d characters." % MAX_NAME_LENGTH)
	var soundscape: Variant = source.get("soundscape", "")
	if soundscape is not String or not (soundscape == "" or StorageId.is_valid(str(soundscape))):
		return Parsed.refused("soundscape is the name of a soundscape file.")
	return null


## Reads one part of a biome from [param values]: the part, or why it is refused.
func _read_part(section: StringName, values: Dictionary) -> Parsed:
	if section == SKY_SHAPE:
		return SkyShapeFormat.shape_of(values)
	var part: EditableConfig = new_part(section)
	var reason: String = ConfigValues.read_into(part, values)
	return Parsed.of(part) if reason.is_empty() else Parsed.refused(reason)


## Returns the sections of [param source] with what was once the sky's and is now its
## shape's moved there, so a file from before still reads. What the shape's section already
## says stays.
func _with_the_shape_apart(source: Dictionary) -> Dictionary:
	var sky: Dictionary = source.get("sky", {})
	var moved: Dictionary = {}
	var kept: Dictionary = {}
	for key: Variant in sky:
		if key is String and _ONCE_OF_THE_SKY.has(key):
			moved[key] = sky[key]
		else:
			kept[key] = sky[key]
	if moved.is_empty():
		return source
	var parts: Dictionary = source.duplicate()
	var shape: Dictionary = source.get(String(SKY_SHAPE), {})
	moved.merge(shape, true)
	parts["sky"] = kept
	parts[String(SKY_SHAPE)] = moved
	return parts
