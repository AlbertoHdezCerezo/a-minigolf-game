class_name LevelEditorTilesPanelStatus
extends UiPanelStatus
## What the tiles panel of the level editor shows: the tile picked, the tiles starred,
## the words searched for and the category the tiles are kept to. Whoever holds the panel
## holds it, reads it and saves it; the panel writes to it only what the person does.
## Every change is announced. EDIT-08, ARC-21.

## Every category, in place of one.
const EVERY_CATEGORY: int = -1

## The id of the picked tile, or none.
@export var picked_tile_id: StringName = &"":
	set(value):
		picked_tile_id = value
		emit_changed()
## The ids of the starred tiles. Change them with set_starred, which announces it.
@export var starred_tile_ids: Array[StringName] = []:
	set(value):
		starred_tile_ids = value
		emit_changed()
## The words searched for, as they were typed.
@export var fuzzy_search_input: String = "":
	set(value):
		fuzzy_search_input = value
		emit_changed()
## The category whose tiles show: a CourseTile.Kind, or EVERY_CATEGORY.
@export var filtered_tile_category: int = EVERY_CATEGORY:
	set(value):
		filtered_tile_category = value
		emit_changed()


## Stars the tile called [param id], or takes its star away.
func set_starred(id: StringName, is_starred: bool) -> void:
	if is_starred == (id in starred_tile_ids):
		return
	if is_starred:
		starred_tile_ids.append(id)
	else:
		starred_tile_ids.erase(id)
	emit_changed()
