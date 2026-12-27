class_name LevelEditorTileBrowserItem
extends UiBrowserItem
## A tile, as the tiles panel lists it: called by its name, noted and tagged by its
## category, with the picture it is given. EDIT-08, ARC-21.

## The tag of each category of tiles.
const CATEGORY_TAGS: Dictionary[CourseTile.Kind, StringName] = {
	CourseTile.Kind.FLAT: &"flat",
	CourseTile.Kind.TURN: &"turn",
	CourseTile.Kind.RAMP: &"ramp",
	CourseTile.Kind.OBSTACLE: &"obstacle",
}
## What each category is called, by its tag, in the order they are listed.
const CATEGORY_NAMES: Dictionary[StringName, String] = {
	&"flat": "Floors",
	&"turn": "Turns",
	&"ramp": "Ramps",
	&"obstacle": "Obstacles",
}


func _init(tile: CourseTile, picture_of_tile: Texture2D) -> void:
	id = tile.id
	title = tile.display_name
	picture = picture_of_tile
	var category: StringName = CATEGORY_TAGS.get(tile.kind, &"")
	if category in CATEGORY_NAMES:
		tags = [category]
		note = CATEGORY_NAMES[category]
