class_name PackedFormat
extends TextFormat
## A format whose text is as short as it can be, to be sent: the version, a dot, and bytes packed
## with Deflate and written as base64. A kind of data extends this and overrides [method _write] and
## [method _read]. The text may come from anywhere: one that is damaged, too large or of an unknown
## version is refused with a reason. Godot also prints an error of its own for a damaged one.
## ARC-43.
##
## [codeblock]
## 1.eNpjY2Bg…
## [/codeblock]

## The longest text, and the most bytes it may unpack to.
const MAX_SIZE: int = 1 << 17

const _DOT: String = "."
## The most digits of a version.
const _MAX_VERSION_LENGTH: int = 4

var _version: int


## A format that writes [param version], and reads it and every one before it, from 1 on.
func _init(version: int) -> void:
	_version = version


func _parse(text: String) -> Parsed:
	if text.length() > MAX_SIZE:
		return Parsed.refused("It is longer than %d letters." % MAX_SIZE)
	var version: int = _version_of(text)
	if version < 1 or version > _version:
		return Parsed.refused("Only versions 1 to %d are understood." % _version)
	var bytes: PackedByteArray = _unpacked(text.substr(text.find(_DOT) + 1))
	if bytes.is_empty():
		return Parsed.refused("It is damaged, or unpacks to more than %d bytes." % MAX_SIZE)
	var reader := ByteReader.new(bytes)
	var parsed: Parsed = _read(reader, version)
	if not reader.fault.is_empty():
		return Parsed.refused(reader.fault)
	if not reader.is_at_end():
		return Parsed.refused("It holds more than it should.")
	return parsed


## What could not be read again gives an empty text.
func _to_text(value: Variant) -> String:
	var writer := ByteWriter.new()
	_write(value, writer)
	if writer.bytes.is_empty() or writer.bytes.size() > MAX_SIZE:
		return ""
	var packed: PackedByteArray = writer.bytes.compress(FileAccess.COMPRESSION_DEFLATE)
	var text: String = str(_version) + _DOT + Marshalls.raw_to_base64(packed)
	return text if _parse(text).value != null else ""


## Writes [param _value], or nothing when it is not this format's kind of data.
func _write(_value: Variant, _writer: ByteWriter) -> void:
	pass


## Reads what [method _write] of [param _read_version] wrote. The faults of the reader are looked at
## afterwards.
func _read(_reader: ByteReader, _read_version: int) -> Parsed:
	return Parsed.refused("This format reads nothing.")


## Returns the bytes packed in [param base64], or none when it is damaged or they are too many.
func _unpacked(base64: String) -> PackedByteArray:
	var packed: PackedByteArray = Marshalls.base64_to_raw(base64)
	if packed.is_empty():
		return packed
	# Never decompress_dynamic(): in Godot 4.8 it does not return when bytes follow the packed ones.
	return packed.decompress(MAX_SIZE, FileAccess.COMPRESSION_DEFLATE)


## Returns the version in front of [param text], or 0 when there is none.
func _version_of(text: String) -> int:
	var length: int = text.find(_DOT)
	if length < 1 or length > _MAX_VERSION_LENGTH:
		return 0
	var digits: String = text.left(length)
	return digits.to_int() if digits == str(digits.to_int()) else 0
