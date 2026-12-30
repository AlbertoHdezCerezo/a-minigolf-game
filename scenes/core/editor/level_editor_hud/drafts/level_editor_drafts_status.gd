class_name LevelEditorDraftsStatus
extends UiBrowserPanelStatus
## What a panel of the level editor shows of a kind of file that is changed in it: the one
## picked, the words searched for and the filter, as any browser panel, and with them the
## changes not saved yet, kept for each file, so looking at another one loses none. A file
## is being changed for as long as it has a draft. EDIT-13, ARC-21.

## The changes not saved yet: what is in the file as it is being changed, by its id. Change
## them with set_draft and drop_draft, which announce it.
@export var drafts: Dictionary[StringName, Resource] = {}:
	set(value):
		drafts = value
		emit_changed()
## The key of the colour picked in the one shown, or none.
@export var picked_colour: StringName = &"":
	set(value):
		picked_colour = value
		emit_changed()


## Keeps [param draft] as the changes of the file called [param id], in place of any it
## had. Given the same draft again, it announces what was changed in it.
func set_draft(id: StringName, draft: Resource) -> void:
	drafts[id] = draft
	emit_changed()


## Gives up the changes of the file called [param id].
func drop_draft(id: StringName) -> void:
	if drafts.erase(id):
		emit_changed()
