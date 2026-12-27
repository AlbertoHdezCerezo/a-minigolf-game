class_name BiomeFormat
extends JsonFormat
## The format of a biome file: one JSON text a person or an agent can read and write by hand,
## with a name and one section per part of the biome (palette, sky, ambient, depth, fog),
## each holding the settings of that part's config under their own names. A colour is
## "#RRGGBB", a number is a number. A setting left out keeps its default, so a file can hold
## only what it changes.
##
## [codeblock]
## {
##   "version": 1,
##   "name": "Rose terrace",
##   "palette": { "ground_top_color": "#FBD3C9", "flag_color": "#FFC93D" },
##   "sky": { "top_color": "#BFE3DC", "center_color": "#E9F4E6" },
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
const SECTIONS: Array[StringName] = [&"palette", &"sky", &"ambient", &"depth", &"fog"]

const _KEYS: Array[String] = ["version", "name"]
const _COLOR_PATTERN: String = "^#[0-9A-Fa-f]{6}\\z"

static var _color_format: RegEx = RegEx.create_from_string(_COLOR_PATTERN)


## The text of the file that holds a biome: every setting of every part.
func _to_text(value: Variant) -> String:
	if value is not BiomeConfig:
		return ""
	var config: BiomeConfig = value
	var data: Dictionary = {"version": VERSION, "name": config.resource_name}
	for section: StringName in SECTIONS:
		var part: EditableConfig = config.get(section)
		if part == null:
			part = new_part(section)
		var values: Dictionary = {}
		for setting: Dictionary in _settings_of(part):
			var name: String = setting["name"]
			var setting_value: Variant = part.get(name)
			if setting_value is Color:
				var color: Color = setting_value
				values[name] = color_text(color)
			else:
				values[name] = setting_value
		data[String(section)] = values
	return JSON.stringify(data, "  ", false) + "\n"


## Returns a new part of a biome for [param section], with its defaults.
static func new_part(section: StringName) -> EditableConfig:
	match section:
		&"palette":
			return PaletteConfig.new()
		&"sky":
			return SkyConfig.new()
		&"ambient":
			return AmbientConfig.new()
		&"depth":
			return DepthConfig.new()
		_:
			return FogConfig.new()


## Returns [param color] as it is written in a file: "#RRGGBB".
static func color_text(color: Color) -> String:
	return "#" + color.to_html(false).to_upper()


## Whether [param value] is a colour as it is written in a file.
static func is_color_text(value: Variant) -> bool:
	return value is String and _color_format.search(str(value)) != null


static func _is_version(value: Variant) -> bool:
	if value is not float:
		return false
	var number: float = value
	return is_equal_approx(number, VERSION)


## The settings of [param part], without the groups they are listed under.
static func _settings_of(part: EditableConfig) -> Array[Dictionary]:
	var settings: Array[Dictionary] = []
	for property: Dictionary in part.get_editable_properties():
		var usage: int = property["usage"]
		if usage & (PROPERTY_USAGE_GROUP | PROPERTY_USAGE_SUBGROUP) == 0:
			settings.append(property)
	return settings


func _read(source: Dictionary) -> Parsed:
	for key: Variant in source:
		if key is not String or not (_KEYS.has(key) or SECTIONS.has(StringName(str(key)))):
			return Parsed.refused('A biome file has no "%s".' % key)
	if not _is_version(source.get("version")):
		return Parsed.refused("version is %d." % VERSION)
	var name: Variant = source.get("name", "")
	if name is not String or str(name).length() > MAX_NAME_LENGTH:
		return Parsed.refused("name is a text of at most %d characters." % MAX_NAME_LENGTH)
	var biome := BiomeConfig.new()
	biome.resource_name = name
	for section: StringName in SECTIONS:
		var part: EditableConfig = new_part(section)
		var values: Variant = source.get(String(section), {})
		if values is not Dictionary:
			return Parsed.refused("%s is an object." % section)
		var part_values: Dictionary = values
		var reason: String = _read_part(part, part_values)
		if not reason.is_empty():
			return Parsed.refused("%s: %s" % [section, reason])
		biome.set(section, part)
	return Parsed.of(biome)


func _read_part(part: EditableConfig, values: Dictionary) -> String:
	var settings: Array[Dictionary] = _settings_of(part)
	var known: Array[String] = []
	for setting: Dictionary in settings:
		var name: String = setting["name"]
		known.append(name)
		if not values.has(name):
			continue
		var reason: String = _read_setting(part, setting, values[name])
		if not reason.is_empty():
			return "%s %s" % [name, reason]
	for key: Variant in values:
		if key is not String or not known.has(key):
			return 'there is no setting "%s".' % key
	return ""


func _read_setting(part: EditableConfig, setting: Dictionary, value: Variant) -> String:
	var name: String = setting["name"]
	var type: int = setting["type"]
	if type == TYPE_COLOR:
		if not is_color_text(value):
			return 'is a colour like "#FBD3C9".'
		part.set(name, Color.html(str(value)))
		return ""
	if type != TYPE_FLOAT and type != TYPE_INT:
		return "cannot be kept in a biome file."
	if value is not float:
		return "is a number."
	var number: float = value
	return _read_number(part, setting, number)


func _read_number(part: EditableConfig, setting: Dictionary, number: float) -> String:
	var name: String = setting["name"]
	var type: int = setting["type"]
	var hint: int = setting["hint"]
	var hint_text: String = setting["hint_string"]
	var limits: PackedStringArray = hint_text.split(",")
	if hint == PROPERTY_HINT_RANGE and limits.size() >= 2:
		if number < limits[0].to_float() or number > limits[1].to_float():
			return "is between %s and %s." % [limits[0], limits[1]]
	if type == TYPE_INT:
		if not is_equal_approx(number, roundf(number)):
			return "is a whole number."
		part.set(name, roundi(number))
	else:
		part.set(name, number)
	return ""
