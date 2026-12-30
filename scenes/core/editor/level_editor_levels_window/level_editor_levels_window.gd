class_name LevelEditorLevelsWindow
extends UiWindow
## The window of the level editor that lists every level, the game's and the ones saved on
## this device, in a browser panel: the last saved first, then the game's, then a card for
## a new one. Each card has a picture of its level, drawn from its file. The level on
## screen has the ring of the picked one, and a level with changes not saved in its tab has
## a dot. It opens none: it says which one is asked for and closes. EDIT-18, ARC-21.

## The person asked to open the level called [param id].
signal level_requested(id: StringName)
## The person asked for a new level.
signal new_requested

## The card that makes a new level. Its id is one no file can have.
const NEW: StringName = &"+"
const NEW_TITLE: StringName = &"editor.tabs.new"
const NEW_NOTE: StringName = &"editor.levels.new_note"
const NEW_PICTURE: Texture2D = preload(
	"res://scenes/core/editor/level_editor_levels_window/new_level.svg"
)
## The size of a picture, in pixels: as its place on a card, for a dense screen.
const PICTURE_SIZE: Vector2i = Vector2i(524, 322)

## Where the levels are kept.
var library: HoleLibrary
## The biome the game shows, put back after a picture is drawn.
var shown_biome: BiomeConfig

var _biomes := BiomeLibrary.new()
## The item of each level listed, by its id.
var _items: Dictionary[StringName, LevelEditorLevelBrowserItem] = {}
## The ones whose picture is still to be looked at, and drawn if it is not as they are.
var _to_draw: Array[LevelEditorLevelBrowserItem] = []

@onready var _browser: UiBrowserPanel = %Browser
@onready var _preview: LevelEditorHolePreview = %Preview


func _ready() -> void:
	super()
	_browser.item_picked.connect(_on_item_picked)
	_browser.item_pressed_again.connect(_on_item_picked)
	closed.connect(_to_draw.clear)


## Draws one picture a frame, so a long list does not hold the editor up.
func _process(_delta: float) -> void:
	while not _to_draw.is_empty():
		var item: LevelEditorLevelBrowserItem = _to_draw.pop_front()
		var biome: BiomeConfig = _biome_of(item.hole)
		if biome != null and item.needs_picture(biome):
			_preview.show_hole(item.hole)
			item.show_picture(_preview.draw_under(biome, PICTURE_SIZE), biome)
			_preview.put_back(shown_biome)
			return


## Lists the levels as their files are now, with nothing searched. [param shown_id] is the
## one on screen, or empty, and [param changed_ids] the open ones with changes not saved.
func list_levels(shown_id: StringName, changed_ids: Array[StringName]) -> void:
	var listed: Array[LevelEditorLevelBrowserItem] = []
	for id: StringName in library.ids():
		var parsed: Parsed = library.read(id)
		if parsed.value == null:
			push_warning("The level %s is left out: %s" % [id, parsed.error])
			continue
		# A level listed before keeps its item, so its picture shows until it is drawn anew.
		var item: LevelEditorLevelBrowserItem = _items.get(id)
		if item == null:
			item = LevelEditorLevelBrowserItem.new(id)
		var hole: HoleData = parsed.value
		item.show_level(hole, library.saved_at(id), id == shown_id, id in changed_ids)
		listed.append(item)
	listed.sort_custom(_comes_before)
	_items.clear()
	var items: Array[UiBrowserItem] = []
	for item: LevelEditorLevelBrowserItem in listed:
		_items[item.id] = item
		items.append(item)
	items.append(_new_level_item())
	_browser.items = items
	_browser.status.search_input = ""
	_browser.status.picked_id = shown_id
	_to_draw.assign(listed)


func _new_level_item() -> UiBrowserItem:
	var item := UiBrowserItem.new()
	item.id = NEW
	item.title = tr(NEW_TITLE)
	item.note = NEW_NOTE
	item.picture = NEW_PICTURE
	item.is_counted = false
	return item


## The last saved first. The game's were never saved, so they are last, by their ids.
func _comes_before(a: LevelEditorLevelBrowserItem, b: LevelEditorLevelBrowserItem) -> bool:
	if a.saved_at != b.saved_at:
		return a.saved_at > b.saved_at
	return String(a.id) < String(b.id)


## The biome [param hole] shows in: as in the game, the default one when it has none, or
## one that is not there.
func _biome_of(hole: HoleData) -> BiomeConfig:
	var parsed: Parsed = _biomes.read(hole.biome)
	if parsed.value == null:
		parsed = _biomes.read(BiomeLibrary.DEFAULT)
	return parsed.value


## Closes first: a new level takes the keyboard for its name. While the window fades away its
## cards are still there to press, and a second press asks for nothing more.
func _on_item_picked(id: StringName) -> void:
	if not is_open():
		return
	close()
	if id == NEW:
		new_requested.emit()
	else:
		level_requested.emit(id)
