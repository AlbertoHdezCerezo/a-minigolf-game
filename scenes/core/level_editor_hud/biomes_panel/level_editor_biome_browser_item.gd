class_name LevelEditorBiomeBrowserItem
extends UiBrowserItem
## A biome, as the biomes panel lists it: called by its name, and noted by its state. Its
## picture is drawn for it by whoever lists it, and changed in place when the biome
## changes, so whoever shows it keeps it. EDIT-13, ARC-21.

## The note of a biome with changes not saved, and of the one the level has.
const NOTE_NOT_SAVED: String = "Not saved"
const NOTE_IN_USE: String = "In use"
## What its state says of the settings changed, beside its name in the details.
const CHANGED_ONE: String = "Not saved · 1 change"
const CHANGED_MANY: String = "Not saved · %d changes"
## What a biome with no name is called.
const NO_NAME: String = "No name"

## The biome it lists, as it is shown: with its changes not saved.
var biome: BiomeConfig

## The settings its picture was last drawn with, as a file would keep them.
var _drawn: Dictionary = {}


func _init(of_id: StringName) -> void:
	id = of_id
	picture = ImageTexture.new()


## Shows [param shown], which can be deleted or not, has changes not saved or not, in
## [param changed_count] of its settings, and is the one the level has or not.
func show_biome(
	shown: BiomeConfig, can_delete: bool, has_draft: bool, is_in_use: bool, changed_count: int = 0
) -> void:
	biome = shown
	title = shown.resource_name if not shown.resource_name.is_empty() else NO_NAME
	note = NOTE_NOT_SAVED if has_draft else (NOTE_IN_USE if is_in_use else "")
	state = note
	if has_draft and changed_count == 1:
		state = CHANGED_ONE
	elif has_draft and changed_count > 1:
		state = CHANGED_MANY % changed_count
	is_state_positive = is_in_use and not has_draft
	can_be_copied = true
	can_be_deleted = can_delete
	is_changed = has_draft


## Whether its picture is not of its biome as it is: it was never drawn, or a setting
## changed since.
func needs_picture() -> bool:
	return _drawn != BiomeFormat.values_of(biome)


## Takes [param image] as its picture, drawn with the settings its biome has now. The
## picture is changed in place, so whoever shows it keeps it. Given none, where nothing
## is drawn, it keeps the one it has.
func show_picture(image: Image) -> void:
	_drawn = BiomeFormat.values_of(biome)
	if image == null or image.is_empty():
		return
	var texture: ImageTexture = picture
	texture.set_image(image)
