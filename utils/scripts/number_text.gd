class_name NumberText
extends RefCounted
## Writes a whole number with its thousands apart, so a large one is read at a glance.

const _GROUP: int = 3
const _SEPARATOR: String = ","


## Returns [param number] with a comma between its thousands, such as 2,620.
static func of(number: int) -> String:
	var digits: String = str(absi(number))
	for place: int in range(digits.length() - _GROUP, 0, -_GROUP):
		digits = digits.insert(place, _SEPARATOR)
	return "-" + digits if number < 0 else digits
