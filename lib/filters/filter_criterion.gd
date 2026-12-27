class_name FilterCriterion
extends RefCounted
## One rule a list is filtered by: a value, and a rule that says whether an item fits it.
## A criterion of a kind of its own, as a fuzzy search, extends it and says so itself.
## ARC-21.

## What the items are compared with.
var value: Variant
## Says whether an item fits the value: func(item: Variant, value: Variant) -> bool.
var rule: Callable


func _init(for_value: Variant = null, by_rule: Callable = Callable()) -> void:
	value = for_value
	rule = by_rule


## Returns whether [param item] fits. Without a rule, every item does.
func matches_criterion(item: Variant) -> bool:
	if not rule.is_valid():
		return true
	var is_match: bool = rule.call(item, value)
	return is_match
