class_name LevelEditorPaletteDetails
extends VBoxContainer
## What the palettes panel shows of the picked palette, under its picture: its colours as
## swatches and a picker for the picked colour. It is always there to be changed. As it
## was saved, it can be applied to the biome. With changes not saved, it has a dot on
## every colour that is not as it was saved, and the changes are saved or given up: it
## cannot be applied meanwhile. It draws what it is given and says what the person asks
## for; it keeps and changes nothing itself. EDIT-13, ARC-21.

## The person asked to copy the palette's colours into the biome.
signal apply_requested
## The person said yes when asked whether to delete the palette.
signal delete_requested
## The person asked for a new palette.
signal new_requested
## The person asked to save the changes, or to give them up.
signal save_requested
signal cancel_requested
## The person picked the colour called [param key].
signal colour_picked(key: StringName)
## The person changed the colour called [param key].
signal colour_changed(key: StringName, colour: Color)

const SWATCH: PackedScene = preload("res://lib/ui/components/ui_colour_swatch.tscn")
## What each colour is called, by its key.
const COLOUR_NAMES: Dictionary[StringName, String] = {
	&"palette/ground_top_color": "editor.colour.ground_top",
	&"palette/ground_lit_color": "editor.colour.ground_lit",
	&"palette/ground_shade_color": "editor.colour.ground_shade",
	&"palette/floor_top_color": "editor.colour.floor_top",
	&"palette/floor_lit_color": "editor.colour.floor_lit",
	&"palette/floor_shade_color": "editor.colour.floor_shade",
	&"palette/wall_top_color": "editor.colour.wall_top",
	&"palette/wall_lit_color": "editor.colour.wall_lit",
	&"palette/wall_shade_color": "editor.colour.wall_shade",
	&"palette/tee_color": "editor.colour.tee",
	&"palette/cup_color": "editor.colour.cup",
	&"palette/flag_color": "editor.colour.flag",
	&"palette/trail_color": "editor.colour.trail",
	&"palette/water_color": "editor.colour.water",
	&"palette/water_deep_color": "editor.colour.water_deep",
	&"palette/water_foam_color": "editor.colour.water_foam",
	&"palette/water_reflection_color": "editor.colour.water_reflection",
	&"sky/top_color": "editor.colour.sky_top",
	&"sky/center_color": "editor.colour.sky_center",
	&"sky/bottom_color": "editor.colour.sky_bottom",
	&"sky/disc_color": "editor.colour.sky_disc",
	&"ambient/shadow_tint": "editor.colour.ambient_shadow_tint",
	&"depth/color": "editor.colour.depth",
}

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
## Whether the palette has changes not saved.
var is_changed: bool = false:
	set(value):
		is_changed = value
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

@onready var _swatch_list: HFlowContainer = %Swatches
@onready var _picker: UiColourPicker = %Picker
@onready var _put_back: UiButton = %PutBack
@onready var _problem: Label = %Problem
@onready var _looking: Control = %Looking
@onready var _apply: UiButton = %Apply
@onready var _new: UiButton = %New
@onready var _editing: Control = %Editing
@onready var _save: UiButton = %Save
@onready var _cancel: UiButton = %Cancel
@onready var _asking: Control = %Asking
@onready var _delete_yes: UiButton = %DeleteYes
@onready var _delete_no: UiButton = %DeleteNo


func _ready() -> void:
	for key: StringName in ColourPalette.keys():
		var swatch: UiColourSwatch = SWATCH.instantiate()
		swatch.hint = COLOUR_NAMES[key]
		_swatch_list.add_child(swatch)
		swatch.pressed.connect(colour_picked.emit.bind(key))
		_swatches.append(swatch)
	_picker.colour_changed.connect(_on_picker_colour_changed)
	_picker.drag_ended.connect(_on_picker_drag_ended)
	_put_back.pressed.connect(_on_put_back_pressed)
	_apply.pressed.connect(apply_requested.emit)
	_new.pressed.connect(new_requested.emit)
	_save.pressed.connect(save_requested.emit)
	_cancel.pressed.connect(cancel_requested.emit)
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
	if is_changed and saved != null:
		changed = palette.differs_at(saved)
	var keys: Array[StringName] = ColourPalette.keys()
	for index: int in keys.size():
		var swatch: UiColourSwatch = _swatches[index]
		swatch.visible = palette.colours.has(keys[index])
		swatch.colour = palette.colours.get(keys[index], Color.BLACK)
		swatch.is_picked = keys[index] == picked_colour
		swatch.is_changed = keys[index] in changed
	_show_picker(picked_colour in changed)
	_problem.visible = not problem.is_empty()
	_problem.text = problem
	_looking.visible = not is_changed and not _is_asking
	_editing.visible = is_changed and not _is_asking
	_asking.visible = _is_asking


## Shows the picker on the picked colour.
func _show_picker(is_picked_changed: bool) -> void:
	_picker.visible = palette.colours.has(picked_colour)
	_put_back.visible = _picker.visible and is_picked_changed
	if not _picker.visible:
		return
	_picker.label = COLOUR_NAMES[picked_colour]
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


## Asks whether to delete the palette it shows.
func ask_to_delete() -> void:
	_is_asking = true
	_show()


func _on_delete_no_pressed() -> void:
	_is_asking = false
	_show()


func _on_delete_yes_pressed() -> void:
	_is_asking = false
	delete_requested.emit()
