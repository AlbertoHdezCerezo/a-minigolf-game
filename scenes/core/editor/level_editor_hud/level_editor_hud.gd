class_name LevelEditorHud
extends UiRoot
## What the level editor draws over its view, and the root of its UI: controls of the UI
## library over the sky, in the dense theme of the tools, with no panel behind them. At the top
## left it has the biome of the level, which opens the biomes panel under it, and from there
## the palettes panel in its place: one browser panel at a time, so the one of the picked tool
## is hidden meanwhile, and closes it by opening, or by a press on its tool, picked already or
## not; at the left the layers under the buttons of their hints, at the top the level's name,
## at the top right whether the level is saved with undo, redo, save and play, at the right the
## tools, and at the bottom left how the level is looked at. It shows what it is told and asks
## for what the person presses; whoever owns it decides what to do, and listens to its parts
## for what is theirs. Between its two panels it is the one that wires: the palette a person
## applies goes to the biome picked in the biomes panel. A browser panel under it is a card
## with colours of its own, the same over every sky: it gives each one the inks that read on
## the card, not the ones for the sky. Its tip names every control in it. Its spaces are steps
## of its theme. A tool for the desktop: it keeps no safe area, and given no settings it makes
## its own at their defaults. ARC-21, ARC-20, EDIT-13.

## The person asked to undo the last change.
signal undo_requested
## The person asked to do again the change last undone.
signal redo_requested
## The person asked to save the level.
signal save_requested
## The person asked to play the level.
signal play_requested
## The person asked for the level to have the biome called [param id].
signal biome_used(id: StringName)
## The biome of the level is now [param biome]: another one, or the same with changes
## not saved, to show as they are made.
signal biome_changed(biome: BiomeConfig)

## What the save state says of a level with no change to save, and of one with some.
const SAVED: StringName = &"editor.hud.saved"
const NOT_SAVED: StringName = &"editor.hud.not_saved"
## What goes between the two parts of the save state.
const JOIN: String = " · "
## What the biome's button says when the level's biome is not one there is.
const NO_BIOME: StringName = &"editor.hud.biome"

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
## Why the level could not be saved, said in place of its saved state.
@export var problem: String = "":
	set(value):
		problem = value
		_show()

## The id of the biome of the level.
@export var biome_id: StringName = &"":
	set(value):
		biome_id = value
		if is_node_ready():
			_biomes.used_id = value
		_show()

## The browser panels under it: its own two, and any that comes later, as the tiles.
var _cards: Array[UiBrowserPanel] = []
## What its two panels show. Both start closed.
var _biomes_status := LevelEditorBiomesPanelStatus.new()
var _palettes_status := LevelEditorDraftsStatus.new()

@onready var _top_left: VBoxContainer = %TopLeft
@onready var _left: VBoxContainer = %Left
@onready var _top: HBoxContainer = %Top
@onready var _right: HBoxContainer = %Right
@onready var _bottom_left: VBoxContainer = %BottomLeft
@onready var _biome_row: HBoxContainer = %BiomeRow
@onready var _biome: UiButton = %Biome
@onready var _panels: HBoxContainer = %Panels
@onready var _biomes: LevelEditorBiomesPanel = %BiomesPanel
@onready var _palettes: LevelEditorPalettesPanel = %PalettesPanel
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
	_cards = [_biomes.get_browser(), _palettes.get_browser()]
	_show_cards()
	_biomes.status = _biomes_status
	_biomes_status.changed.connect(_show)
	_palettes_status.changed.connect(_show)
	_palettes.status = _palettes_status
	_biome.pressed.connect(_on_biome_pressed)
	_biomes.biome_used.connect(_on_biome_used)
	# Before it is told the level's biome, so the first one is said too.
	_biomes.level_biome_changed.connect(_on_level_biome_changed)
	_biomes.used_id = biome_id
	_biomes.palettes_requested.connect(_on_palettes_requested)
	_palettes.palette_applied.connect(_on_palette_applied)
	get_tools().picked.connect(_on_tool_pressed)
	get_tools().pressed_again.connect(_on_tool_pressed)
	UiTooltip.connect_all_in(self, _tooltip)
	get_tree().node_added.connect(_on_tree_node_added)
	_show()


func _build() -> void:
	super()
	_show_cards()


## Returns the level's name at the top.
func get_level_name() -> LevelEditorName:
	return %LevelName


## Returns the buttons over the layers that show and hide their hints.
func get_layer_hints() -> LevelEditorLayerHintToggles:
	return %LayerHints


## Returns the layers at the left.
func get_layers() -> LevelEditorLayerStack:
	return %Layers


## Returns the tools at the right.
func get_tools() -> LevelEditorTools:
	return %Tools


## Returns how the level is looked at, at the bottom left.
func get_view_controls() -> LevelEditorViewControls:
	return %ViewControls


## Returns the biomes panel, under the biome of the level.
func get_biomes_panel() -> LevelEditorBiomesPanel:
	return %BiomesPanel


## Returns the biome of the level, as it shows: with its changes not saved. None, when
## it is not one there is.
func get_level_biome() -> BiomeConfig:
	return _biomes.get_level_biome()


## Returns the palettes panel, which takes the place of the biomes panel.
func get_palettes_panel() -> LevelEditorPalettesPanel:
	return %PalettesPanel


## Puts its places a large space from the sides of the screen, with the usual space
## between what is in them. Each is anchored to its side and grows away from it.
func _place() -> void:
	if ui_theme == null or ui_theme.scales == null:
		return
	var scales: UiScalesConfig = ui_theme.scales
	var side: float = scales.space_xl
	var top: float = scales.space_lg
	var places: Array[BoxContainer] = [_top_left, _left, _top, _top_right, _right, _bottom_left]
	for place: BoxContainer in places + [_biome_row]:
		place.add_theme_constant_override(&"separation", scales.space_md)
	_set_offsets(_top_left, side, top)
	# The panels drop under the biome's button.
	_set_offsets(_panels, side, top + scales.control_md + scales.space_md)
	_set_offsets(_left, side, 0.0)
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
	var state: String = tr(SAVED if is_saved else NOT_SAVED)
	if not file_name.is_empty():
		state += JOIN + file_name
	_save_state.text = state if problem.is_empty() else problem
	_save_state.tone = UiChip.Tone.POSITIVE if is_saved else UiChip.Tone.DANGER
	var biome: BiomeConfig = _biomes.get_level_biome()
	var title: String = biome.resource_name if biome != null else ""
	_biome.text = title if not title.is_empty() else tr(NO_BIOME)
	_biome.gradient = biome.sky_gradient() if biome != null else null
	# One browser panel at a time: the one of the picked tool, as the tiles, is out of
	# the way while the biomes or the palettes are open. The rest of the HUD stays.
	var is_browsing: bool = _biomes_status.is_open or _palettes_status.is_open
	get_tools().get_options().visible = not (is_browsing and _has_tool_card())
	# The palettes are reached from the biomes, so they keep its button on too.
	_biome.is_on = is_browsing


## Gives every browser panel the theme for the colour of a card, when a card has colours
## of its own: what is on it is read on the card, whatever the sky behind.
func _show_cards() -> void:
	if ui_theme == null or ui_theme.card == null or theme == null:
		return
	var card: UiSurfaceConfig = ui_theme.card
	var card_theme: Theme = theme_over(card.own_background) if card.has_own_colours else null
	for panel: UiBrowserPanel in _cards:
		if is_instance_valid(panel):
			panel.theme = card_theme


## Has the tip name a control that comes later: a layer's row, a tool, its options. A
## browser panel that comes later is given the inks of a card, and takes the place of the
## one that is open each time it shows.
func _on_tree_node_added(node: Node) -> void:
	if node is UiPressable and is_ancestor_of(node):
		_tooltip.follow(node as UiPressable)
	if node is UiBrowserPanel and is_ancestor_of(node) and node not in _cards:
		var panel := node as UiBrowserPanel
		_cards.append(panel)
		panel.visibility_changed.connect(_on_tool_card_visibility_changed.bind(panel))
		_show_cards()


## The button opens the biomes panel and closes it. From the palettes panel it goes back
## to the biomes.
func _on_biome_pressed() -> void:
	if _palettes_status.is_open:
		_palettes_status.is_open = false
		_biomes_status.is_open = true
	else:
		_biomes_status.is_open = not _biomes_status.is_open


## Whether the options of the picked tool show a browser panel.
func _has_tool_card() -> bool:
	var options: Control = get_tools().get_options()
	for panel: UiBrowserPanel in _cards:
		if is_instance_valid(panel) and options.is_ancestor_of(panel):
			if _shows_under(panel, options):
				return true
	return false


## Whether [param control] and all that holds it up to [param top] are told to show.
func _shows_under(control: Control, top: Control) -> bool:
	var node: Node = control
	while node != top and node != null:
		var item: CanvasItem = node as CanvasItem
		if item != null and not item.visible:
			return false
		node = node.get_parent()
	return true


## A tool pressed may show a browser panel of its own, once whoever owns the tools has
## shown its options: the biomes and the palettes then make room for it. The tool already
## picked counts too, as its panel may be out of the way.
func _on_tool_pressed(_index: int) -> void:
	_make_room_for_the_tool.call_deferred()


func _make_room_for_the_tool() -> void:
	# A browser panel that shows now closes the open one.
	get_tools().get_options().visible = true
	_show()


## The biomes and the palettes make room for the browser panel of a tool: it opened, or
## its tool was pressed. One shut while out of the way leaves the options free to show.
func _on_tool_card_visibility_changed(panel: UiBrowserPanel) -> void:
	if panel.is_visible_in_tree():
		_biomes_status.is_open = false
		_palettes_status.is_open = false
	else:
		_show()


func _on_biome_used(id: StringName) -> void:
	biome_id = id
	biome_used.emit(id)


func _on_level_biome_changed(biome: BiomeConfig) -> void:
	# The palettes panel puts the level's biome back after its pictures.
	_palettes.shown_biome = biome
	_show()
	biome_changed.emit(biome)


## The palettes panel takes the place of the biomes panel, on the biome picked there.
func _on_palettes_requested() -> void:
	_palettes.biome = _biomes.get_picked_biome()
	_biomes_status.is_open = false
	_palettes_status.is_open = true


## The palette goes to the biome picked in the biomes panel, which shows again.
func _on_palette_applied(palette: ColourPalette) -> void:
	_biomes.apply_palette(palette)
	_palettes_status.is_open = false
	_biomes_status.is_open = true
