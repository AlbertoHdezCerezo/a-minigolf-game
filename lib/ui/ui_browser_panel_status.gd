class_name UiBrowserPanelStatus
extends UiPanelStatus
## What a browser panel shows: the item picked, the items starred, the words searched for
## and the filter the items are kept to. Whoever holds the panel holds it, reads it and
## saves it; the panel writes to it only what the person does. Every change is announced.
## ARC-21.

## Every item, in place of a filter.
const NO_FILTER: StringName = &""

## The id of the picked item, or none.
@export var picked_id: StringName = &"":
	set(value):
		picked_id = value
		emit_changed()
## The ids of the starred items. Change them with set_starred, which announces it.
@export var starred_ids: Array[StringName] = []:
	set(value):
		starred_ids = value
		emit_changed()
## The words searched for, as they were typed.
@export var search_input: String = "":
	set(value):
		search_input = value
		emit_changed()
## The tag of the filter whose items show, or NO_FILTER.
@export var filter_tag: StringName = NO_FILTER:
	set(value):
		filter_tag = value
		emit_changed()


## Stars the item called [param id], or takes its star away.
func set_starred(id: StringName, is_starred: bool) -> void:
	if is_starred == (id in starred_ids):
		return
	if is_starred:
		starred_ids.append(id)
	else:
		starred_ids.erase(id)
	emit_changed()
