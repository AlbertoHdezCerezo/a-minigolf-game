class_name ConfigValues
extends RefCounted
## The settings of a config as the plain values a JSON file holds, and back: a colour is
## "#RRGGBB", a number is a number and the name of a file is a [StorageId]. Reading checks every
## value and guesses nothing: a setting the config does not have, a colour that is not a colour
## and a number outside its setting's range are each refused with a reason.

const _COLOR_PATTERN: String = "^#[0-9A-Fa-f]{6}\\z"

static var _color_format: RegEx = RegEx.create_from_string(_COLOR_PATTERN)


## The settings of [param part], without the groups they are listed under.
static func settings_of(part: EditableConfig) -> Array[Dictionary]:
	var settings: Array[Dictionary] = []
	for property: Dictionary in part.get_editable_properties():
		var usage: int = property["usage"]
		if usage & (PROPERTY_USAGE_GROUP | PROPERTY_USAGE_SUBGROUP) == 0:
			settings.append(property)
	return settings


## Returns [param color] as it is written in a file: "#RRGGBB".
static func color_text(color: Color) -> String:
	return "#" + color.to_html(false).to_upper()


## Whether [param value] is a colour as it is written in a file.
static func is_color_text(value: Variant) -> bool:
	return value is String and _color_format.search(str(value)) != null


## Every setting of [param part] as a plain value, under its own name.
static func of(part: EditableConfig) -> Dictionary:
	var values: Dictionary = {}
	for setting: Dictionary in settings_of(part):
		var name: String = setting["name"]
		var value: Variant = part.get(name)
		if value is Color:
			var color: Color = value
			values[name] = color_text(color)
		elif value is StringName:
			values[name] = str(value)
		else:
			values[name] = value
	return values


## Sets the settings of [param part] that [param values] holds; one left out keeps its
## value. Returns why the values were refused, or an empty text. A key in [param skipped]
## is somebody else's to read.
static func read_into(
	part: EditableConfig, values: Dictionary, skipped: PackedStringArray = []
) -> String:
	var known: Array[String] = []
	for setting: Dictionary in settings_of(part):
		var name: String = setting["name"]
		known.append(name)
		if not values.has(name):
			continue
		var reason: String = _read_setting(part, setting, values[name])
		if not reason.is_empty():
			return "%s %s" % [name, reason]
	for key: Variant in values:
		if key is not String or not (known.has(key) or skipped.has(str(key))):
			return 'there is no setting "%s".' % key
	return ""


static func _read_setting(part: EditableConfig, setting: Dictionary, value: Variant) -> String:
	var type: int = setting["type"]
	match type:
		TYPE_COLOR, TYPE_STRING_NAME:
			return _read_text(part, setting, value)
		TYPE_FLOAT, TYPE_INT:
			if value is not float:
				return "is a number."
			var number: float = value
			return _read_number(part, setting, number)
		_:
			return "cannot be kept in a file."


static func _read_text(part: EditableConfig, setting: Dictionary, value: Variant) -> String:
	var name: String = setting["name"]
	if setting["type"] == TYPE_COLOR:
		if not is_color_text(value):
			return 'is a colour like "#FBD3C9".'
		part.set(name, Color.html(str(value)))
		return ""
	if value is not String or not StorageId.is_valid(str(value)):
		return 'is a name of lower-case letters, digits and "_".'
	part.set(name, StringName(str(value)))
	return ""


static func _read_number(part: EditableConfig, setting: Dictionary, number: float) -> String:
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
