class_name LevelEditorPaletteBrowserItem
extends UiBrowserItem
## A palette, as the palettes panel lists it: called by its name, and noted by its state.
## Its picture is drawn for it by whoever lists it, and changed in place when the
## palette's colours change, so whoever shows it keeps it. EDIT-13, ARC-21.

## The note of a palette with changes not saved, and of the one the biome has the colours
## of.
const NOTE_NOT_SAVED: StringName = &"editor.details.not_saved"
const NOTE_IN_USE: StringName = &"editor.details.in_use"
## What its state says of the colours changed, beside its name in the details.
const CHANGED: StringName = &"editor.palettes.changed"
## What a palette with no name is called.
const NO_NAME: StringName = &"editor.details.no_name"
## The palette it lists, as it is shown: with its changes not saved.
var palette: ColourPalette

## The colours its picture was last drawn in.
var _drawn: Dictionary[StringName, Color] = {}


func _init(of_id: StringName) -> void:
	id = of_id
	picture = ImageTexture.new()


## Shows [param shown], which can be deleted or not, has changes not saved or not, in
## [param changed_count] of its colours, and is the one the biome has the colours of or
## not.
func show_palette(
	shown: ColourPalette, can_delete: bool, has_draft: bool, is_in_use: bool, changed_count: int = 0
) -> void:
	palette = shown
	title = shown.resource_name if not shown.resource_name.is_empty() else tr(NO_NAME)
	note = NOTE_NOT_SAVED if has_draft else (NOTE_IN_USE if is_in_use else "")
	state = note
	if has_draft and changed_count > 0:
		state = tr_n(CHANGED, CHANGED, changed_count).format({count = changed_count})
	is_state_positive = is_in_use and not has_draft
	can_be_copied = true
	can_be_deleted = can_delete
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
