class_name UiBrowserPanel
extends VBoxContainer
## A panel to browse a set of things and pick one: tiles, biomes, levels. On a card that
## keeps the press from what is behind it, it has five areas: a line to search on and the
## filters; the starred items as a column at the left, whatever is searched, each with a
## bin that takes its star away, in the panels whose items can be starred; the items
## themselves as pictures, each with a star; the picked item large at the right, with a
## slot under it that its owner fills with the item's options, in the panels that have
## details; and the keys that go with it at the bottom, shown where there is a keyboard.
## It draws what its status says, and writes to it only what the person does. It reads no
## key, and lights each key while its owner says its action is held. It knows nothing of
## what the items are. ARC-21, PLAT-11.

## The person picked the item called [param id].
signal item_picked(id: StringName)
## The person pressed, in the list, the item called [param id], which is picked already.
signal item_pressed_again(id: StringName)
## The person pressed the button it shows while no item is picked.
signal nothing_picked_action_pressed
## The player asked, in the list, for a copy of the item called [param id], or to delete
## it. Neither picks it, and the panel does neither: whoever listens does.
signal item_copy_requested(id: StringName)
signal item_delete_requested(id: StringName)
## The player typed [param text] as the new name of the picked item, called [param id].
## The panel renames nothing: whoever listens does.
signal picked_name_typed(id: StringName, text: String)

## The picture of an item, and the key of a shortcut.
const THUMBNAIL: PackedScene = preload("res://lib/ui/components/ui_thumbnail.tscn")
const KEY_HINT: PackedScene = preload("res://lib/ui/components/ui_key_hint.tscn")
## The property of an item the search looks in.
const SEARCHED: StringName = &"title"
## The space after a shortcut, before the next.
const SHORTCUT_GAP: float = 10.0
## How thick the lines between its areas are.
const DIVIDER_WIDTH: float = 1.0
## What it shows. Given none, it makes its own, open.
@export var status: UiBrowserPanelStatus:
	set(value):
		if status != null:
			status.changed.disconnect(_show_status)
		status = value if value != null else _make_own_status()
		status.changed.connect(_show_status)
		_show_status()
## What each filter is called, by its tag, in the order they are listed. The filter that
## shows every item is added before them.
@export var filters: Dictionary[StringName, String] = {}:
	set(value):
		filters = value
		_show_filters()
## Whether it shows the picked item large at the right, with the slot for its options.
## Without it the items take that room.
@export var has_details: bool = true:
	set(value):
		has_details = value
		_show_details()
## Whether each item has its name and its note under its picture in the list, as a card.
## Such an item also has its buttons to copy and delete it, and its mark of changes not
## kept. Without it an item is its picture alone, with its name as a tip. The starred
## items stay pictures.
@export var has_names: bool = false:
	set(value):
		has_names = value
		_show_items()
## Whether it is on a card of its own. Without it whatever it is on is its card, as a window.
@export var has_card: bool = true:
	set(value):
		has_card = value
		_show_card()
## Whether the name of the picked item can be changed: it has a pencil, which puts a line
## to type in place of the name.
@export var can_rename_picked: bool = false:
	set(value):
		can_rename_picked = value
		_show_status()
## Whether the name of the picked item, with its state, comes before its picture and not
## after it.
@export var has_names_first: bool = false:
	set(value):
		has_names_first = value
		_show_details()
@export_group("Sizes")
## The size of each item in the list: of its picture, and of its name and note if shown.
@export var cell_size: Vector2 = Vector2(72.0, 72.0):
	set(value):
		cell_size = value
		_show_sizes()
## How many columns the items have beside the picked item. Without details, as many as
## fit.
@export_range(1, 12, 1) var columns_beside_details: int = 3:
	set(value):
		columns_beside_details = value
		_show_details()
## The least room the list of items takes: its columns and its bar wide, and as tall as
## the rows it shows before it scrolls.
@export var list_size: Vector2 = Vector2(244.0, 232.0):
	set(value):
		list_size = value
		_show_sizes()
## Whether the picked item's picture shows over its details. Without it the details show
## the item their own way.
@export var has_picked_picture: bool = true:
	set(value):
		has_picked_picture = value
		_show_sizes()
## How tall the picture of the picked item is, in the details.
@export_range(32.0, 512.0, 1.0, "suffix:px") var picked_picture_height: float = 104.0:
	set(value):
		picked_picture_height = value
		_show_sizes()
@export_group("")
## Whether its items can be starred, and the starred ones show at the left. Without it
## no item has a star.
@export var has_starred: bool = true:
	set(value):
		has_starred = value
		_show_starred()
## The keys that go with it, listed at the bottom.
@export var shortcuts: Array[UiShortcut] = []:
	set(value):
		shortcuts = value
		_show_shortcuts()
## The actions held now: the shortcut of each has its key lit.
@export var held_actions: Array[StringName] = []:
	set(value):
		held_actions = value
		_show_held()

@export_group("Words")
## What the search line shows while it holds nothing.
@export var search_hint: String = "ui.browser.search":
	set(value):
		search_hint = value
		_show_words()
## What the filter that shows every item is called.
@export var every_filter_label: String = "ui.browser.every_filter":
	set(value):
		every_filter_label = value
		_show_filters()
## What it says while the search and the filter leave no item, and the words of the
## button that shows them all again.
@export var empty_note: String = "ui.browser.empty":
	set(value):
		empty_note = value
		_show_words()
@export var empty_action: String = "ui.browser.show_all":
	set(value):
		empty_action = value
		_show_words()
## What it says at its top right of how many items it has, with the number in the gap
## called count, and of how many of them the search and the filter leave, with that number in
## the gap called found. Each is a key with a plural. Without them it says neither.
@export var count_words: String = "":
	set(value):
		count_words = value
		_show_status()
@export var found_words: String = "":
	set(value):
		found_words = value
		_show_status()
## What it says, in a few words and in a quieter line, while no item is picked.
@export var nothing_picked_title: String = "ui.browser.nothing_picked":
	set(value):
		nothing_picked_title = value
		_show_words()
@export var nothing_picked_note: String = "":
	set(value):
		nothing_picked_note = value
		_show_words()
## The words of the button it shows while no item is picked. Without them it has none.
@export var nothing_picked_action: String = "":
	set(value):
		nothing_picked_action = value
		_show_words()
## The tip of the empty cell it shows while no item is starred.
@export var nothing_starred_hint: String = "":
	set(value):
		nothing_starred_hint = value
		_show_words()

## The items to pick from, in the order they are listed.
var items: Array[UiBrowserItem] = []:
	set(value):
		items = value
		_show_items()

## The picture of each item listed, in the order of the items, and its small one among
## the starred.
var _cells: Array[UiThumbnail] = []
var _starred_cells: Array[UiThumbnail] = []
## The item whose name is being typed, or none.
var _renamed_id: StringName = &""
## The key of each shortcut, in the order of the shortcuts.
var _keys: Array[UiKeyHint] = []

@onready var _card: UiPanel = %Card
@onready var _search: UiSearchField = %Search
@onready var _filters: UiChoice = %Filters
@onready var _count: Label = %Count
@onready var _areas: HBoxContainer = %Areas
@onready var _starred_area: Control = %Starred
@onready var _star_icon: UiIcon = %StarIcon
@onready var _starred: UiGridList = %StarredItems
@onready var _none_starred: UiPressable = %NoneStarred
@onready var _scroll: UiScrollArea = %Scroll
@onready var _grid: UiGridList = %Items
@onready var _details_area: Control = %DetailsArea
@onready var _nothing_picked: UiBlankSlate = %NothingPicked
@onready var _picked: Control = %Picked
@onready var _picked_picture: UiPicture = %PickedPicture
@onready var _picked_name: Label = %PickedName
@onready var _name_row: UiNameRow = _picked_name.get_parent()
@onready var _picked_note: Label = %PickedNote
@onready var _picked_state: UiChip = %PickedState
@onready var _picked_field: UiTextField = %PickedField
@onready var _rename: UiIconButton = %Rename
@onready var _keep_name: UiIconButton = %KeepName
@onready var _give_up_name: UiIconButton = %GiveUpName
@onready var _details: Control = %Details
@onready var _shortcuts: HBoxContainer = %Shortcuts


func _ready() -> void:
	# A panel lets a press through: this one is a menu over what is behind it, so it
	# keeps it.
	_card.mouse_filter = MOUSE_FILTER_STOP
	_search.text_edited.connect(_on_search_text_edited)
	_filters.picked.connect(_on_filters_picked)
	_rename.pressed.connect(start_renaming)
	_picked_field.submitted.connect(_on_picked_field_submitted)
	_picked_field.cancelled.connect(_stop_renaming)
	_picked_field.add_companion(_keep_name)
	_picked_field.add_companion(_give_up_name)
	_keep_name.pressed.connect(_picked_field.keep)
	_give_up_name.pressed.connect(_picked_field.give_up)
	_grid.picked.connect(_on_item_picked)
	_grid.pressed_again.connect(_on_item_pressed_again)
	_grid.empty_action_pressed.connect(_on_grid_empty_action_pressed)
	_starred.picked.connect(_on_item_picked)
	_nothing_picked.action_pressed.connect(nothing_picked_action_pressed.emit)
	_areas.draw.connect(_draw_dividers)
	_areas.sort_children.connect(_areas.queue_redraw)
	_show_words()
	_show_sizes()
	_show_card()
	_show_details()
	_show_starred()
	_show_filters()
	# The pictures first: showing a status reads them.
	_show_items()
	if status == null:
		status = _make_own_status()
	_show_shortcuts()


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED:
		_show_theme()


## Returns the slot under the picked item, which the owner fills with the item's options.
## It shows only while an item is picked, and only in a panel that has details.
func get_details() -> Control:
	return _details


## Returns the picture of the item at [param index] of the items.
func get_cell(index: int) -> UiThumbnail:
	return _cells[index]


## Returns the small picture, among the starred, of the item at [param index] of the
## items.
func get_starred_cell(index: int) -> UiThumbnail:
	return _starred_cells[index]


## Returns the key of the shortcut at [param index] of the shortcuts.
func get_key(index: int) -> UiKeyHint:
	return _keys[index]


## Shows the list from its first item.
func scroll_to_start() -> void:
	_scroll.scroll_vertical = 0


func _show_words() -> void:
	if not is_node_ready():
		return
	_search.placeholder = search_hint
	_grid.empty_note = empty_note
	_grid.empty_action = empty_action
	_nothing_picked.title = nothing_picked_title
	_nothing_picked.note = nothing_picked_note
	_nothing_picked.action_label = nothing_picked_action
	_none_starred.hint = nothing_starred_hint


func _show_card() -> void:
	if not is_node_ready():
		return
	_card.opacity = 1.0 if has_card else 0.0
	_card.has_padding = has_card


func _show_details() -> void:
	if not is_node_ready():
		return
	_details_area.visible = has_details
	_picked.move_child(_picked_picture, 1 if has_names_first else 0)
	_scroll.size_flags_horizontal = SIZE_FILL if has_details else SIZE_EXPAND_FILL
	_grid.columns = columns_beside_details if has_details else 0
	_areas.queue_redraw()


func _show_sizes() -> void:
	if not is_node_ready():
		return
	_grid.cell_size = cell_size
	_scroll.custom_minimum_size = list_size
	_picked_picture.custom_minimum_size.y = picked_picture_height
	_picked_picture.visible = has_picked_picture


func _show_starred() -> void:
	if not is_node_ready():
		return
	_starred_area.visible = has_starred
	for cell: UiThumbnail in _cells:
		cell.can_be_marked = has_starred
	_areas.queue_redraw()


func _show_filters() -> void:
	if not is_node_ready():
		return
	var words: PackedStringArray = [every_filter_label]
	words.append_array(PackedStringArray(filters.values()))
	_filters.options = words
	# With no filter to pick, the one that shows everything says nothing.
	_filters.visible = not filters.is_empty()
	_show_status()


## Makes the pictures of each item. Only what the items are does: a pick, a star or a
## search keeps the pictures.
func _show_items() -> void:
	if not is_node_ready():
		return
	while _cells.size() > items.size():
		for cell: UiThumbnail in [_cells.pop_back(), _starred_cells.pop_back()]:
			cell.get_parent().remove_child(cell)
			cell.queue_free()
	while _cells.size() < items.size():
		var cell: UiThumbnail = THUMBNAIL.instantiate()
		cell.can_be_marked = has_starred
		_grid.add_child(cell)
		cell.marked.connect(_on_cell_marked.bind(cell))
		cell.copy_requested.connect(_on_cell_asked.bind(cell, item_copy_requested))
		cell.delete_requested.connect(_on_cell_asked.bind(cell, item_delete_requested))
		var starred_cell: UiThumbnail = THUMBNAIL.instantiate()
		starred_cell.can_be_removed = true
		_starred.add_child(starred_cell)
		starred_cell.removed.connect(_on_starred_cell_removed.bind(starred_cell))
		_cells.append(cell)
		_starred_cells.append(starred_cell)
	for index: int in items.size():
		for cell: UiThumbnail in [_cells[index], _starred_cells[index]]:
			cell.hint = items[index].title
			cell.picture = items[index].picture
		var item: UiBrowserItem = items[index]
		_cells[index].title = item.title if has_names else ""
		_cells[index].note = item.note if has_names else ""
		_cells[index].can_be_copied = has_names and item.can_be_copied
		_cells[index].can_be_deleted = has_names and item.can_be_deleted
		_cells[index].is_changed = has_names and item.is_changed
	_show_status()


## Shows what the status says: whether it is open, the words and the filter, the items
## they leave, the stars and the picked item.
func _show_status() -> void:
	if not is_node_ready() or status == null or _cells.size() != items.size():
		return
	visible = status.is_open
	_search.text = status.search_input
	_filters.picked_index = filters.keys().find(status.filter_tag) + 1
	var listed: Array = (
		Filter
		. filter(
			items,
			[
				FuzzySearchCriterion.new(status.search_input, SEARCHED),
				FilterCriterion.new(status.filter_tag, _passes_filter),
			]
		)
	)
	for index: int in items.size():
		var is_starred: bool = items[index].id in status.starred_ids
		_cells[index].visible = items[index] in listed
		_cells[index].is_marked = is_starred
		_starred_cells[index].visible = is_starred
	_none_starred.visible = not _starred_cells.any(_is_shown)
	_show_count(listed)
	_show_picked()


## Says how many items there are, or how many of them are [param listed].
func _show_count(listed: Array) -> void:
	_count.visible = not count_words.is_empty()
	if not _count.visible:
		return
	var total: int = items.filter(_is_counted).size()
	var found: int = listed.filter(_is_counted).size()
	var words: String = count_words if found == total else found_words
	_count.text = tr_n(words, words, total).format({count = total, found = found})


func _show_picked() -> void:
	var index: int = _find(status.picked_id)
	_grid.picked_index = index
	_starred.picked_index = index
	_nothing_picked.visible = index < 0
	_picked.visible = index >= 0
	if index < 0:
		_picked_picture.texture = null
		_renamed_id = &""
		return
	# The line to type in stays while the same item is picked, whatever else changes.
	var is_renaming: bool = can_rename_picked and _renamed_id == status.picked_id
	_renamed_id = status.picked_id if is_renaming else &""
	_picked_name.visible = not is_renaming
	_rename.visible = can_rename_picked and not is_renaming
	_picked_field.visible = is_renaming
	_keep_name.visible = is_renaming
	_give_up_name.visible = is_renaming
	_picked_picture.texture = items[index].picture
	var item: UiBrowserItem = items[index]
	_picked_name.text = item.title
	# Its row places it again: it is as wide as its words.
	_name_row.queue_sort()
	# Its state is a tag at the right of its name, and then its note says no more.
	_picked_state.visible = not item.state.is_empty()
	_picked_state.text = item.state
	_picked_state.tone = UiChip.Tone.POSITIVE if item.is_state_positive else UiChip.Tone.PLAIN
	_picked_note.text = item.note
	_picked_note.visible = item.state.is_empty() and not item.note.is_empty()


## Puts a line in place of the name of the picked item, with the name in it to type
## over.
func start_renaming() -> void:
	var index: int = _find(status.picked_id)
	if index < 0 or not can_rename_picked:
		return
	_renamed_id = status.picked_id
	_picked_field.text = items[index].title
	_show_picked()
	_picked_field.start_typing()


func _stop_renaming() -> void:
	_renamed_id = &""
	_show_picked()


## A name left empty, or as it was, is not a new name.
func _on_picked_field_submitted(text: String) -> void:
	var id: StringName = _renamed_id
	var index: int = _find(id)
	_stop_renaming()
	var typed: String = text.strip_edges()
	if index < 0 or typed.is_empty() or typed == items[index].title:
		return
	picked_name_typed.emit(id, typed)


## Makes a key and its words for each shortcut.
func _show_shortcuts() -> void:
	if not is_node_ready():
		return
	for child: Node in _shortcuts.get_children():
		_shortcuts.remove_child(child)
		child.queue_free()
	_keys.clear()
	for shortcut: UiShortcut in shortcuts:
		var key: UiKeyHint = KEY_HINT.instantiate()
		key.key = shortcut.key
		_shortcuts.add_child(key)
		_keys.append(key)
		var words := Label.new()
		words.theme_type_variation = UiThemeConfig.CAPTION
		words.text = shortcut.words
		_shortcuts.add_child(words)
		var gap := Control.new()
		gap.custom_minimum_size.x = SHORTCUT_GAP
		gap.mouse_filter = MOUSE_FILTER_IGNORE
		_shortcuts.add_child(gap)
	_show_held()
	_show_theme()


func _show_held() -> void:
	if not is_node_ready():
		return
	for index: int in _keys.size():
		_keys[index].is_lit = shortcuts[index].action in held_actions


## Shows the keys only where there is a keyboard, and the star in the quiet ink.
func _show_theme() -> void:
	if not is_node_ready():
		return
	_shortcuts.visible = UiThemeConfig.has_keyboard_in(self) and not shortcuts.is_empty()
	_star_icon.self_modulate = UiThemeConfig.ink_in(self, UiThemeConfig.INK_QUIET)
	_areas.queue_redraw()


## Draws a hairline in the middle of the gap between each two of its areas.
func _draw_dividers() -> void:
	var ink: Color = UiThemeConfig.ink_in(self, UiThemeConfig.INK_FAINT)
	var before: Control = null
	for child: Node in _areas.get_children():
		var area: Control = child as Control
		if not area.visible:
			continue
		if before != null:
			var middle: float = (before.position.x + before.size.x + area.position.x) / 2.0
			var line := Rect2(middle - DIVIDER_WIDTH / 2.0, 0.0, DIVIDER_WIDTH, _areas.size.y)
			_areas.draw_rect(line, ink)
		before = area


func _make_own_status() -> UiBrowserPanelStatus:
	var own := UiBrowserPanelStatus.new()
	own.is_open = true
	return own


func _passes_filter(item: UiBrowserItem, tag: StringName) -> bool:
	return tag == UiBrowserPanelStatus.NO_FILTER or tag in item.tags


func _is_counted(item: UiBrowserItem) -> bool:
	return item.is_counted


func _is_shown(cell: UiThumbnail) -> bool:
	return cell.visible


## Returns where the item called [param id] is among the items, or -1.
func _find(id: StringName) -> int:
	for index: int in items.size():
		if items[index].id == id:
			return index
	return -1


func _on_search_text_edited(text: String) -> void:
	status.search_input = text


## The filter that shows every item comes first, before those it was given.
func _on_filters_picked(index: int) -> void:
	var tags: Array[StringName] = [UiBrowserPanelStatus.NO_FILTER]
	tags.append_array(filters.keys())
	status.filter_tag = tags[index]


## A pick among the items or among the starred: both list every item, in the same order.
func _on_item_picked(index: int) -> void:
	var id: StringName = items[index].id
	status.picked_id = id
	item_picked.emit(id)


func _on_item_pressed_again(index: int) -> void:
	item_pressed_again.emit(items[index].id)


func _on_grid_empty_action_pressed() -> void:
	status.search_input = ""
	status.filter_tag = UiBrowserPanelStatus.NO_FILTER


func _on_cell_marked(is_marked: bool, cell: UiThumbnail) -> void:
	status.set_starred(items[_cells.find(cell)].id, is_marked)


func _on_cell_asked(cell: UiThumbnail, asked: Signal) -> void:
	asked.emit(items[_cells.find(cell)].id)


func _on_starred_cell_removed(cell: UiThumbnail) -> void:
	status.set_starred(items[_starred_cells.find(cell)].id, false)
