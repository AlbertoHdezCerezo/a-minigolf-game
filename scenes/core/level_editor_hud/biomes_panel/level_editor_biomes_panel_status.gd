class_name LevelEditorBiomesPanelStatus
extends UiBrowserPanelStatus
## What the biomes panel of the level editor shows: the biome picked, the words searched
## for and the filter, as any browser panel, and with them the changes not saved yet, kept
## for each biome, so looking at another one loses none, the part of the picked biome that
## shows and the colour picked in it. A biome is being changed for as long as it has a
## draft. EDIT-13, ARC-21.

## The changes not saved yet: the biome as it is being changed, by its id. Change them
## with set_draft and drop_draft, which announce it.
@export var drafts: Dictionary[StringName, BiomeConfig] = {}:
	set(value):
		drafts = value
		emit_changed()
## Which part of the picked biome shows: one of LevelEditorBiomeDetails.Section.
@export var picked_section: int = 0:
	set(value):
		picked_section = value
		emit_changed()
## The key of the colour picked in the biome shown, or none.
@export var picked_colour: StringName = &"":
	set(value):
		picked_colour = value
		emit_changed()


## Keeps [param draft] as the changes of the biome called [param id], in place of any it
## had. Given the same draft again, it announces what was changed in it.
func set_draft(id: StringName, draft: BiomeConfig) -> void:
	drafts[id] = draft
	emit_changed()


## Gives up the changes of the biome called [param id].
func drop_draft(id: StringName) -> void:
	if drafts.erase(id):
		emit_changed()
