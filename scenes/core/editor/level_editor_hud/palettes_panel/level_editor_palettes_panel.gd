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
## What a new palette is called, and a copy of one.
const NEW_NAME: StringName = &"editor.palettes.new"
const COPY_NAME: StringName = &"editor.details.copy_name"
const NOT_SAVED: StringName = &"editor.details.not_kept"
const NOT_DELETED: StringName = &"editor.details.not_deleted"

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
@export var status: LevelEditorPalettesPanelStatus:
	set(value):
		if status != null:
			status.changed.disconnect(_show_palettes)
		status = value if value != null else _make_own_status()
		status.changed.connect(_show_palettes)
		_show_status()

## Where its palettes are kept. Given none, the palettes of this device and of the game.
var library: ColourPaletteLibrary:
	set(value):
		library = value
		refresh()

## The palettes as they are kept, by id, and the item of each palette listed.
var _kept: Dictionary[StringName, ColourPalette] = {}
var _items: Dictionary[StringName, LevelEditorPaletteBrowserItem] = {}
## The parts of the biome it listens to.
var _watched: Array[EditableConfig] = []
## Why the last save or delete failed, and of which palette.
var _problem: String = ""
var _problem_id: StringName = &""
## Whether the pictures are about to be drawn.
var _is_drawing: bool = false

@onready var _browser: UiBrowserPanel = %Browser
@onready var _preview: LevelEditorHolePreview = %Preview
@onready var _details: LevelEditorPaletteDetails = DETAILS.instantiate()


func _ready() -> void:
	_browser.get_details().add_child(_details)
	_browser.nothing_picked_action_pressed.connect(_on_new_requested)
	_browser.item_copy_requested.connect(_on_item_copy_requested)
	_browser.item_delete_requested.connect(_on_item_delete_requested)
	_details.new_requested.connect(_on_new_requested)
	_details.apply_requested.connect(_on_apply_requested)
	_details.delete_requested.connect(_on_delete_requested)
	_details.save_requested.connect(_on_save_requested)
	_details.cancel_requested.connect(_on_cancel_requested)
	_browser.picked_name_typed.connect(_on_name_typed)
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
	_kept.clear()
	for id: StringName in library.ids():
		var parsed: Parsed = library.read(id)
		if parsed.value == null:
			push_warning("The palette %s is left out: %s" % [id, parsed.error])
			continue
		_kept[id] = parsed.value
	_show_palettes()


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
	var ids: Array[StringName] = _kept.keys()
	for id: StringName in status.drafts:
		if id not in ids:
			ids.append(id)
	var listed: Array[UiBrowserItem] = []
	var items: Dictionary[StringName, LevelEditorPaletteBrowserItem] = {}
	for id: StringName in ids:
		var item: LevelEditorPaletteBrowserItem = _items.get(id)
		if item == null:
			item = LevelEditorPaletteBrowserItem.new(id)
		var kept: ColourPalette = _kept.get(id)
		var changed_count: int = _shown(id).differs_at(kept).size() if kept != null else 0
		item.show_palette(
			_shown(id), _can_delete(id), id in status.drafts, _is_in_use(id), changed_count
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
	_details.saved = _kept.get(id)
	_details.is_changed = id in status.drafts
	_details.picked_colour = status.picked_colour
	_details.problem = _problem if _problem_id == id else ""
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
	var copy := BiomeConfig.new()
	for section: StringName in BiomeFormat.SECTIONS:
		var part: EditableConfig = biome.get(section) if biome != null else null
		copy.set(section, part.duplicate() if part != null else BiomeFormat.new_part(section))
	return copy


## Returns the palette called [param id] as it is shown: with its changes not saved.
func _shown(id: StringName) -> ColourPalette:
	return status.drafts.get(id, _kept.get(id))


## Whether the biome has the colours of the palette called [param id], as it is kept.
func _is_in_use(id: StringName) -> bool:
	var kept: ColourPalette = _kept.get(id)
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


func _make_own_status() -> LevelEditorPalettesPanelStatus:
	var own := LevelEditorPalettesPanelStatus.new()
	own.is_open = true
	return own


## Returns an id for a new palette called [param title]: one no palette has, kept or
## being made.
func _free_id(title: String) -> StringName:
	var making: Array[StringName] = status.drafts.keys()
	return library.free_id(title, making)


## Starts a palette called [param title] with the colours of [param from]: a draft, until
## it is first saved.
func _start(title: String, from: ColourPalette) -> void:
	var draft: ColourPalette = from.copy()
	draft.resource_name = title
	var id: StringName = _free_id(title)
	status.set_draft(id, draft)
	status.picked_id = id


## Whether the palette called [param id] can be deleted: it is saved on this device, or
## was never saved and is only its changes. One that comes with the game stays.
func _can_delete(id: StringName) -> bool:
	return library.is_saved(id) or id not in _kept


## Returns the palette called [param id] to change: its changes not saved, or a copy of
## it as it is kept, for its first change.
func _draft_of(id: StringName) -> ColourPalette:
	if id in status.drafts:
		return status.drafts[id]
	return _kept[id].copy()


## Keeps [param draft] as the changes of the palette called [param id]. One changed back
## to what is kept has no changes left.
func _keep_draft(id: StringName, draft: ColourPalette) -> void:
	var kept: ColourPalette = _kept.get(id)
	var is_as_kept: bool = (
		kept != null and kept.resource_name == draft.resource_name and kept.colours == draft.colours
	)
	if is_as_kept:
		status.drop_draft(id)
	else:
		status.set_draft(id, draft)


func _on_biome_changed() -> void:
	_unwatch_biome()
	_watch_biome()
	_show_palettes()


func _on_new_requested() -> void:
	_start(tr(NEW_NAME), ColourPalette.of(biome if biome != null else _biome_to_start_from()))


func _on_apply_requested() -> void:
	palette_applied.emit(_kept[status.picked_id].copy())


func _on_name_typed(id: StringName, text: String) -> void:
	var draft: ColourPalette = _draft_of(id)
	draft.resource_name = text
	_keep_draft(id, draft)


func _on_colour_picked(key: StringName) -> void:
	status.picked_colour = key


func _on_colour_changed(key: StringName, colour: Color) -> void:
	var draft: ColourPalette = _draft_of(status.picked_id)
	draft.colours[key] = colour
	_keep_draft(status.picked_id, draft)


## Returns the words of [param failure], one of the NOT texts, with why it happened.
func _why(failure: StringName, error: Error) -> String:
	return tr(failure).format({reason = error_string(error)})


func _on_save_requested() -> void:
	var id: StringName = status.picked_id
	var error: Error = library.save(id, status.drafts[id])
	_problem_id = id
	_problem = "" if error == OK else _why(NOT_SAVED, error)
	if error == OK:
		_kept[id] = status.drafts[id]
		status.drop_draft(id)
	else:
		_show_palettes()


## A palette that was never saved is gone with its changes.
func _on_cancel_requested() -> void:
	var id: StringName = status.picked_id
	_problem = ""
	if id not in _kept:
		status.picked_id = &""
	status.drop_draft(id)


func _on_delete_requested() -> void:
	var id: StringName = status.picked_id
	# One never saved is only its changes.
	var error: Error = library.delete(id) if library.is_saved(id) else OK
	_problem_id = id
	_problem = "" if error == OK else _why(NOT_DELETED, error)
	if error != OK:
		_show_palettes()
		return
	status.picked_id = &""
	status.drop_draft(id)
	refresh()


## A copy from the list is of the palette as it shows there, with its changes not saved.
func _on_item_copy_requested(id: StringName) -> void:
	var shown: ColourPalette = _shown(id)
	var title: String = shown.resource_name.strip_edges()
	var copy_title: String = tr(COPY_NAME).format({name = title})
	_start(copy_title if not title.is_empty() else tr(NEW_NAME), shown)


## A delete from the list picks the palette, so the question is asked beside it.
func _on_item_delete_requested(id: StringName) -> void:
	status.picked_id = id
	_details.ask_to_delete()
