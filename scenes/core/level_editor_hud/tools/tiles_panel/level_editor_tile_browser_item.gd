class_name LevelEditorTileBrowserItem
extends UiBrowserItem
## A tile, as the tiles panel lists it: called by its name, noted and tagged by its
## category. It makes the preview that draws its picture; whoever lists it puts that
## preview in the tree, where it draws, and frees it. EDIT-08, ARC-21.

## The tag of each category of tiles.
const CATEGORY_TAGS: Dictionary[CourseTile.Kind, StringName] = {
	CourseTile.Kind.FLAT: &"flat",
	CourseTile.Kind.TURN: &"turn",
	CourseTile.Kind.RAMP: &"ramp",
	CourseTile.Kind.OBSTACLE: &"obstacle",
	CourseTile.Kind.WATER: &"water",
}
## What each category is called, by its tag, in the order they are listed.
const CATEGORY_NAMES: Dictionary[StringName, String] = {
	&"flat": "editor.tiles.flat",
	&"turn": "editor.tiles.turn",
	&"ramp": "editor.tiles.ramp",
	&"obstacle": "editor.tiles.obstacle",
	&"water": "editor.tiles.water",
}

## The tile it lists.
var tile: CourseTile
## The preview that draws its picture, live.
var preview: LevelEditorTilePreview


func _init(of_tile: CourseTile) -> void:
	tile = of_tile
	id = tile.id
	# In the words of the language: the search looks in it.
	title = tr(tile.display_name)
	preview = LevelEditorTilePreview.new()
	preview.tile = tile
	picture = preview.get_texture()
	var category: StringName = CATEGORY_TAGS.get(tile.kind, &"")
	if category in CATEGORY_NAMES:
		tags = [category]
		note = CATEGORY_NAMES[category]
