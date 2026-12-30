extends GdUnitTestSuite
## NumberText: a comma between the thousands, and none in a small number.


func test_it_keeps_the_thousands_apart(
	number: int,
	text: String,
	_test_parameters := [
		[0, "0"],
		[999, "999"],
		[1000, "1,000"],
		[21620, "21,620"],
		[1234567, "1,234,567"],
		[-1500, "-1,500"]
	]
) -> void:
	assert_str(NumberText.of(number)).is_equal(text)
