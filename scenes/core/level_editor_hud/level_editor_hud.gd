class_name LevelEditorHud
extends UiRoot
## What the level editor draws over its view, and the root of its UI: controls of the UI
## library over the sky, in the dense theme of the tools, with no panel behind them. At
## the top left it has the biome and the layers, at the top the level's name, at the top
## right whether the level is saved with undo, redo, save and play, at the right the
## tools, and at the bottom left how the level is looked at. It shows what it is told
## and asks for what the person presses; whoever owns it decides what to do, and listens
## to its parts for what is theirs. Its tip names every control in it. Its spaces are
## steps of its theme. A tool for the desktop: it keeps no safe area, and given no
## settings it makes its own at their defaults. ARC-21, ARC-20.

## The person asked to undo the last change.
signal undo_requested
## The person asked to do again the change last undone.
signal redo_requested
## The person asked to save the level.
signal save_requested
## The person asked to play the level.
signal play_requested
## The person picked the biome at [param index].
signal biome_picked(index: int)
## The person asked to change the picked biome.
signal biome_edit_requested
## The person asked for a new biome.
signal biome_new_requested

## What the save state says of a level with no change to save, and of one with some.
const SAVED: String = "Saved"
const NOT_SAVED: String = "Not saved"
## What goes between the two parts of the save state.
const JOIN: String = " · "

## Whether there is a change to undo.
@export var can_undo: bool = false:
	set(value):
		can_undo = value
		_show()
## Whether there is a change to do again.
@export var can_redo: bool = false:
	set(value):
		can_redo = value
		_show()
## Whether the level has no change that is not saved.
@export var is_saved: bool = true:
	set(value):
		is_saved = value
		_show()
## The file the level is saved in, when it has one.
@export var file_name: String = "":
	set(value):
		file_name = value
		_show()

## The names of the biomes to pick from.
@export var biomes: PackedStringArray = []:
	set(value):
		biomes = value
		_show()
## The sky of each biome, shown beside its name.
@export var biome_skies: Array[Gradient] = []:
	set(value):
		biome_skies = value
		_show()
## The biome of the level.
@export var picked_biome: int = 0:
	set(value):
		picked_biome = value
		_show()

@onready var _top_left: VBoxContainer = %TopLeft
@onready var _top: HBoxContainer = %Top
@onready var _right: HBoxContainer = %Right
@onready var _bottom_left: VBoxContainer = %BottomLeft
@onready var _biome: UiSelect = %Biome
@onready var _biome_edit: UiIconButton = %BiomeEdit
@onready var _biome_new: UiIconButton = %BiomeNew
@onready var _top_right: HBoxContainer = %TopRight
@onready var _save_state: UiChip = %SaveState
@onready var _undo: UiIconButton = %Undo
@onready var _redo: UiIconButton = %Redo
@onready var _save: UiIconButton = %Save
@onready var _play: UiIconButton = %Play
@onready var _tooltip: UiTooltip = %Tooltip


func _ready() -> void:
	if settings == null:
		# The tools have no settings screen: given none, the HUD makes its own, which
		# builds its theme.
		settings = UiSettings.new()
	else:
		super()
	_place()
	_undo.pressed.connect(undo_requested.emit)
	_redo.pressed.connect(redo_requested.emit)
	_save.pressed.connect(save_requested.emit)
	_play.pressed.connect(play_requested.emit)
	_biome.picked.connect(_on_biome_picked)
	_biome_edit.pressed.connect(biome_edit_requested.emit)
	_biome_new.pressed.connect(biome_new_requested.emit)
	UiTooltip.connect_all_in(self, _tooltip)
	get_tree().node_added.connect(_on_tree_node_added)
	_show()


## Returns the level's name at the top.
func get_level_name() -> LevelEditorName:
	return %LevelName


## Returns the layers at the top left.
func get_layers() -> LevelEditorLayerStack:
	return %Layers


## Returns the tools at the right.
func get_tools() -> LevelEditorTools:
	return %Tools


## Returns how the level is looked at, at the bottom left.
func get_view_controls() -> LevelEditorViewControls:
	return %ViewControls


## Puts its places a large space from the sides of the screen, with the usual space
## between what is in them. Each is anchored to its side and grows away from it.
func _place() -> void:
	if ui_theme == null or ui_theme.scales == null:
		return
	var scales: UiScalesConfig = ui_theme.scales
	var side: float = scales.space_xl
	var top: float = scales.space_lg
	for place: BoxContainer in [_top_left, _top, _top_right, _right, _bottom_left]:
		place.add_theme_constant_override(&"separation", scales.space_md)
	_set_offsets(_top_left, side, top)
	_set_offsets(_top, 0.0, top)
	_set_offsets(_top_right, -side, top)
	_set_offsets(_right, -side, 0.0)
	_set_offsets(_bottom_left, side, -side)


func _set_offsets(place: Control, x: float, y: float) -> void:
	place.offset_left = x
	place.offset_right = x
	place.offset_top = y
	place.offset_bottom = y


func _show() -> void:
	if not is_node_ready():
		return
	_undo.is_disabled = not can_undo
	_redo.is_disabled = not can_redo
	var state: String = SAVED if is_saved else NOT_SAVED
	_save_state.text = state if file_name.is_empty() else state + JOIN + file_name
	_save_state.tone = UiChip.Tone.POSITIVE if is_saved else UiChip.Tone.DANGER
	if _biome.options != biomes:
		_biome.options = biomes
	if _biome.swatches != biome_skies:
		_biome.swatches = biome_skies
	_biome.picked_index = picked_biome
	_biome_edit.is_disabled = biomes.is_empty()


## Has the tip name a control that comes later: a layer's row, a tool, its options.
func _on_tree_node_added(node: Node) -> void:
	if node is UiPressable and is_ancestor_of(node):
		_tooltip.follow(node as UiPressable)


func _on_biome_picked(index: int) -> void:
	picked_biome = index
	biome_picked.emit(index)
