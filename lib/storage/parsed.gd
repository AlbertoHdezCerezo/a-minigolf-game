class_name Parsed
extends RefCounted
## What reading a text gave: the value read, or the reason the text was refused. Never both.
##
## [codeblock]
## var parsed: Parsed = Note.store.load_from(path)
## if parsed.value == null:
##     push_error(parsed.error)
## [/codeblock]

## The value read, or null when the text was refused.
var value: Variant
## Why the text was refused; empty when it was not.
var error: String = ""


## Returns the result of a text read as [param read_value].
static func of(read_value: Variant) -> Parsed:
	var parsed := Parsed.new()
	parsed.value = read_value
	return parsed


## Returns the result of a text refused because of [param reason].
static func refused(reason: String) -> Parsed:
	var parsed := Parsed.new()
	parsed.error = reason
	return parsed
