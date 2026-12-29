class_name JsonFormat
extends TextFormat
## A format whose text is one JSON object. It refuses a text that is not JSON, or not an
## object, and hands the object to [method _read], which a kind of data overrides to check
## every field with the help of [method _whole], [method _number], [method _is_number_within],
## [method _id_in] and [method _has_unknown_key].

## What _whole returns for a value that is not a whole number: further out than any limit.
const _NOT_WHOLE: int = -(1 << 30)
## Numbers further from 0 than this are not read as whole numbers.
const _LARGEST_WHOLE: float = 1000000.0


func _parse(text: String) -> Parsed:
	var json := JSON.new()
	if json.parse(text) != OK:
		# JSON counts lines from 0; people count them from 1.
		return Parsed.refused(
			"Not JSON, line %d: %s." % [json.get_error_line() + 1, json.get_error_message()]
		)
	if json.data is not Dictionary:
		return Parsed.refused("A file is one JSON object.")
	var source: Dictionary = json.data
	return _read(source)


func _read(_source: Dictionary) -> Parsed:
	return Parsed.refused("This format reads nothing.")


## Returns [param value] as a whole number, or [constant _NOT_WHOLE]. JSON has one kind of
## number: a whole one arrives as a float.
func _whole(value: Variant) -> int:
	if value is int:
		var whole: int = value
		return whole
	if value is float:
		var number: float = value
		# A number far out is refused before it is rounded: it would not fit a whole one.
		if absf(number) <= _LARGEST_WHOLE and number == roundf(number):
			return roundi(number)
	return _NOT_WHOLE


## Returns [param value] as a number, or 0 when it is not one: for a number that cannot be 0.
func _number(value: Variant) -> float:
	if value is int or value is float:
		var number: float = value
		return number
	return 0.0


## Whether [param value] is a number from [param least] to [param most].
func _is_number_within(value: Variant, least: float, most: float) -> bool:
	if value is not int and value is not float:
		return false
	var number: float = value
	return number >= least and number <= most


## Returns the [StorageId] under [param key], or an empty one when it is not an id.
func _id_in(source: Dictionary, key: String) -> StringName:
	var value: Variant = source.get(key)
	if value is not String:
		return &""
	var id: String = value
	return StringName(id) if StorageId.is_valid(id) else &""


## Whether [param source] has a key that is not one of [param known].
func _has_unknown_key(source: Dictionary, known: Array[String]) -> bool:
	for key: Variant in source:
		if key is not String or not known.has(key):
			return true
	return false
