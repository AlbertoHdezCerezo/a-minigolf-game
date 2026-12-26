class_name JsonFormat
extends TextFormat
## A format whose text is one JSON object. It refuses a text that is not JSON, or not an
## object, and hands the object to [method _read], which a kind of data overrides to check
## every field.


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
