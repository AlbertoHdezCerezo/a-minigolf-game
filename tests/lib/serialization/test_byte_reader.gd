extends GdUnitTestSuite
## ByteWriter and ByteReader: what one writes the other reads back, in few bytes; bytes that end too
## soon, or hold what was not asked for, are a fault with a reason and nothing worse. ARC-43.

const FAR: int = 1 << 50


func test_whole_numbers_are_read_as_they_were_written() -> void:
	var numbers: Array[int] = [0, 1, -1, 63, 64, -64, -65, 300, -300, FAR, -FAR]
	var writer := ByteWriter.new()
	for number: int in numbers:
		writer.whole(number)

	var reader := ByteReader.new(writer.bytes)

	for number: int in numbers:
		assert_int(reader.whole(-FAR, FAR)).is_equal(number)
	assert_bool(reader.is_at_end()).is_true()
	assert_str(reader.fault).is_empty()


func test_a_small_number_takes_one_byte() -> void:
	var writer := ByteWriter.new()

	writer.whole(63)
	writer.whole(-64)

	assert_int(writer.bytes.size()).is_equal(2)


func test_texts_are_read_as_they_were_written() -> void:
	var writer := ByteWriter.new()
	writer.text("año")
	writer.text("")
	writer.text("b")

	var reader := ByteReader.new(writer.bytes)

	assert_str(reader.text(10)).is_equal("año")
	assert_str(reader.text(10)).is_empty()
	assert_str(reader.text(10)).is_equal("b")
	assert_bool(reader.is_at_end()).is_true()


func test_a_series_is_read_as_it_was_written() -> void:
	var numbers := PackedInt64Array([1000, 1010, 1021, 1021, -4000, 0])
	var writer := ByteWriter.new()
	writer.series(numbers)

	var read: PackedInt64Array = ByteReader.new(writer.bytes).series(numbers.size(), -4000, 1021)

	assert_array(read).is_equal(numbers)


func test_numbers_that_change_steadily_take_a_byte_each() -> void:
	var writer := ByteWriter.new()

	writer.series(PackedInt64Array(range(0, 5000, 50)))

	assert_int(writer.bytes.size()).is_equal(100)


func test_what_was_not_asked_for_is_a_fault(
	written: int, least: int, most: int, _test_parameters := [[5, 0, 4], [-1, 0, 4], [FAR, 0, 4]]
) -> void:
	var writer := ByteWriter.new()
	writer.whole(written)
	var reader := ByteReader.new(writer.bytes)

	assert_int(reader.whole(least, most)).is_zero()
	assert_str(reader.fault).is_not_empty()


func test_a_series_out_of_its_range_is_a_fault() -> void:
	var writer := ByteWriter.new()
	writer.series(PackedInt64Array([1, 2, 9]))
	var reader := ByteReader.new(writer.bytes)

	assert_array(reader.series(3, 0, 8)).is_empty()
	assert_str(reader.fault).is_not_empty()


func test_a_count_of_more_than_what_is_left_is_a_fault() -> void:
	var writer := ByteWriter.new()
	writer.whole(1000)
	var reader := ByteReader.new(writer.bytes)

	assert_int(reader.count(1000)).is_zero()
	assert_str(reader.fault).is_not_empty()


func test_bytes_that_are_no_number_are_a_fault(
	bytes: PackedByteArray,
	_test_parameters := [
		[PackedByteArray()],
		[PackedByteArray([200])],
		[PackedByteArray([255, 255, 255, 255, 255, 255, 255, 255, 255, 255, 1])],
	]
) -> void:
	var reader := ByteReader.new(bytes)

	assert_int(reader.whole(-FAR, FAR)).is_zero()
	assert_str(reader.fault).is_not_empty()


func test_after_a_fault_there_is_nothing_more_and_the_first_reason_stays() -> void:
	var writer := ByteWriter.new()
	writer.whole(9)
	writer.whole(1)
	writer.text("abc")
	var reader := ByteReader.new(writer.bytes)
	reader.whole(0, 4)
	var reason: String = reader.fault

	assert_int(reader.whole(0, 4)).is_zero()
	assert_str(reader.text(10)).is_empty()
	assert_array(reader.series(2, 0, 4)).is_empty()
	assert_str(reader.fault).is_equal(reason)
