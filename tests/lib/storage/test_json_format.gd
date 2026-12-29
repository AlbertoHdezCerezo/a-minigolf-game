extends GdUnitTestSuite
## JsonFormat: a text that is one JSON object reaches the format; one that is not JSON, or not
## an object, is refused with the reason and the line. A format can tell a whole number, a
## number, an id and an unknown key.


## A format for the test: reads the object's "word".
class Word:
	extends JsonFormat

	func _read(source: Dictionary) -> Parsed:
		return Parsed.of(source.get("word"))


## A format for the test: reads the object's "count", a whole number, and nothing else.
class Count:
	extends JsonFormat

	func _read(source: Dictionary) -> Parsed:
		if _has_unknown_key(source, ["count"]):
			return Parsed.refused("unknown key")
		var count: int = _whole(source.get("count"))
		return Parsed.refused("not whole") if count == _NOT_WHOLE else Parsed.of(count)


## A format for the test: reads the object's "size", a number.
class Size:
	extends JsonFormat

	func _read(source: Dictionary) -> Parsed:
		return Parsed.of(_number(source.get("size")))


## A format for the test: reads the object's "id".
class Id:
	extends JsonFormat

	func _read(source: Dictionary) -> Parsed:
		return Parsed.of(_id_in(source, "id"))


func test_a_json_object_is_handed_to_the_format() -> void:
	assert_that(Word.new().parse('{ "word": "hello" }').value).is_equal("hello")


func test_a_text_that_is_not_json_is_refused_with_its_line() -> void:
	var parsed: Parsed = Word.new().parse('{\n"word": \n')

	assert_that(parsed.value).is_null()
	assert_str(parsed.error).contains("Not JSON, line 3")


func test_json_that_is_not_an_object_is_refused() -> void:
	var parsed: Parsed = Word.new().parse("[]")

	assert_that(parsed.value).is_null()
	assert_str(parsed.error).contains("one JSON object")


func test_a_whole_number_is_read_as_one() -> void:
	assert_that(Count.new().parse('{ "count": -3 }').value).is_equal(-3)


func test_what_is_not_a_whole_number_is_told_apart(
	value: String, _test_parameters := [["0.5"], ["3.000001"], ["1e300"], ['"3"'], ["null"]]
) -> void:
	assert_str(Count.new().parse('{ "count": %s }' % value).error).is_equal("not whole")


func test_an_unknown_key_is_told() -> void:
	assert_str(Count.new().parse('{ "count": 1, "size": 2 }').error).is_equal("unknown key")


func test_a_number_is_read_and_anything_else_is_0(
	value: String, number: float, _test_parameters := [["2.5", 2.5], ["3", 3.0], ['"3"', 0.0]]
) -> void:
	assert_float(Size.new().parse('{ "size": %s }' % value).value).is_equal(number)


func test_an_id_is_read_and_anything_else_is_empty(
	value: String, id: String, _test_parameters := [['"a_1"', "a_1"], ['"../a"', ""], ["3", ""]]
) -> void:
	assert_str(Id.new().parse('{ "id": %s }' % value).value).is_equal(id)
