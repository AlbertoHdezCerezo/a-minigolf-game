class_name LevelEditorBiomeDetails
extends HBoxContainer
## What the biomes panel shows of the picked biome: at the left a picture of it in the
## shape of the game's screen, and beside it, one part at a time:
## its colours as swatches with a picker for the picked one, the shape of its sky, the
## disc in its sky, and its light, which is how its walls get darker and its fog. It is
## always there to be changed. As it was saved, it can be given to the level. With changes
## not saved, it has a dot on every setting that is not as it was saved, and the changes
## are saved or given up: it cannot be given to the level meanwhile. It draws what it is
## given and says what the person asks for; it keeps and changes nothing itself.
## EDIT-13, ARC-21.

## The person asked to give the biome to the level.
signal use_requested
## The person said yes when asked whether to delete the biome.
signal delete_requested
## The person asked for a new biome.
signal new_requested
## The person asked to save the changes, or to give them up.
signal save_requested
signal cancel_requested
## The person asked for the palettes, to take the biome's colours from one.
signal palettes_requested
## The person picked the part at [param section] to look at.
signal section_picked(section: Section)
## The person picked the colour called [param key].
signal colour_picked(key: StringName)
## The person changed the colour called [param key].
signal colour_changed(key: StringName, colour: Color)
## The person changed the number called [param setting] of the part [param section].
signal setting_changed(section: StringName, setting: StringName, value: float)
## The person picked another kind of shape for the sky.
signal sky_kind_picked(kind: SkyShapeConfig.Kind)
## The person picked the sky design called [param id].
signal sky_design_picked(id: StringName)

## The parts of a biome, in the order they are offered.
enum Section { COLOURS, SKY, DISC, LIGHT }

const SWATCH: PackedScene = preload("res://lib/ui/components/ui_colour_swatch.tscn")
const SETTING: PackedScene = preload(
	"res://scenes/core/editor/level_editor_hud/biomes_panel/level_editor_biome_setting.tscn"
)
const SECTION_NAMES: PackedStringArray = [
	"editor.biomes.section.colours",
	"editor.biomes.section.sky",
	"editor.biomes.section.disc",
	"editor.biomes.section.light",
]
const KIND_NAMES: PackedStringArray = [
	"editor.biomes.sky_kind.bands",
	"editor.biomes.sky_kind.arcs",
	"editor.biomes.sky_kind.rays",
]
## What the colours are counted with.
const COLOURS_NOTE: StringName = &"editor.biomes.colours_note"
## What the sky's design is called when its shape is that of none.
const CUSTOM_DESIGN: StringName = &"editor.biomes.custom_design"
## What the button that gives the biome to the level says, and says of the level's own.
const USE: StringName = &"editor.biomes.use"
const IN_USE: StringName = &"editor.biomes.in_use_here"
## The numbers of each part, each with what it is called, in the order they show.
const SKY_SETTINGS: Dictionary[StringName, String] = {
	&"center_height": "editor.biomes.sky.center_height",
	&"tilt_degrees": "editor.biomes.sky.tilt_degrees",
	&"top_reach": "editor.biomes.sky.top_reach",
	&"bottom_reach": "editor.biomes.sky.bottom_reach",
	&"repeats": "editor.biomes.sky.repeats",
	&"steps": "editor.biomes.sky.steps",
	&"curve": "editor.biomes.sky.curve",
	&"spread": "editor.biomes.sky.spread",
}
const DISC_SETTINGS: Dictionary[StringName, String] = {
	&"disc_x": "editor.biomes.disc.x",
	&"disc_y": "editor.biomes.disc.y",
	&"disc_radius": "editor.biomes.disc.radius",
	&"disc_softness": "editor.biomes.disc.softness",
}
const DEPTH_SETTINGS: Dictionary[StringName, String] = {
	&"strength": "editor.biomes.depth.strength",
	&"top_height": "editor.biomes.depth.top_height",
	&"distance": "editor.biomes.depth.distance",
}
const FOG_SETTINGS: Dictionary[StringName, String] = {
	&"strength": "editor.biomes.fog.strength",
	&"top": "editor.biomes.fog.top",
	&"bottom": "editor.biomes.fog.bottom",
}
## The parts of a biome its numbers are of.
const SKY_SHAPE: StringName = &"sky_shape"
const DEPTH: StringName = &"depth"
const FOG: StringName = &"fog"
## The setting that is the size of the disc: none, and the sky has no disc.
const DISC_SIZE: StringName = &"disc_radius"
## What the kind of the sky's shape is called among the settings that differ.
const KIND_KEY: StringName = &"sky_shape/kind"

## The size a disc is given when it is turned on, as a share of the screen's height.
@export_range(0.01, 1.5, 0.005) var new_disc_size: float = 0.12
## How tall the picture of the biome is at most. It is as wide as the game's screen
## makes it, and shorter where the window has less room under it.
@export_range(64.0, 1200.0, 1.0, "suffix:px") var screen_height: float = 640.0:
	set(value):
		screen_height = value
		_show_screen()
## How short the picture gets at most in a small window.
@export_range(64.0, 800.0, 1.0, "suffix:px") var least_screen_height: float = 320.0:
	set(value):
		least_screen_height = value
		_show_screen()
## The room kept between the picture and the bottom of the window.
@export_range(0.0, 200.0, 1.0, "suffix:px") var room_under_screen: float = 48.0:
	set(value):
		room_under_screen = value
		_show_screen()

## The picture of the biome, in the shape of the game's screen. Whoever gives the biome
## draws it.
var screen: Texture2D:
	set(value):
		screen = value
		_show_screen()

## The biome it shows. None, and it shows nothing.
var biome: BiomeConfig:
	set(value):
		if biome != value:
			_is_asking = false
		biome = value
		_show()
## The biome as it was saved, which the changed settings are told by. None for one never
## saved: no setting of it is marked.
var saved: BiomeConfig:
	set(value):
		saved = value
		_show()
## Whether the biome has changes not saved.
var is_changed: bool = false:
	set(value):
		is_changed = value
		_show()
## Whether the biome is the one the level has.
var is_in_use: bool = false:
	set(value):
		is_in_use = value
		_show()
## The part of the biome that shows.
var picked_section: Section = Section.COLOURS:
	set(value):
		picked_section = value
		_show()
## The key of the colour picked, or none.
var picked_colour: StringName = &"":
	set(value):
		picked_colour = value
		_show()
## The sky designs to pick from, by id, in the order they are offered.
var designs: Dictionary[StringName, SkyShapeConfig] = {}:
	set(value):
		designs = value
		_show()
## Why the biome could not be saved. None, and nothing is wrong.
var problem: String = "":
	set(value):
		problem = value
		_show()

## Whether it is asking again before a delete.
var _is_asking: bool = false
## The swatch of each colour a biome has, in the order of ColourPalette.keys().
var _swatches: Array[UiColourSwatch] = []
## The row of each number, by its part and its name: "fog/top".
var _rows: Dictionary[StringName, LevelEditorBiomeSetting] = {}

@onready var _screen: UiPicture = %Screen
@onready var _sections: UiChoice = %Sections
@onready var _pages: Array[Control] = [%Colours, %Sky, %Disc, %Light]
@onready var _colours_note: Label = %ColoursNote
@onready var _palettes: UiButton = %Palettes
@onready var _swatch_list: HFlowContainer = %Swatches
@onready var _picker: UiColourPicker = %Picker
@onready var _put_back: UiButton = %PutBack
@onready var _design: UiSelect = %Design
@onready var _kind: UiChoice = %Kind
@onready var _has_disc: UiSwitch = %HasDisc
@onready var _sky_settings: GridContainer = %SkySettings
@onready var _disc_settings: GridContainer = %DiscSettings
@onready var _depth_settings: GridContainer = %DepthSettings
@onready var _fog_settings: GridContainer = %FogSettings
@onready var _problem: Label = %Problem
@onready var _looking: Control = %Looking
@onready var _use: UiButton = %Use
@onready var _new: UiButton = %New
@onready var _editing: Control = %Editing
@onready var _save: UiButton = %Save
@onready var _cancel: UiButton = %Cancel
@onready var _asking: Control = %Asking
@onready var _delete_yes: UiButton = %DeleteYes
@onready var _delete_no: UiButton = %DeleteNo


## Returns the size of the game's screen, which the picture has the shape of.
static func game_screen_size() -> Vector2i:
	var width: int = ProjectSettings.get_setting("display/window/size/viewport_width")
	var height: int = ProjectSettings.get_setting("display/window/size/viewport_height")
	return Vector2i(width, height)


func _ready() -> void:
	_sections.options = SECTION_NAMES
	_kind.options = KIND_NAMES
	for key: StringName in ColourPalette.keys():
		var swatch: UiColourSwatch = SWATCH.instantiate()
		swatch.hint = LevelEditorPaletteDetails.COLOUR_NAMES[key]
		_swatch_list.add_child(swatch)
		swatch.pressed.connect(colour_picked.emit.bind(key))
		_swatches.append(swatch)
	_add_rows(_sky_settings, SKY_SHAPE, SKY_SETTINGS)
	_add_rows(_disc_settings, SKY_SHAPE, DISC_SETTINGS)
	_add_rows(_depth_settings, DEPTH, DEPTH_SETTINGS)
	_add_rows(_fog_settings, FOG, FOG_SETTINGS)
	_sections.picked.connect(_on_section_picked)
	_palettes.pressed.connect(palettes_requested.emit)
	_picker.colour_changed.connect(_on_picker_colour_changed)
	_picker.drag_ended.connect(_on_picker_drag_ended)
	_put_back.pressed.connect(_on_put_back_pressed)
	_design.picked.connect(_on_design_picked)
	_kind.picked.connect(_on_kind_picked)
	_has_disc.toggled.connect(_on_has_disc_toggled)
	_use.pressed.connect(use_requested.emit)
	_new.pressed.connect(new_requested.emit)
	_save.pressed.connect(save_requested.emit)
	_cancel.pressed.connect(cancel_requested.emit)
	_delete_no.pressed.connect(_on_delete_no_pressed)
	_delete_yes.pressed.connect(_on_delete_yes_pressed)
	_show_screen()
	# The picture is as tall as the window leaves room for, wherever it ends up.
	sort_children.connect(_show_screen)
	set_notify_transform(true)
	get_viewport().size_changed.connect(_show_screen)
	_show()


func _notification(what: int) -> void:
	# What holds it may be put in its place after it is laid out, or be moved later.
	if what == NOTIFICATION_TRANSFORM_CHANGED:
		_show_screen()


## Returns the swatch of the colour [param key].
func get_swatch(key: StringName) -> UiColourSwatch:
	return _swatches[ColourPalette.keys().find(key)]


## Returns the row of the number called [param setting] of the part [param section].
func get_setting(section: StringName, setting: StringName) -> LevelEditorBiomeSetting:
	return _rows[_key_of(section, setting)]


## Asks whether to delete the biome it shows.
func ask_to_delete() -> void:
	_is_asking = true
	_show()


func _show_screen() -> void:
	if not is_node_ready():
		return
	var shape: Vector2i = game_screen_size()
	var height: float = screen_height
	if is_visible_in_tree():
		var room: float = get_viewport_rect().size.y - _screen.global_position.y
		var least: float = minf(least_screen_height, screen_height)
		height = clampf(room - room_under_screen, least, screen_height)
	var wanted := Vector2(roundf(height * shape.x / shape.y), roundf(height))
	# Asked for only when it changes: this runs each time it is laid out.
	if _screen.custom_minimum_size != wanted:
		_screen.custom_minimum_size = wanted
	_screen.texture = screen


func _add_rows(
	list: Container, section: StringName, settings: Dictionary[StringName, String]
) -> void:
	for setting: StringName in settings:
		var row: LevelEditorBiomeSetting = SETTING.instantiate()
		row.label = settings[setting]
		list.add_child(row)
		row.value_changed.connect(_on_row_value_changed.bind(section, setting))
		_rows[_key_of(section, setting)] = row


func _key_of(section: StringName, setting: StringName) -> StringName:
	return StringName("%s/%s" % [section, setting])


func _show() -> void:
	if not is_node_ready():
		return
	visible = biome != null
	if biome == null:
		return
	var changed: Array[StringName] = []
	if is_changed and saved != null:
		changed = biome.differs_at(saved)
	_sections.picked_index = picked_section
	for index: int in _pages.size():
		_pages[index].visible = index == picked_section
	_show_colours(changed)
	_show_numbers(changed)
	_show_sky()
	_problem.visible = not problem.is_empty()
	_problem.text = problem
	_use.text = IN_USE if is_in_use else USE
	_use.is_disabled = is_in_use
	_looking.visible = not is_changed and not _is_asking
	_editing.visible = is_changed and not _is_asking
	_asking.visible = _is_asking


func _show_colours(changed: Array[StringName]) -> void:
	var colours: Dictionary[StringName, Color] = ColourPalette.of(biome).colours
	var keys: Array[StringName] = ColourPalette.keys()
	var note: String = tr_n(COLOURS_NOTE, COLOURS_NOTE, colours.size())
	_colours_note.text = note.format({count = colours.size()})
	for index: int in keys.size():
		var swatch: UiColourSwatch = _swatches[index]
		swatch.visible = colours.has(keys[index])
		swatch.colour = colours.get(keys[index], Color.BLACK)
		swatch.is_picked = keys[index] == picked_colour
		swatch.is_changed = keys[index] in changed
	_picker.visible = colours.has(picked_colour)
	_put_back.visible = _picker.visible and picked_colour in changed
	if not _picker.visible:
		return
	_picker.label = LevelEditorPaletteDetails.COLOUR_NAMES[picked_colour]
	var colour: Color = colours[picked_colour]
	# Given the colour it already has, the picker would work its hue out again and lose
	# the one a grey keeps.
	if not _picker.colour.is_equal_approx(colour):
		_picker.colour = colour


## Shows every number its part has, and hides the ones it has not: the curve of a sky in
## bands. The numbers of a disc that is off cannot be moved, but its size.
func _show_numbers(changed: Array[StringName]) -> void:
	var has_disc: bool = _has_disc_now()
	for key: StringName in _rows:
		var names: PackedStringArray = String(key).split("/")
		var section := StringName(names[0])
		var setting := StringName(names[1])
		var part: EditableConfig = biome.get(section)
		var row: LevelEditorBiomeSetting = _rows[key]
		row.visible = part != null and setting in part
		if not row.visible:
			continue
		row.show_setting(part, setting)
		row.is_changed = key in changed
		if DISC_SETTINGS.has(setting):
			row.get_slider().is_disabled = not has_disc
	if _has_disc.is_on != has_disc:
		_has_disc.is_on = has_disc


## Shows the kind of the sky's shape, and the design its shape is that of.
func _show_sky() -> void:
	var shape: SkyShapeConfig = biome.sky_shape
	_kind.picked_index = shape.get_kind() if shape != null else SkyShapeConfig.Kind.BANDS
	var names: PackedStringArray = [CUSTOM_DESIGN]
	var picked: int = 0
	var values: Dictionary = SkyShapeFormat.values_of(shape) if shape != null else {}
	for id: StringName in designs:
		if SkyShapeFormat.values_of(designs[id]) == values:
			picked = names.size()
		names.append(designs[id].resource_name)
	if _design.options != names:
		_design.options = names
	_design.picked_index = picked


func _has_disc_now() -> bool:
	return biome.sky_shape != null and biome.sky_shape.disc_radius > 0.0


func _on_section_picked(index: int) -> void:
	section_picked.emit(index as Section)


func _on_picker_colour_changed(colour: Color) -> void:
	colour_changed.emit(picked_colour, colour)


## A drag called off put the picker's colour back, and said nothing of it.
func _on_picker_drag_ended(is_kept: bool) -> void:
	if not is_kept:
		colour_changed.emit(picked_colour, _picker.colour)


func _on_put_back_pressed() -> void:
	colour_changed.emit(picked_colour, ColourPalette.of(saved).colours[picked_colour])


func _on_row_value_changed(value: float, section: StringName, setting: StringName) -> void:
	setting_changed.emit(section, setting, value)


## "Custom" is what a shape of no design is called, not a design to pick: the select goes
## back to what the sky is.
func _on_design_picked(index: int) -> void:
	if index == 0:
		_show_sky()
		return
	sky_design_picked.emit(designs.keys()[index - 1])


func _on_kind_picked(index: int) -> void:
	sky_kind_picked.emit(index as SkyShapeConfig.Kind)


func _on_has_disc_toggled(is_on: bool) -> void:
	setting_changed.emit(SKY_SHAPE, DISC_SIZE, new_disc_size if is_on else 0.0)


func _on_delete_no_pressed() -> void:
	_is_asking = false
	_show()


func _on_delete_yes_pressed() -> void:
	_is_asking = false
	delete_requested.emit()
