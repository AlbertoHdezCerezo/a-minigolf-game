class_name LevelEditorPaletteDetails
extends VBoxContainer
## What the palettes panel shows of the picked palette, under its picture: its colours as
## swatches and what can be done with it. Looked at, it can be applied to the biome, and
## changed or deleted if it is a saved one, or copied if it is the game's. Being changed,
## it has a line for its name, a picker for the picked colour, a dot on every colour that
## is not as it was saved, and it is saved or given up: it cannot be applied. It draws what
## it is given and says what the person asks for; it keeps and changes nothing itself.
## EDIT-13, ARC-21.

## The person asked to copy the palette's colours into the biome.
signal apply_requested
## The person asked to change the palette.
signal edit_requested
## The person asked for a copy of the palette, to change.
signal copy_requested
## The person asked to delete the palette, and said yes when asked again.
signal delete_requested
## The person asked for a new palette.
signal new_requested
## The person asked to save the changes, or to give them up.
signal save_requested
signal cancel_requested
## The person typed the palette's name.
signal name_edited(text: String)
## The person picked the colour called [param key].
signal colour_picked(key: StringName)
## The person changed the colour called [param key].
signal colour_changed(key: StringName, colour: Color)

const SWATCH: PackedScene = preload("res://lib/ui/components/ui_colour_swatch.tscn")
## The ending of a setting's name that says it is a colour, left out of what it is called.
const COLOUR_ENDING: String = "_color"
## The part whose colours are called by their own names alone.
const PLAIN_SECTION: StringName = &"palette"
const IN_USE: String = "In use"
const NOT_SAVED: String = "Not saved"
const CHANGED_ONE: String = "Not saved · 1 colour changed"
const CHANGED_MANY: String = "Not saved · %d colours changed"

## The palette it shows. None, and it shows nothing.
var palette: ColourPalette:
	set(value):
		if palette != value:
			_is_asking = false
		palette = value
		_show()
## The palette as it was saved, which the changed colours are told by. None for one never
## saved: no colour of it is marked.
var saved: ColourPalette:
	set(value):
		saved = value
		_show()
## Whether the palette is being changed.
var is_editing: bool = false:
	set(value):
		is_editing = value
		_show()
## Whether the palette is one saved on this device, that can be changed and deleted.
var can_change: bool = false:
	set(value):
		can_change = value
		_show()
## Whether the biome has the colours of the palette.
var is_in_use: bool = false:
	set(value):
		is_in_use = value
		_show()
## The key of the colour picked, or none.
var picked_colour: StringName = &"":
	set(value):
		picked_colour = value
		_show()
## Why the palette could not be saved. None, and nothing is wrong.
var problem: String = "":
	set(value):
		problem = value
		_show()

## Whether it is asking again before a delete.
var _is_asking: bool = false
## The swatch of each colour a biome has, in the order of ColourPalette.keys().
var _swatches: Array[UiColourSwatch] = []

@onready var _state: UiChip = %State
@onready var _name: UiTextField = %Name
@onready var _swatch_list: HFlowContainer = %Swatches
@onready var _picker: UiColourPicker = %Picker
@onready var _put_back: UiButton = %PutBack
@onready var _problem: Label = %Problem
@onready var _looking: Control = %Looking
@onready var _apply: UiButton = %Apply
@onready var _edit: UiButton = %Edit
@onready var _copy: UiButton = %Copy
@onready var _delete: UiButton = %Delete
@onready var _new: UiButton = %New
@onready var _editing: Control = %Editing
@onready var _save: UiButton = %Save
@onready var _cancel: UiButton = %Cancel
@onready var _asking: Control = %Asking
@onready var _delete_yes: UiButton = %DeleteYes
@onready var _delete_no: UiButton = %DeleteNo


## Returns what the colour [param key] is called: "Ground top", "Sky top", "Depth".
static func name_of(key: StringName) -> String:
	var section: String = ColourPalette.section_of(key)
	var setting: String = String(ColourPalette.setting_of(key)).trim_suffix(COLOUR_ENDING)
	if section == PLAIN_SECTION:
		return setting.capitalize()
	if setting == COLOUR_ENDING.trim_prefix("_"):
		return section.capitalize()
	return ("%s %s" % [section, setting]).capitalize()


func _ready() -> void:
	for key: StringName in ColourPalette.keys():
		var swatch: UiColourSwatch = SWATCH.instantiate()
		swatch.hint = name_of(key)
		_swatch_list.add_child(swatch)
		swatch.pressed.connect(colour_picked.emit.bind(key))
		_swatches.append(swatch)
	_name.text_edited.connect(name_edited.emit)
	_name.add_companion(_save)
	_picker.colour_changed.connect(_on_picker_colour_changed)
	_picker.drag_ended.connect(_on_picker_drag_ended)
	_put_back.pressed.connect(_on_put_back_pressed)
	_apply.pressed.connect(apply_requested.emit)
	_edit.pressed.connect(edit_requested.emit)
	_copy.pressed.connect(copy_requested.emit)
	_new.pressed.connect(new_requested.emit)
	_save.pressed.connect(save_requested.emit)
	_cancel.pressed.connect(cancel_requested.emit)
	_delete.pressed.connect(_on_delete_pressed)
	_delete_no.pressed.connect(_on_delete_no_pressed)
	_delete_yes.pressed.connect(_on_delete_yes_pressed)
	_show()


## Returns the swatch of the colour [param key].
func get_swatch(key: StringName) -> UiColourSwatch:
	return _swatches[ColourPalette.keys().find(key)]


func _show() -> void:
	if not is_node_ready():
		return
	visible = palette != null
	if palette == null:
		return
	var changed: Array[StringName] = []
	if is_editing and saved != null:
		changed = palette.differs_at(saved)
	var keys: Array[StringName] = ColourPalette.keys()
	for index: int in keys.size():
		var swatch: UiColourSwatch = _swatches[index]
		swatch.visible = palette.colours.has(keys[index])
		swatch.colour = palette.colours.get(keys[index], Color.BLACK)
		swatch.is_picked = keys[index] == picked_colour
		swatch.is_changed = keys[index] in changed
	_show_state(changed.size())
	_show_picker(picked_colour in changed)
	_name.visible = is_editing
	_name.text = palette.resource_name
	_name.is_refused = is_editing and palette.resource_name.strip_edges().is_empty()
	_problem.visible = not problem.is_empty()
	_problem.text = problem
	_looking.visible = not is_editing and not _is_asking
	_edit.visible = can_change
	_delete.visible = can_change
	_copy.visible = not can_change
	_editing.visible = is_editing and not _is_asking
	_save.is_disabled = _name.is_refused
	_asking.visible = _is_asking


## Says what state the palette is in, when there is something to say.
func _show_state(changed_count: int) -> void:
	_state.visible = is_editing or is_in_use
	_state.tone = UiChip.Tone.PLAIN if is_editing else UiChip.Tone.POSITIVE
	if not is_editing:
		_state.text = IN_USE
	elif changed_count == 0:
		_state.text = NOT_SAVED
	elif changed_count == 1:
		_state.text = CHANGED_ONE
	else:
		_state.text = CHANGED_MANY % changed_count


## Shows the picker on the picked colour while the palette is being changed.
func _show_picker(is_picked_changed: bool) -> void:
	_picker.visible = is_editing and palette.colours.has(picked_colour)
	_put_back.visible = _picker.visible and is_picked_changed
	if not _picker.visible:
		return
	_picker.label = name_of(picked_colour)
	var colour: Color = palette.colours[picked_colour]
	# Given the colour it already has, the picker would work its hue out again and lose
	# the one a grey keeps.
	if not _picker.colour.is_equal_approx(colour):
		_picker.colour = colour


func _on_picker_colour_changed(colour: Color) -> void:
	colour_changed.emit(picked_colour, colour)


## A drag called off put the picker's colour back, and said nothing of it.
func _on_picker_drag_ended(is_kept: bool) -> void:
	if not is_kept:
		colour_changed.emit(picked_colour, _picker.colour)


func _on_put_back_pressed() -> void:
	colour_changed.emit(picked_colour, saved.colours[picked_colour])


## Asks whether to delete the palette it shows, as a press on its delete button does.
func ask_to_delete() -> void:
	_is_asking = true
	_show()


func _on_delete_pressed() -> void:
	ask_to_delete()


func _on_delete_no_pressed() -> void:
	_is_asking = false
	_show()


func _on_delete_yes_pressed() -> void:
	_is_asking = false
	delete_requested.emit()
