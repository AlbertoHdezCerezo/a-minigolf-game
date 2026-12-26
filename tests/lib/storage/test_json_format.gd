extends GdUnitTestSuite
## JsonFormat: a text that is one JSON object reaches the format; one that is not JSON, or not
## an object, is refused with the reason and the line.


## A format for the test: reads the object's "word".
class Word:
	extends JsonFormat

	func _read(source: Dictionary) -> Parsed:
		return Parsed.of(source.get("word"))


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
