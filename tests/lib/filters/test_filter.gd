extends GdUnitTestSuite
## Filter: it keeps the items every criterion lets through, in their order. ARC-21.

const NUMBERS: Array[int] = [1, 2, 3, 4, 5, 6]


func _is_above(item: int, least: int) -> bool:
	return item > least


func _is_even(item: int, _value: Variant) -> bool:
	return item % 2 == 0


func test_with_no_criteria_it_keeps_every_item() -> void:
	assert_array(Filter.filter(NUMBERS, [])).is_equal([1, 2, 3, 4, 5, 6])


func test_it_keeps_the_items_a_criterion_lets_through() -> void:
	var above_three := FilterCriterion.new(3, _is_above)

	assert_array(Filter.filter(NUMBERS, [above_three])).is_equal([4, 5, 6])


func test_an_item_stays_only_when_every_criterion_lets_it_through() -> void:
	var above_three := FilterCriterion.new(3, _is_above)
	var even := FilterCriterion.new(null, _is_even)

	assert_array(Filter.filter(NUMBERS, [above_three, even])).is_equal([4, 6])


func test_it_leaves_the_list_it_is_given_as_it_was() -> void:
	var numbers: Array[int] = [1, 2, 3]

	Filter.filter(numbers, [FilterCriterion.new(1, _is_above)])

	assert_array(numbers).is_equal([1, 2, 3])
