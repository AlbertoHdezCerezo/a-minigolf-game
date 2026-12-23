extends GdUnitTestSuite
## LevelEditorLevelsWindow: it lists levels as cards with whether they are ready, filters
## them by name, asks before deleting, asks what to do with unsaved changes, and closes on
## its button, on a click beside it and on Esc.

const TILESET: CourseTileset = preload("res://resources/core/tilesets/course_tiles.tres")
const READY_HOLE: String = "user://levels/ready_hole.json"
const BRIDGE: String = "user://levels/bridge.json"

var _window: LevelEditorLevelsWindow
var _asked: Array[String]


func before_test() -> void:
	_window = auto_free(LevelEditorLevelsWindow.new())
	add_child(_window)
	_asked = []
	_window.open_requested.connect(func(path: String) -> void: _asked.append("open " + path))
	_window.duplicate_requested.connect(func(path: String) -> void: _asked.append("copy " + path))
	_window.delete_requested.connect(func(path: String) -> void: _asked.append("delete " + path))
	_window.new_requested.connect(func() -> void: _asked.append("new"))
	_window.unsaved_answered.connect(func(answer: StringName) -> void: _asked.append(answer))
	_window.closed.connect(func() -> void: _asked.append("closed"))


func test_every_level_is_a_card_that_says_whether_it_is_ready() -> void:
	_window.open_window(_entries(), TILESET, BRIDGE)

	assert_bool(_window.visible).is_true()
	assert_str(_text("ready_hole", "Name")).is_equal("Ready hole")
	assert_str(_text("ready_hole", "Status")).is_equal("Ready")
	assert_str(_part("ready_hole", "Status").tooltip_text).is_equal(
		LevelEditorLevelsWindow.READY_HINT
	)
	assert_str(_text("bridge", "Status")).is_equal("Needs work")
	assert_str(_part("bridge", "Status").tooltip_text).contains("cup")
	assert_str(_text("bridge", "OpenNow")).is_equal("Open now")
	assert_object(_part("ready_hole", "OpenNow")).is_null()
	assert_str(_text("shipped", "Saved")).is_equal("Comes with the game")
	assert_str(_text("ready_hole", "Saved")).starts_with("Last saved: ")
	assert_str(_text("bridge", "Saved")).starts_with("Last saved: ")
	assert_str((_window.find_child("Count", true, false) as Label).text).is_equal(
		"3 levels · 1 ready"
	)
	assert_object(_window.find_child("New", true, false)).is_not_null()


func test_the_card_of_the_level_being_edited_says_it_has_unsaved_changes() -> void:
	_window.open_window(_entries(), TILESET, BRIDGE, true)

	assert_str(_text("bridge", "Saved")).starts_with("Unsaved changes · last saved: ")
	assert_str(_text("ready_hole", "Saved")).starts_with("Last saved: ")


func test_the_time_a_level_was_saved_reads_as_a_day_and_an_hour() -> void:
	assert_str(LevelEditorLevelsWindow.saved_text(1798051200, 0)).is_equal(
		"Last saved: 23 Dec, 18:40"
	)
	assert_str(LevelEditorLevelsWindow.saved_text(1798051200, 330)).is_equal(
		"Last saved: 24 Dec, 00:10"
	)


func test_the_count_says_how_many_levels_there_are_and_how_many_the_search_shows() -> void:
	assert_str(LevelEditorLevelsWindow.count_text(1, 1, 0)).is_equal("1 level · 0 ready")
	assert_str(LevelEditorLevelsWindow.count_text(5, 5, 4)).is_equal("5 levels · 4 ready")
	assert_str(LevelEditorLevelsWindow.count_text(2, 5, 4)).is_equal("2 of 5 levels · 4 ready")


func test_the_search_keeps_the_cards_whose_name_holds_the_text() -> void:
	_window.open_window(_entries(), TILESET, "")

	_search("BRID")

	assert_object(_card("bridge")).is_not_null()
	assert_object(_card("ready_hole")).is_null()
	assert_object(_card("New")).is_null()
	assert_object(_card("None")).is_null()
	assert_str((_window.find_child("Count", true, false) as Label).text).is_equal(
		"1 of 3 levels · 1 ready"
	)


func test_a_search_that_finds_nothing_says_so_and_opening_again_clears_it() -> void:
	_window.open_window(_entries(), TILESET, "")

	_search("no such level")
	assert_object(_card("None")).is_not_null()
	assert_object(_card("New")).is_null()
	_window.open_window(_entries(), TILESET, "")

	assert_object(_card("None")).is_null()
	assert_object(_card("New")).is_not_null()
	assert_object(_card("bridge")).is_not_null()


func test_the_cards_buttons_ask_for_their_level() -> void:
	_window.open_window(_entries(), TILESET, BRIDGE)

	_press("ready_hole", "Open")
	_press("ready_hole", "Duplicate")
	(_card("New") as BaseButton).pressed.emit()

	assert_array(_asked).is_equal(["open " + READY_HOLE, "copy " + READY_HOLE, "new"])
	assert_object(_part("bridge", "Open")).is_null()
	assert_object(_part("bridge", "Duplicate")).is_not_null()


func test_delete_asks_first_and_is_not_offered_for_shipped_or_open_levels() -> void:
	_window.open_window(_entries(), TILESET, BRIDGE)
	assert_object(_part("shipped", "Delete")).is_null()
	assert_object(_part("bridge", "Delete")).is_null()

	_press("ready_hole", "Delete")
	assert_array(_asked).is_empty()
	assert_bool(_window.is_asking()).is_true()
	assert_str((_window.find_child("Text", true, false) as Label).text).is_equal(
		"Delete “Ready hole”? This cannot be undone."
	)
	assert_str(_answer("Yes").text).is_equal("Delete")
	assert_bool(_answer("Discard").visible).is_false()
	_answer("Cancel").pressed.emit()
	assert_bool(_window.is_asking()).is_false()
	assert_array(_asked).is_empty()

	_press("ready_hole", "Delete")
	_answer("Yes").pressed.emit()

	assert_array(_asked).is_equal(["delete " + READY_HOLE])
	assert_bool(_window.is_asking()).is_false()


func test_a_new_list_of_levels_drops_the_question_about_deleting_one() -> void:
	_window.open_window(_entries(), TILESET, "")
	_press("ready_hole", "Delete")

	_window.show_levels(_entries(), TILESET, "")
	assert_bool(_window.is_asking()).is_false()
	_window.ask_about_unsaved("Bridge")
	_window.show_levels(_entries(), TILESET, "")

	assert_bool(_window.is_asking()).is_true()


func test_it_asks_what_to_do_with_changes_that_are_not_saved() -> void:
	_window.open_window(_entries(), TILESET, "")
	assert_bool(_window.is_asking()).is_false()

	_window.ask_about_unsaved("Bridge")
	assert_bool(_window.is_asking()).is_true()
	assert_str((_window.find_child("Text", true, false) as Label).text).is_equal(
		"Save changes to “Bridge” first?"
	)
	assert_str(_answer("Yes").text).is_equal("Save")
	assert_bool(_answer("Discard").visible).is_true()
	_answer("Discard").pressed.emit()
	assert_bool(_window.is_asking()).is_false()

	_window.ask_about_unsaved("Bridge", "Not saved: the disk is full.")
	assert_str((_window.find_child("Text", true, false) as Label).text).is_equal(
		"Not saved: the disk is full. Save changes to “Bridge” first?"
	)
	_answer("Yes").pressed.emit()
	_window.ask_about_unsaved("Bridge")
	_answer("Cancel").pressed.emit()

	assert_array(_asked).is_equal(["discard", "save", "cancel"])


func test_going_back_calls_off_a_question_before_it_closes_the_window() -> void:
	_window.open_window(_entries(), TILESET, "")
	_press("ready_hole", "Delete")

	_window.go_back()
	assert_bool(_window.is_asking()).is_false()
	assert_bool(_window.visible).is_true()
	assert_array(_asked).is_empty()
	_window.ask_about_unsaved("Bridge")
	_window.go_back()
	assert_bool(_window.visible).is_true()
	assert_array(_asked).is_equal(["cancel"])
	_window.go_back()

	assert_bool(_window.visible).is_false()
	assert_array(_asked).is_equal(["cancel", "closed"])


func test_closing_it_says_so_once() -> void:
	_window.open_window(_entries(), TILESET, "")

	(_window.find_child("Close", true, false) as BaseButton).pressed.emit()
	_window.close_window()

	assert_bool(_window.visible).is_false()
	assert_array(_asked).is_equal(["closed"])


func test_a_click_beside_the_window_closes_it_and_one_on_it_does_not() -> void:
	_window.open_window(_entries(), TILESET, "")
	var dialog: Control = _window.find_child("Dialog", true, false)

	var middle: Vector2 = dialog.get_global_rect().get_center()

	_click(middle)
	assert_bool(_window.visible).is_true()
	_click(Vector2(middle.x, dialog.get_global_rect().position.y - 10.0))

	assert_bool(_window.visible).is_false()
	assert_array(_asked).is_equal(["closed"])


func test_a_closed_line_is_cut_into_a_whole_number_of_even_dashes() -> void:
	var square := PackedVector2Array(
		[Vector2.ZERO, Vector2(10.0, 0.0), Vector2(10.0, 10.0), Vector2(0.0, 10.0)]
	)

	var dashes: Array[PackedVector2Array] = LevelEditorLevelsWindow.dashes_of(square, 4.5, 3.0)

	# 40 round: five dashes of 4.8 with 3.2 between them, in place of 5.33 of 4.5 and 3.
	assert_int(dashes.size()).is_equal(5)
	for dash: PackedVector2Array in dashes:
		var length: float = 0.0
		for index: int in dash.size() - 1:
			length += dash[index].distance_to(dash[index + 1])
		assert_float(length).is_equal_approx(4.8, 0.001)
	assert_that(dashes[0][0]).is_equal(Vector2.ZERO)
	# The second dash goes round the first corner.
	assert_array(dashes[1]).contains([Vector2(10.0, 0.0)])


func _entries() -> Array[LevelStore.Entry]:
	var ready := LevelData.new()
	ready.name = "Ready hole"
	ready.set_tile(0, Vector2i(0, 0), LevelTile.new(&"tee"))
	ready.set_tile(0, Vector2i(1, 0), LevelTile.new(&"cup"))
	var bridge := LevelData.new()
	bridge.name = "Bridge"
	bridge.set_tile(0, Vector2i(0, 0), LevelTile.new(&"tee"))
	var shipped := LevelData.new()
	shipped.name = "Shipped"
	return [
		_entry(READY_HOLE, ready, false),
		_entry(BRIDGE, bridge, false),
		_entry("res://resources/core/levels/shipped.json", shipped, true),
	]


func _entry(path: String, level: LevelData, is_shipped: bool) -> LevelStore.Entry:
	var entry := LevelStore.Entry.new()
	entry.path = path
	entry.level = level
	entry.is_shipped = is_shipped
	entry.saved_at = 1798051200
	return entry


## The card of the level in the file called [param file_name], or the card called so, or
## null: a card on its way out does not count.
func _card(file_name: String) -> Control:
	for card: Node in _window.find_child("Cards", true, false).get_children():
		if card.name == file_name and not card.is_queued_for_deletion():
			return card as Control
	return null


## The part called [param part] of a level's card, or null.
func _part(file_name: String, part: String) -> Control:
	return _card(file_name).find_child(part, true, false)


## The words of a part of a level's card: a line of text, or a chip.
func _text(file_name: String, part: String) -> String:
	var found: Control = _part(file_name, part)
	if found is Label:
		return (found as Label).text
	return (found.find_child("Words", true, false) as Label).text


func _press(file_name: String, button: String) -> void:
	(_part(file_name, button) as BaseButton).pressed.emit()


func _answer(answer: String) -> LevelEditorButton:
	return _window.find_child(answer, true, false)


func _search(text: String) -> void:
	var search: LineEdit = _window.find_child("Search", true, false)
	search.text = text
	search.text_changed.emit(text)


func _click(at: Vector2) -> void:
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = at
	press.global_position = at
	get_viewport().push_input(press, true)
