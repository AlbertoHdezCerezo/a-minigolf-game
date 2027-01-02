extends GdUnitTestSuite
## PackedFormat: a value becomes a short text with its version in front, and is read back, also by a
## later version; a text that is damaged, too large or of an unknown version is refused with a
## reason. ARC-43.

const Fixture := preload("res://tests/lib/serialization/test_packed_format_fixture.gd")

var _format := Fixture.new(2)


func test_a_value_is_read_as_it_was_written() -> void:
	assert_str(_format.parse(_format.to_text("hello")).value).is_equal("hello, by 2")


func test_a_text_of_an_earlier_version_is_read_as_that_version() -> void:
	var earlier: String = Fixture.new(1).to_text("hello")

	assert_str(_format.parse(earlier).value).is_equal("hello, by 1")


func test_what_repeats_is_packed() -> void:
	assert_int(_format.to_text("hello ".repeat(1000)).length()).is_less(200)


func test_what_it_cannot_read_again_gives_no_text() -> void:
	assert_str(_format.to_text(3)).is_empty()
	assert_str(_format.to_text("a".repeat(PackedFormat.MAX_SIZE))).is_empty()


func test_a_wrong_text_is_refused_with_a_reason(
	text: String,
	_test_parameters := [
		[""],
		["."],
		["hello"],
		["1."],
		["1.é"],
		["1.a*b="],
		["1.aGVsbG8="],
		[Fixture.new(3).to_text("hello")],
		["0" + Fixture.new(1).to_text("hello")],
		["-" + Fixture.new(1).to_text("hello")],
		["99999999999999999999" + Fixture.new(1).to_text("hello")],
		[Fixture.new(1).to_text("hello") + ".hello"],
	]
) -> void:
	_assert_is_refused(_format.parse(text))


func test_a_text_cut_or_changed_on_its_way_is_refused() -> void:
	var text: String = _format.to_text("one, two, three, four, five")

	# Four letters are three bytes, so it is still base64.
	_assert_is_refused(_format.parse(text.left(-4)))
	_assert_is_refused(_format.parse(text.left(14)))
	_assert_is_refused(_format.parse(text.left(12) + "AAAA" + text.substr(16)))


func test_a_text_too_long_is_refused() -> void:
	_assert_is_refused(_format.parse("1." + "A".repeat(PackedFormat.MAX_SIZE)))


func test_a_text_that_unpacks_to_too_much_is_refused() -> void:
	var writer := ByteWriter.new()
	writer.text("a".repeat(PackedFormat.MAX_SIZE))

	_assert_is_refused(_format.parse(_packed(writer.bytes)))


func test_a_text_that_holds_more_than_its_value_is_refused() -> void:
	var writer := ByteWriter.new()
	writer.text("hello")
	writer.whole(1)

	_assert_is_refused(_format.parse(_packed(writer.bytes)))


## Godot has a way to unpack that never returns when bytes follow the packed ones.
func test_bytes_after_the_packed_ones_change_nothing() -> void:
	var writer := ByteWriter.new()
	writer.text("hello")

	var text: String = _packed(writer.bytes, PackedByteArray([1, 2, 3]))

	assert_str(_format.parse(text).value).is_equal("hello, by 1")


func _assert_is_refused(parsed: Parsed) -> void:
	assert_that(parsed.value).is_null()
	assert_str(parsed.error).is_not_empty()


func _packed(bytes: PackedByteArray, after := PackedByteArray()) -> String:
	return "1." + Marshalls.raw_to_base64(bytes.compress(FileAccess.COMPRESSION_DEFLATE) + after)
