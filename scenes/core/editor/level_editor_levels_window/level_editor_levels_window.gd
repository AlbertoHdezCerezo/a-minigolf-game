class_name LevelEditorLevelsWindow
extends UiWindow
## The window of the level editor that lists every level, the game's and the ones saved on
## this device, in a browser panel: the last saved first, then the game's, then a card for
## a new one. Each card has a picture of its level, drawn from its file. The level on
## screen has the ring of the picked one, and a level with changes not saved in its tab has
## a dot. Each can be copied, and one saved on this device deleted, after a question: its
## [member library] does both, and the window stays open. Asked to open one, it says so and
## closes. EDIT-18, ARC-21.

## The person asked to open the level called [param id].
signal level_requested(id: StringName)
## The person asked for a new level.
signal new_requested
## What was saved on this device of the level called [param id] is deleted.
signal level_deleted(id: StringName)

## The card that makes a new level. Its id is one no file can have.
const NEW: StringName = &"+"
const NEW_TITLE: StringName = &"editor.tabs.new"
const NEW_NOTE: StringName = &"editor.levels.new_note"
const NEW_PICTURE: Texture2D = preload(
	"res://scenes/core/editor/level_editor_levels_window/new_level.svg"
)
## The size of a picture, in pixels: as its place on a card, for a dense screen.
const PICTURE_SIZE: Vector2i = Vector2i(524, 322)
## What the question says is lost, with the level named in the gap: the level, or what was
## changed in one of the game's.
const DELETE_FOR_GOOD: StringName = &"editor.levels.delete_for_good"
const DELETE_OWN_VERSION: StringName = &"editor.levels.delete_own_version"
const DELETE_CHANGES: StringName = &"editor.levels.delete_changes"
## What a copy of a level is called, after the level in the gap.
const COPY_NAME: StringName = &"editor.details.copy_name"
## What is said of a copy or a delete that failed, with the reason in the gap.
const NOT_KEPT: StringName = &"editor.details.not_kept"
const NOT_DELETED: StringName = &"editor.details.not_deleted"
## How long after a copy another press asks for none. The cards move to make room for the
## copy, so the second press of a double click is on another level.
const COPY_PAUSE_MSEC: int = 500

## Where the levels are kept.
var library: HoleLibrary
## The biome the game shows, put back after a picture is drawn.
var shown_biome: BiomeConfig

var _biomes := BiomeLibrary.new()
## The item of each level listed, by its id.
var _items: Dictionary[StringName, LevelEditorLevelBrowserItem] = {}
## The open ones with changes not saved.
var _changed_ids: Array[StringName] = []
## The ones whose picture is still to be looked at, and drawn if it is not as they are.
var _to_draw: Array[LevelEditorLevelBrowserItem] = []
## The level the question is about.
var _asked_id: StringName = &""
## When a copy may be asked for again, by the engine's clock.
var _next_copy_msec: int = 0

@onready var _browser: UiBrowserPanel = %Browser
@onready var _preview: LevelEditorHolePreview = %Preview
@onready var _problem: Label = %Problem
@onready var _question: UiWindow = %DeleteQuestion
@onready var _question_words: Label = %DeleteWords
@onready var _keep: UiButton = %DeleteNo
@onready var _delete: UiButton = %DeleteYes


func _ready() -> void:
	super()
	_browser.item_picked.connect(_on_item_picked)
	_browser.item_pressed_again.connect(_on_item_picked)
	_browser.item_copy_requested.connect(_on_item_copy_requested)
	_browser.item_delete_requested.connect(_on_item_delete_requested)
	_keep.pressed.connect(_question.close)
	_delete.pressed.connect(_on_delete_pressed)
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


## Lists the levels as their files are now, with no problem to tell, and nothing searched
## unless it is open already. [param shown_id] is the one on screen, or empty, and
## [param changed_ids] the open ones with changes not saved.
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
	if not is_open():
		_browser.status.search_input = ""
	_problem.hide()
	_changed_ids = changed_ids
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


## The copy is of the level as it is saved, as its card shows it. It is listed first, so the
## list shows its start.
func _on_item_copy_requested(id: StringName) -> void:
	if not is_open() or Time.get_ticks_msec() < _next_copy_msec:
		return
	var untitled: String = tr(COPY_NAME).format({name = tr(LevelEditorLevelBrowserItem.UNTITLED)})
	_list_after(library.duplicate(id, tr(COPY_NAME), untitled), NOT_KEPT)
	_browser.scroll_to_start()
	_next_copy_msec = Time.get_ticks_msec() + COPY_PAUSE_MSEC


func _on_item_delete_requested(id: StringName) -> void:
	if not is_open():
		return
	_asked_id = id
	var words: StringName = DELETE_OWN_VERSION if library.is_shipped(id) else DELETE_FOR_GOOD
	var item: LevelEditorLevelBrowserItem = _items[id]
	_question_words.text = tr(words).format({name = item.title})
	if item.is_changed:
		_question_words.text += " " + tr(DELETE_CHANGES)
	# Its card has the colours of this one.
	_question.content_theme = content_theme
	_question.open()


## A second press while the question fades away deletes nothing more.
func _on_delete_pressed() -> void:
	if not _question.is_open():
		return
	_question.close()
	var error: Error = library.delete(_asked_id)
	_list_after(error, NOT_DELETED)
	if error == OK:
		level_deleted.emit(_asked_id)


## Lists the levels again after a copy or a delete, and says [param failure] with the reason
## when [param error] is one.
func _list_after(error: Error, failure: StringName) -> void:
	list_levels(_browser.status.picked_id, _changed_ids)
	if error != OK:
		_problem.text = tr(failure).format({reason = error_string(error)})
		_problem.show()
