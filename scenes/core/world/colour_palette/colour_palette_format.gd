class_name ColourPaletteFormat
extends JsonFormat
## The format of a palette file: one JSON text a person can read and write by hand, with a
## name and the colours of a biome under the biome's own sections and names, each as
## "#RRGGBB". A colour left out is not held, so a file can hold only some.
##
## [codeblock]
## {
##   "version": 1,
##   "name": "Dusk",
##   "palette": { "flag_color": "#FFC93D" },
##   "sky": { "top_color": "#3A3647" }
## }
## [/codeblock]
##
## A file that is not a palette is refused whole, with a reason: an unknown section, a
## setting that is not a colour of a biome, a number, a colour that is not a colour.
## It knows nothing of the disk: [ColourPaletteStore] loads and saves. EDIT-13.

const VERSION: int = 1
const MAX_NAME_LENGTH: int = 64
const _KEYS: Array[String] = ["version", "name"]


static func _is_version(value: Variant) -> bool:
	if value is not float:
		return false
	var number: float = value
	return is_equal_approx(number, VERSION)


## The text of the file that holds a palette: the colours it holds, by section.
func _to_text(value: Variant) -> String:
	if value is not ColourPalette:
		return ""
	var palette: ColourPalette = value
	var data: Dictionary = {"version": VERSION, "name": palette.resource_name}
	for key: StringName in ColourPalette.keys():
		if not palette.colours.has(key):
			continue
		var section: String = ColourPalette.section_of(key)
		if not data.has(section):
			data[section] = {}
		var values: Dictionary = data[section]
		values[String(ColourPalette.setting_of(key))] = BiomeFormat.color_text(palette.colours[key])
	return JSON.stringify(data, "  ", false) + "\n"


func _read(source: Dictionary) -> Parsed:
	for key: Variant in source:
		var is_known: bool = (
			key is String and (_KEYS.has(key) or BiomeFormat.SECTIONS.has(StringName(str(key))))
		)
		if not is_known:
			return Parsed.refused('A palette file has no "%s".' % key)
	if not _is_version(source.get("version")):
		return Parsed.refused("version is %d." % VERSION)
	var name: Variant = source.get("name", "")
	if name is not String or str(name).length() > MAX_NAME_LENGTH:
		return Parsed.refused("name is a text of at most %d characters." % MAX_NAME_LENGTH)
	var palette := ColourPalette.new()
	palette.resource_name = name
	for section: StringName in BiomeFormat.SECTIONS:
		var values: Variant = source.get(String(section), {})
		if values is not Dictionary:
			return Parsed.refused("%s is an object." % section)
		var colours: Dictionary = values
		var reason: String = _read_section(palette, section, colours)
		if not reason.is_empty():
			return Parsed.refused("%s: %s" % [section, reason])
	return Parsed.of(palette)


## Reads the colours of one section into [param palette]. Returns why it cannot, or nothing.
func _read_section(palette: ColourPalette, section: StringName, values: Dictionary) -> String:
	for name: Variant in values:
		var key: StringName = ColourPalette.key_of(section, str(name))
		if name is not String or key not in ColourPalette.keys():
			return 'there is no colour "%s".' % name
		if not BiomeFormat.is_color_text(values[name]):
			return '%s is a colour like "#FBD3C9".' % name
		palette.colours[key] = Color.html(str(values[name]))
	return ""
