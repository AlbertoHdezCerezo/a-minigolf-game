extends PackedFormat
## A format of plain texts, to test what every packed format does.

const MAX_LENGTH: int = PackedFormat.MAX_SIZE * 2


func _write(value: Variant, writer: ByteWriter) -> void:
	if value is String:
		writer.text(str(value))


func _read(reader: ByteReader, read_version: int) -> Parsed:
	return Parsed.of("%s, by %d" % [reader.text(MAX_LENGTH), read_version])
