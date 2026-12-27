extends GdUnitTestSuite
## FuzzySearchCriterion: it finds words typed loosely in a property of the items: letters
## in order, whatever their case, with one wrong letter forgiven. ARC-21.


class Named:
	extends RefCounted
	var title: String = ""

	func _init(with_title: String) -> void:
		title = with_title


func _matches(words: String, title: String) -> bool:
	return FuzzySearchCriterion.new(words, &"title").matches_criterion(Named.new(title))


func test_with_no_words_every_item_matches() -> void:
	assert_bool(_matches("", "Ramp")).is_true()
	assert_bool(_matches("  ", "Ramp")).is_true()


func test_words_held_by_the_property_match_whatever_their_case() -> void:
	assert_bool(_matches(" RAMP ", "Steep ramp")).is_true()


func test_letters_in_order_match_with_others_between_them() -> void:
	assert_bool(_matches("stp", "Steep ramp")).is_true()


func test_letters_out_of_order_do_not_match() -> void:
	assert_bool(_matches("pmar", "Ramp")).is_false()


func test_one_wrong_letter_is_forgiven() -> void:
	assert_bool(_matches("ranp", "Ramp")).is_true()
	assert_bool(_matches("rammp", "Ramp")).is_true()


func test_a_wrong_first_letter_is_not_forgiven() -> void:
	assert_bool(_matches("gate", "Ramp, 1 step")).is_false()


func test_two_wrong_letters_are_not() -> void:
	assert_bool(_matches("rqnp", "Ramp")).is_false()


func test_a_wrong_letter_is_not_forgiven_in_words_too_short() -> void:
	assert_bool(_matches("rq", "Ramp")).is_false()


func test_an_item_without_the_property_does_not_match_and_says_so() -> void:
	var criterion := FuzzySearchCriterion.new("ramp", &"label")

	await (
		assert_error(func() -> void: criterion.matches_criterion(Named.new("Ramp")))
		. is_push_error("FuzzySearchCriterion: the item has no property 'label'.")
	)
