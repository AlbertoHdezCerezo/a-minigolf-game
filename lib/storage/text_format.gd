class_name TextFormat
extends RefCounted
## How one kind of data is written as text and read back. It knows nothing of the disk: a
## [TextStore] loads and saves with it. A kind of data extends this (or [JsonFormat]) and
## overrides [method _parse] and [method _to_text].

## The longest name of anything kept in a file.
const MAX_NAME_LENGTH: int = 64


## Reads [param text]. The result holds the value, or the reason the text was refused.
func parse(text: String) -> Parsed:
	return _parse(text)


## Returns [param value] as text, or an empty text when it is not this format's kind of data.
func to_text(value: Variant) -> String:
	return _to_text(value)


func _parse(_text: String) -> Parsed:
	return Parsed.refused("This format reads nothing.")


func _to_text(_value: Variant) -> String:
	return ""
