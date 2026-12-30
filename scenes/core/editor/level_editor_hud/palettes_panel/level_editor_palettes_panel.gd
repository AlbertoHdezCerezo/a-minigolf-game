class_name LevelEditorPalettesPanel
extends MarginContainer
## The palettes panel of the level editor: a browser panel of the palettes of its library,
## with the picked one beside the list, there to be changed. Each palette's picture is a
## small hole in its colours. A palette is made from the colours of its biome or as a copy
## of another, changed colour by colour and by name, saved and deleted here, through the
## library. A change starts a draft, kept in its status for each palette, so another one
## can be looked at meanwhile; a palette with such changes cannot be applied. It changes
## no biome: it says the palette to apply, and its owner applies it. It shows only while
## its status is open, and reads no key. EDIT-13, ARC-21.

## The person asked to copy the colours of [param palette] into the biome.
signal palette_applied(palette: ColourPalette)

const DETAILS: PackedScene = preload(
	"res://scenes/core/editor/level_editor_hud/palettes_panel/level_editor_palette_details.tscn"
)
## What a new palette is called, and a copy of one with no name.
const NEW_NAME: StringName = &"editor.palettes.new"

## The biome a new palette takes its colours from, and the one a palette is in use in.
## Without it a new palette has the colours a biome starts with.
@export var biome: BiomeConfig:
	set(value):
		_unwatch_biome()
		biome = value
		_watch_biome()
		_show_palettes()
## The biome the game shows, put back after the pictures are drawn. Given none, it is the
## biome above.
@export var shown_biome: BiomeConfig
## What it shows. Given none, it makes its own, open.
@export var status: LevelEditorDraftsStatus:
	set(value):
		status = value if value != null else _make_own_status()
		_drafts.status = status
		_show_status()

## Where its palettes are kept. Given none, the palettes of this device and of the game.
var library: ColourPaletteLibrary:
	set(value):
		library = value
		refresh()

## The palettes as they are kept, with the changes made to them here.
var _drafts := LevelEditorDrafts.new()
## The item of each palette listed, by its id.
var _items: Dictionary[StringName, LevelEditorPaletteBrowserItem] = {}
## The parts of the biome it listens to.
var _watched: Array[EditableConfig] = []
## Whether the pictures are about to be drawn.
var _is_drawing: bool = false

@onready var _browser: UiBrowserPanel = %Browser
@onready var _preview: LevelEditorHolePreview = %Preview
@onready var _details: LevelEditorPaletteDetails = DETAILS.instantiate()


func _ready() -> void:
	_drafts.changed.connect(_show_palettes)
	_browser.get_details().add_child(_details)
	_browser.nothing_picked_action_pressed.connect(_on_new_requested)
	_browser.item_copy_requested.connect(_on_item_copy_requested)
	_browser.item_delete_requested.connect(_on_item_delete_requested)
	_details.new_requested.connect(_on_new_requested)
	_details.apply_requested.connect(_on_apply_requested)
	_details.delete_requested.connect(_on_delete_requested)
	_details.save_requested.connect(_on_save_requested)
	_details.cancel_requested.connect(_on_cancel_requested)
	_browser.picked_name_typed.connect(_drafts.rename)
	_details.colour_picked.connect(_on_colour_picked)
	_details.colour_changed.connect(_on_colour_changed)
	# The library first: what its status says is shown with what the library keeps.
	if library == null:
		library = ColourPaletteLibrary.new()
	else:
		refresh()
	if status == null:
		status = _make_own_status()
	else:
		_show_status()


## Returns the browser that lists the palettes.
func get_browser() -> UiBrowserPanel:
	return _browser


## Returns what it shows of the picked palette.
func get_details() -> LevelEditorPaletteDetails:
	return _details


## Reads the palettes of its library again: after one was saved or deleted elsewhere.
func refresh() -> void:
	if not is_node_ready() or library == null:
		return
	_drafts.library = library
	_drafts.refresh()


func _show_status() -> void:
	if not is_node_ready():
		return
	_browser.status = status
	_show_palettes()


## Lists every palette kept and every one being made, each as it is being changed, and
## shows the picked one. An item is kept for as long as its palette is listed, so its
## picture is.
func _show_palettes() -> void:
	if not is_node_ready() or status == null or library == null:
		return
	visible = status.is_open
	var listed: Array[UiBrowserItem] = []
	var items: Dictionary[StringName, LevelEditorPaletteBrowserItem] = {}
	for id: StringName in _drafts.ids():
		var item: LevelEditorPaletteBrowserItem = _items.get(id)
		if item == null:
			item = LevelEditorPaletteBrowserItem.new(id)
		item.show_palette(
			_shown(id),
			_drafts.can_delete(id),
			_drafts.is_changed(id),
			_is_in_use(id),
			_drafts.count_changes(id)
		)
		items[id] = item
		listed.append(item)
	_items = items
	_browser.items = listed
	_show_picked()
	if status.is_open and not _is_drawing:
		# Once for all that changes in a frame, and after the preview's hole has its place.
		# A panel that is closed shows no picture: they are drawn when it opens.
		_is_drawing = true
		_draw_pictures.call_deferred()


func _show_picked() -> void:
	var id: StringName = status.picked_id
	if id not in _items:
		_details.palette = null
		return
	_details.saved = _drafts.kept(id)
	_details.is_changed = _drafts.is_changed(id)
	_details.picked_colour = status.picked_colour
	_details.problem = _drafts.problem_of(id)
	_details.palette = _shown(id)


## Draws the picture of each palette whose colours are not those of its picture: the hole
## of the preview under the biome with the palette's colours.
func _draw_pictures() -> void:
	_is_drawing = false
	# It may have been closed, or given a closed status, since the pictures were asked
	# for: a closed panel draws none, and so leaves the game's biome alone.
	if status == null or not status.is_open:
		return
	var is_drawn: bool = false
	for id: StringName in _items:
		var item: LevelEditorPaletteBrowserItem = _items[id]
		if item.needs_picture():
			var under: BiomeConfig = _biome_to_start_from()
			item.palette.apply_to(under)
			item.show_picture(_preview.draw_under(under))
			is_drawn = true
	if is_drawn:
		_preview.put_back(shown_biome if shown_biome != null else biome)


## Returns a biome to change apart from the one it is given: a copy of it, or one as a
## biome starts when it is given none.
func _biome_to_start_from() -> BiomeConfig:
	return (biome if biome != null else BiomeConfig.new()).copy()


## Returns the palette called [param id] as it is shown: with its changes not saved.
func _shown(id: StringName) -> ColourPalette:
	return _drafts.shown(id)


## Whether the biome has the colours of the palette called [param id], as it is kept.
func _is_in_use(id: StringName) -> bool:
	var kept: ColourPalette = _drafts.kept(id)
	return biome != null and kept != null and kept.matches(biome)


## Listens to the biome and to each of its parts, whose colours say which palette is in
## use. A part swapped is announced by the biome, and listened to in its turn.
func _watch_biome() -> void:
	if biome == null:
		return
	biome.changed.connect(_on_biome_changed)
	for section: StringName in BiomeFormat.SECTIONS:
		var part: EditableConfig = biome.get(section)
		if part != null:
			part.changed.connect(_show_palettes)
			_watched.append(part)


func _unwatch_biome() -> void:
	if biome == null:
		return
	biome.changed.disconnect(_on_biome_changed)
	for part: EditableConfig in _watched:
		part.changed.disconnect(_show_palettes)
	_watched.clear()


func _make_own_status() -> LevelEditorDraftsStatus:
	var own := LevelEditorDraftsStatus.new()
	own.is_open = true
	return own


func _on_biome_changed() -> void:
	_unwatch_biome()
	_watch_biome()
	_show_palettes()


func _on_new_requested() -> void:
	var draft := ColourPalette.of(biome if biome != null else _biome_to_start_from())
	draft.resource_name = tr(NEW_NAME)
	_drafts.start(draft)


func _on_apply_requested() -> void:
	var kept: ColourPalette = _drafts.kept(status.picked_id)
	palette_applied.emit(kept.copy())


func _on_colour_picked(key: StringName) -> void:
	status.picked_colour = key


func _on_colour_changed(key: StringName, colour: Color) -> void:
	_drafts.change(
		status.picked_id, func(palette: ColourPalette) -> void: palette.colours[key] = colour
	)


func _on_save_requested() -> void:
	_drafts.save(status.picked_id)


func _on_cancel_requested() -> void:
	_drafts.discard(status.picked_id)


func _on_delete_requested() -> void:
	_drafts.delete(status.picked_id)


func _on_item_copy_requested(id: StringName) -> void:
	_drafts.copy(id, tr(NEW_NAME))


## A delete from the list picks the palette, so the question is asked beside it.
func _on_item_delete_requested(id: StringName) -> void:
	status.picked_id = id
	_details.ask_to_delete()
