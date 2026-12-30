class_name LevelEditorBiomesPanel
extends MarginContainer
## The biomes panel of the level editor: a browser panel of the biomes of its library,
## with the picked one beside the list, there to be changed. Each biome's picture is a
## small hole under it, and the picked one has a larger one in the shape of the game's
## screen. A biome is made from the level's or as a copy of another, changed
## colour by colour, in the shape of its sky, in its disc, in its light and by name, saved
## and deleted here, through the library. A change starts a draft, kept in its status for
## each biome, so another one can be looked at meanwhile; a biome with such changes cannot
## be given to the level. It changes no level: it says the biome to use, and its owner
## tells it which one the level has. That one it says again whenever it is another biome
## or has changes, so the level shows them as they are made. It shows only while its
## status is open, and reads no key. EDIT-13, ARC-21.

## The person asked for the level to have the biome called [param id].
signal biome_used(id: StringName)
## The biome the level has is now [param biome]: another one, or the same with its
## changes not saved, to show as they are made. None, when it is not one of the library.
signal level_biome_changed(biome: BiomeConfig)
## The person asked for the palettes, to take the colours of the picked biome from one.
signal palettes_requested

const DETAILS: PackedScene = preload(
	"res://scenes/core/editor/level_editor_hud/biomes_panel/level_editor_biome_details.tscn"
)
## What a new biome is called, and a copy of one with no name.
const NEW_NAME: StringName = &"editor.biomes.new"

## The id of the biome the level has: the one in use, and the one a new biome starts as.
@export var used_id: StringName = &"":
	set(value):
		used_id = value
		_show_biomes()
## What it shows. Given none, it makes its own, open.
@export var status: LevelEditorBiomesPanelStatus:
	set(value):
		status = value if value != null else _make_own_status()
		_drafts.status = status
		_show_status()

## Where its biomes are kept. Given none, the biomes of this device and of the game.
var library: BiomeLibrary:
	set(value):
		library = value
		refresh()
## Where the sky designs a biome can start from are kept. Given none, the game's and the
## ones of this device.
var sky_designs: SkyShapeLibrary:
	set(value):
		sky_designs = value
		_read_designs()

## The biomes as they are kept, with the changes made to them here.
var _drafts := LevelEditorDrafts.new()
## The item of each biome listed, by its id.
var _items: Dictionary[StringName, LevelEditorBiomeBrowserItem] = {}
## The sky designs, by id.
var _designs: Dictionary[StringName, SkyShapeConfig] = {}
## The biome it last said the level has, and what it was called then.
var _level_biome: BiomeConfig
var _level_title: String = ""
## Whether the pictures are about to be drawn.
var _is_drawing: bool = false
## The picture of the picked biome in the shape of the game's screen, and the biome and
## the settings it was last drawn with.
var _screen: ImageTexture = ImageTexture.new()
var _screen_id: StringName = &""
var _screen_drawn: Dictionary = {}

@onready var _browser: UiBrowserPanel = %Browser
@onready var _preview: LevelEditorHolePreview = %Preview
@onready var _details: LevelEditorBiomeDetails = DETAILS.instantiate()


func _ready() -> void:
	_drafts.changed.connect(_show_biomes)
	_browser.get_details().add_child(_details)
	_details.screen = _screen
	_browser.nothing_picked_action_pressed.connect(_on_new_requested)
	_browser.item_copy_requested.connect(_on_item_copy_requested)
	_browser.item_delete_requested.connect(_on_item_delete_requested)
	_browser.picked_name_typed.connect(_drafts.rename)
	_details.new_requested.connect(_on_new_requested)
	_details.use_requested.connect(_on_use_requested)
	_details.delete_requested.connect(_on_delete_requested)
	_details.save_requested.connect(_on_save_requested)
	_details.cancel_requested.connect(_on_cancel_requested)
	_details.palettes_requested.connect(palettes_requested.emit)
	_details.section_picked.connect(_on_section_picked)
	_details.colour_picked.connect(_on_colour_picked)
	_details.colour_changed.connect(_on_colour_changed)
	_details.setting_changed.connect(_change_setting)
	_details.sky_kind_picked.connect(_on_sky_kind_picked)
	_details.sky_design_picked.connect(_on_sky_design_picked)
	if sky_designs == null:
		sky_designs = SkyShapeLibrary.new()
	else:
		_read_designs()
	# The library first: what its status says is shown with what the library keeps.
	if library == null:
		library = BiomeLibrary.new()
	else:
		refresh()
	if status == null:
		status = _make_own_status()
	else:
		_show_status()


## Returns the browser that lists the biomes.
func get_browser() -> UiBrowserPanel:
	return _browser


## Returns what it shows of the picked biome.
func get_details() -> LevelEditorBiomeDetails:
	return _details


## Returns the biome the level has, as it shows: with its changes not saved. None, when
## it is not one of the library.
func get_level_biome() -> BiomeConfig:
	return _shown(used_id)


## Returns the picked biome, as it shows: with its changes not saved. None, when none is
## picked.
func get_picked_biome() -> BiomeConfig:
	return _shown(status.picked_id) if status != null else null


## Gives the picked biome the colours of [param palette], as a change not saved.
func apply_palette(palette: ColourPalette) -> void:
	_drafts.change(status.picked_id, palette.apply_to)


## Reads the biomes of its library again: after one was saved or deleted elsewhere.
func refresh() -> void:
	if not is_node_ready() or library == null:
		return
	_drafts.library = library
	_drafts.refresh()


func _read_designs() -> void:
	if not is_node_ready() or sky_designs == null:
		return
	_designs.clear()
	for id: StringName in sky_designs.ids():
		var parsed: Parsed = sky_designs.read(id)
		if parsed.value == null:
			push_warning("The sky design %s is left out: %s" % [id, parsed.error])
			continue
		_designs[id] = parsed.value
	_details.designs = _designs


func _show_status() -> void:
	if not is_node_ready():
		return
	_browser.status = status
	_show_biomes()


## Lists every biome kept and every one being made, each as it is being changed, and
## shows the picked one. An item is kept for as long as its biome is listed, so its
## picture is.
func _show_biomes() -> void:
	if not is_node_ready() or status == null or library == null:
		return
	visible = status.is_open
	var listed: Array[UiBrowserItem] = []
	var items: Dictionary[StringName, LevelEditorBiomeBrowserItem] = {}
	for id: StringName in _drafts.ids():
		var item: LevelEditorBiomeBrowserItem = _items.get(id)
		if item == null:
			item = LevelEditorBiomeBrowserItem.new(id)
		item.show_biome(
			_shown(id),
			_can_delete(id),
			_drafts.is_changed(id),
			id == used_id,
			_drafts.count_changes(id)
		)
		items[id] = item
		listed.append(item)
	_items = items
	_browser.items = listed
	_show_picked()
	_say_level_biome()
	if status.is_open and not _is_drawing:
		# Once for all that changes in a frame, and after the preview's hole has its place.
		# A panel that is closed shows no picture: they are drawn when it opens.
		_is_drawing = true
		_draw_pictures.call_deferred()


func _show_picked() -> void:
	var id: StringName = status.picked_id
	if id not in _items:
		_details.biome = null
		return
	_details.saved = _drafts.kept(id)
	_details.is_changed = _drafts.is_changed(id)
	_details.is_in_use = id == used_id
	_details.picked_section = status.picked_section as LevelEditorBiomeDetails.Section
	_details.picked_colour = status.picked_colour
	_details.problem = _drafts.problem_of(id)
	_details.biome = _shown(id)


## Says the biome the level has when it is another one than last said, or called another
## name: its settings changed in place are shown by whoever shows it already.
func _say_level_biome() -> void:
	var level: BiomeConfig = get_level_biome()
	var title: String = level.resource_name if level != null else ""
	if level == _level_biome and title == _level_title:
		return
	_level_biome = level
	_level_title = title
	level_biome_changed.emit(level)


## Draws the picture of each biome that is not as its picture shows it: the hole of the
## preview under it. The game is then left showing the level's biome again.
func _draw_pictures() -> void:
	_is_drawing = false
	# It may have been closed, or given a closed status, since the pictures were asked
	# for: a closed panel draws none, and so leaves the game's biome alone.
	if status == null or not status.is_open:
		return
	var is_drawn: bool = false
	for id: StringName in _items:
		var item: LevelEditorBiomeBrowserItem = _items[id]
		if item.needs_picture():
			item.show_picture(_preview.draw_under(item.biome))
			is_drawn = true
	if _draw_screen() or is_drawn:
		_preview.put_back(get_level_biome())


## Draws the picked biome in the shape of the game's screen, when it is another biome or
## not as it was last drawn. Returns whether it drew.
func _draw_screen() -> bool:
	var id: StringName = status.picked_id
	if id not in _items:
		return false
	var picked: BiomeConfig = _items[id].biome
	var values: Dictionary = BiomeFormat.values_of(picked)
	if id == _screen_id and values == _screen_drawn:
		return false
	_screen_id = id
	_screen_drawn = values
	var image: Image = _preview.draw_under(picked, LevelEditorBiomeDetails.game_screen_size())
	if image != null and not image.is_empty():
		_screen.set_image(image)
	return true


## Returns the biome called [param id] as it is shown: with its changes not saved.
func _shown(id: StringName) -> BiomeConfig:
	return _drafts.shown(id)


func _make_own_status() -> LevelEditorBiomesPanelStatus:
	var own := LevelEditorBiomesPanelStatus.new()
	own.is_open = true
	return own


## Whether the biome called [param id] can be deleted: not the one the level has.
func _can_delete(id: StringName) -> bool:
	return id != used_id and _drafts.can_delete(id)


## Gives the picked biome [param shape] as the shape of its sky, as a change not saved.
func _reshape(shape: SkyShapeConfig) -> void:
	# A design's name is its own, not the biome's sky's.
	shape.resource_name = ""
	_drafts.change(
		status.picked_id,
		func(biome: BiomeConfig) -> void: biome.set_value(BiomeFormat.SKY_SHAPE, shape)
	)


func _on_new_requested() -> void:
	var level: BiomeConfig = get_level_biome()
	var draft: BiomeConfig = (level if level != null else BiomeConfig.new()).copy()
	draft.resource_name = tr(NEW_NAME)
	_drafts.start(draft)


func _on_use_requested() -> void:
	biome_used.emit(status.picked_id)


func _on_section_picked(section: LevelEditorBiomeDetails.Section) -> void:
	status.picked_section = section


func _on_colour_picked(key: StringName) -> void:
	status.picked_colour = key


func _on_colour_changed(key: StringName, colour: Color) -> void:
	_change_setting(ColourPalette.section_of(key), ColourPalette.setting_of(key), colour)


func _change_setting(section: StringName, setting: StringName, value: Variant) -> void:
	var edit := func(biome: BiomeConfig) -> void:
		var part: EditableConfig = biome.get(section)
		part.set_value(setting, value)
	_drafts.change(status.picked_id, edit)


## The sky keeps what its new kind of shape shares with the old one.
func _on_sky_kind_picked(kind: SkyShapeConfig.Kind) -> void:
	var shape: SkyShapeConfig = get_picked_biome().sky_shape
	if shape == null:
		_reshape(SkyShapeFactory.of_kind(kind))
	elif shape.get_kind() != kind:
		_reshape(SkyShapeFactory.as_kind(shape, kind))


func _on_sky_design_picked(id: StringName) -> void:
	var design: SkyShapeConfig = _designs[id].duplicate()
	_reshape(design)


func _on_save_requested() -> void:
	_drafts.save(status.picked_id)


func _on_cancel_requested() -> void:
	_drafts.discard(status.picked_id)


func _on_delete_requested() -> void:
	_drafts.delete(status.picked_id)


func _on_item_copy_requested(id: StringName) -> void:
	_drafts.copy(id, tr(NEW_NAME))


## A delete from the list picks the biome, so the question is asked beside it.
func _on_item_delete_requested(id: StringName) -> void:
	status.picked_id = id
	_details.ask_to_delete()
