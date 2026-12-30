class_name LevelEditorBiomesPanelStatus
extends LevelEditorDraftsStatus
## What the biomes panel of the level editor shows: the biomes and their changes not saved,
## and the part of the picked biome that shows. EDIT-13, ARC-21.

## Which part of the picked biome shows: one of LevelEditorBiomeDetails.Section.
@export var picked_section: int = 0:
	set(value):
		picked_section = value
		emit_changed()
