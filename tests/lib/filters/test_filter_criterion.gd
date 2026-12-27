extends GdUnitTestSuite
## FilterCriterion: its rule says whether an item fits its value. ARC-21.


func _is_same(item: String, value: String) -> bool:
	return item == value


func test_an_item_its_rule_accepts_matches() -> void:
	var criterion := FilterCriterion.new("ramp", _is_same)

	assert_bool(criterion.matches_criterion("ramp")).is_true()


func test_an_item_its_rule_refuses_does_not_match() -> void:
	var criterion := FilterCriterion.new("ramp", _is_same)

	assert_bool(criterion.matches_criterion("floor")).is_false()


func test_its_rule_is_given_the_value_it_has_now() -> void:
	var criterion := FilterCriterion.new("ramp", _is_same)

	criterion.value = "floor"

	assert_bool(criterion.matches_criterion("floor")).is_true()


func test_with_no_rule_every_item_matches() -> void:
	assert_bool(FilterCriterion.new("ramp").matches_criterion("floor")).is_true()
