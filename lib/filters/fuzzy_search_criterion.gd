class_name FuzzySearchCriterion
extends FilterCriterion
## Lets through the items one of whose properties holds the words searched for, typed
## loosely: their letters are in the property in order, whatever is between them and
## whatever their case, and one of them, never the first, may be wrong once there are
## enough. Its value is the words. With no words, every item fits. ARC-21.

## How many letters the words need before one of them may be wrong: fewer would fit
## nearly anything.
const FORGIVING_LENGTH: int = 3

## The property of the items that is searched, which holds text.
var property: StringName


func _init(words: String = "", in_property: StringName = &"") -> void:
	super(words)
	property = in_property


func matches_criterion(item: Variant) -> bool:
	if item is not Object:
		push_error("FuzzySearchCriterion: the item is not an object.")
		return false
	var holder: Object = item
	if property not in holder:
		push_error("FuzzySearchCriterion: the item has no property '%s'." % property)
		return false
	return _is_found(str(value), str(holder.get(property)))


## Returns whether the letters of [param words] are in [param text] in order, forgiving
## one wrong letter after the first: without its first letter a word fits far too much.
static func _is_found(words: String, text: String) -> bool:
	var letters: String = words.strip_edges().to_lower()
	var searched: String = text.to_lower()
	if _is_in_order(letters, searched):
		return true
	if letters.length() < FORGIVING_LENGTH:
		return false
	for index: int in range(1, letters.length()):
		if _is_in_order(letters.erase(index), searched):
			return true
	return false


static func _is_in_order(letters: String, text: String) -> bool:
	var from: int = 0
	for letter: String in letters:
		var at: int = text.find(letter, from)
		if at < 0:
			return false
		from = at + 1
	return true
