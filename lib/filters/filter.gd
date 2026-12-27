class_name Filter
extends RefCounted
## Filters a list by a list of criteria: an item stays when every criterion lets it
## through. It knows nothing of what the items are. ARC-21.


## Returns the items of [param items] that fit every one of [param criteria], in their
## order. With no criteria, all of them.
static func filter(items: Array, criteria: Array[FilterCriterion]) -> Array:
	return items.filter(
		func(item: Variant) -> bool:
			return criteria.all(
				func(criterion: FilterCriterion) -> bool: return criterion.matches_criterion(item)
			)
	)
