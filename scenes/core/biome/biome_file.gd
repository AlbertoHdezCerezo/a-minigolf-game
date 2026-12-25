class_name BiomeFile
extends RefCounted
## A biome as one JSON file a person or an agent can read and write by hand: a name and one
## section per part of the biome (palette, sky, ambient, depth, fog), each holding the
## settings of that part's config under their own names. A colour is "#RRGGBB", a number is a
## number. A setting left out keeps its default, so a file can hold only what it changes.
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

const VERSION: int = 1
const MAX_NAME_LENGTH: int = 64
## The longest text read as a biome file: a real one is a tenth of it.
const MAX_LENGTH: int = 16384
## The largest file opened as a biome file: no character of one takes more than four bytes.
const MAX_BYTES: int = MAX_LENGTH * 4
## The parts of a biome, in the order they are written.
const SECTIONS: Array[StringName] = [&"palette", &"sky", &"ambient", &"depth", &"fog"]

const _KEYS: Array[String] = ["version", "name"]
const _TOO_LONG: String = "A biome file is at most %d characters long." % MAX_LENGTH
const _COLOR_PATTERN: String = "^#[0-9A-Fa-f]{6}\\z"

static var _color_format: RegEx = RegEx.create_from_string(_COLOR_PATTERN)

## The biome read, or null when the file was refused.
var biome: BiomeConfig
## Why the file was refused, or empty.
var error: String


## Reads the biome in the file at [param path].
static func read(path: String) -> BiomeFile:
	if not FileAccess.file_exists(path):
		return _refused("There is no biome file at %s." % path)
	if is_too_large(path):
		return _refused(_TOO_LONG)
	return parse(FileAccess.get_file_as_string(path))


## Whether the file at [param path] is larger than any biome file, told without reading it.
static func is_too_large(path: String) -> bool:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	return file != null and file.get_length() > MAX_BYTES


## Reads the biome in [param text].
static func parse(text: String) -> BiomeFile:
	if text.length() > MAX_LENGTH:
		return _refused(_TOO_LONG)
	var json := JSON.new()
	if json.parse(text) != OK:
		return _refused("Line %d: %s." % [json.get_error_line() + 1, json.get_error_message()])
	if json.data is not Dictionary:
		return _refused("A biome file is one JSON object.")
	var source: Dictionary = json.data
	var file := BiomeFile.new()
	file.error = file._read(source)
	if not file.error.is_empty():
		file.biome = null
	return file


## The text of the file that holds [param config]: every setting of every part.
static func to_text(config: BiomeConfig) -> String:
	var data: Dictionary = {"version": VERSION, "name": config.resource_name}
	for section: StringName in SECTIONS:
		var part: EditableConfig = config.get(section)
		if part == null:
			part = _new_part(section)
		var values: Dictionary = {}
		for setting: Dictionary in _settings_of(part):
			var name: String = setting["name"]
			var value: Variant = part.get(name)
			if value is Color:
				var color: Color = value
				values[name] = "#" + color.to_html(false).to_upper()
			else:
				values[name] = value
		data[String(section)] = values
	return JSON.stringify(data, "  ", false) + "\n"


## Writes [param config] to the file at [param path], through a file beside it, so a save
## that fails leaves the old file as it was. A biome that could not be read back (a value
## out of its range, a name too long) is not saved: ERR_INVALID_DATA.
static func write(config: BiomeConfig, path: String) -> Error:
	var text: String = to_text(config)
	if parse(text).biome == null:
		return ERR_INVALID_DATA
	var error: Error = DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if error != OK:
		return error
	var draft: String = path + ".tmp"
	var file: FileAccess = FileAccess.open(draft, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(text)
	error = file.get_error()
	file.close()
	if error != OK:
		return error
	return DirAccess.rename_absolute(draft, path)


static func _refused(reason: String) -> BiomeFile:
	var file := BiomeFile.new()
	file.error = reason
	return file


static func _new_part(section: StringName) -> EditableConfig:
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


func _read(source: Dictionary) -> String:
	for key: Variant in source:
		if key is not String or not (_KEYS.has(key) or SECTIONS.has(StringName(str(key)))):
			return 'A biome file has no "%s".' % key
	if not _is_version(source.get("version")):
		return "version is %d." % VERSION
	var name: Variant = source.get("name", "")
	if name is not String or str(name).length() > MAX_NAME_LENGTH:
		return "name is a text of at most %d characters." % MAX_NAME_LENGTH
	biome = BiomeConfig.new()
	biome.resource_name = name
	for section: StringName in SECTIONS:
		var part: EditableConfig = _new_part(section)
		var values: Variant = source.get(String(section), {})
		if values is not Dictionary:
			return "%s is an object." % section
		var part_values: Dictionary = values
		var reason: String = _read_part(part, part_values)
		if not reason.is_empty():
			return "%s: %s" % [section, reason]
		biome.set(section, part)
	return ""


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
		if value is not String or _color_format.search(str(value)) == null:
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
