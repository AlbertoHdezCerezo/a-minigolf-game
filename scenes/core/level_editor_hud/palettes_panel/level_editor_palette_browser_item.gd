class_name LevelEditorPaletteBrowserItem
extends UiBrowserItem
## A palette, as the palettes panel lists it: called by its name, noted and tagged by
## whose it is. Its picture is drawn for it by whoever lists it, and changed in place when
## the palette's colours change, so whoever shows it keeps it.
## EDIT-13, ARC-21.

## The tags of the palettes saved on this device, and of the game's.
const TAG_SAVED: StringName = &"saved"
const TAG_GAME: StringName = &"game"
## What each tag is called as a filter, in the order they are listed.
const FILTER_NAMES: Dictionary[StringName, String] = {
	TAG_SAVED: "Yours",
	TAG_GAME: "From the game",
}
## What a palette of each tag is noted as.
const NOTES: Dictionary[StringName, String] = {
	TAG_SAVED: "Yours",
	TAG_GAME: "Comes with the game",
}
## What is added to the note of a palette with changes not saved, and of the one the
## biome has the colours of.
const NOTE_NOT_SAVED: String = "Not saved"
const NOTE_IN_USE: String = "In use"
const NOTE_SEPARATOR: String = " · "
## What a palette with no name is called.
const NO_NAME: String = "No name"
## The palette it lists, as it is shown: with its changes not saved.
var palette: ColourPalette

## The colours its picture was last drawn in.
var _drawn: Dictionary[StringName, Color] = {}


func _init(of_id: StringName) -> void:
	id = of_id
	picture = ImageTexture.new()


## Shows [param shown], which is one saved on this device or not, has changes not saved
## or not, and is the one the biome has the colours of or not.
func show_palette(shown: ColourPalette, is_saved: bool, has_draft: bool, is_in_use: bool) -> void:
	palette = shown
	title = shown.resource_name if not shown.resource_name.is_empty() else NO_NAME
	var tag: StringName = TAG_SAVED if is_saved or has_draft else TAG_GAME
	tags = [tag]
	var notes: PackedStringArray = [NOTES[tag]]
	if has_draft:
		notes.append(NOTE_NOT_SAVED)
	elif is_in_use:
		notes.append(NOTE_IN_USE)
	note = NOTE_SEPARATOR.join(notes)
	can_be_copied = true
	can_be_deleted = tag == TAG_SAVED
	is_changed = has_draft


## Whether its picture is not in the colours of its palette: it was never drawn, or the
## colours changed since.
func needs_picture() -> bool:
	return _drawn != palette.colours


## Takes [param image] as its picture, drawn in the colours its palette has now. The
## picture is changed in place, so whoever shows it keeps it. Given none, where nothing
## is drawn, it keeps the one it has.
func show_picture(image: Image) -> void:
	_drawn = palette.colours.duplicate()
	if image == null or image.is_empty():
		return
	var texture: ImageTexture = picture
	texture.set_image(image)
