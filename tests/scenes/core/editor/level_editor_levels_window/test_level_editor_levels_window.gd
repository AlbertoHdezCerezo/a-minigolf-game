extends GdUnitTestSuite
## LevelEditorLevelsWindow: it lists every level, the last saved first, then the game's,
## then a card for a new one, and says which is asked for as it closes. It saves a
## copy and stays open, and deletes only after a yes. What the pictures show is checked by
## eye. EDIT-18, ARC-21.

const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")
const UiRootFixture := preload("res://tests/lib/ui/components/ui_root_fixture.gd")
const WINDOW: PackedScene = preload(
	"res://scenes/core/editor/level_editor_levels_window/level_editor_levels_window.tscn"
)
const SHIPPED: String = "user://test_level_editor_levels_window/shipped"
const SAVED: String = "user://test_level_editor_levels_window/saved"

var _window: LevelEditorLevelsWindow
var _browser: UiBrowserPanel
var _asked: Array[StringName] = []


func before_test() -> void:
	_asked = []
	_put(SHIPPED, &"windmill", "Windmill")
	_put(SHIPPED, &"canal", "Canal")
	_put(SAVED, &"moon_pond", "Moon Pond")
	# With time, so the window is still there while it fades away.
	var root: UiRoot = auto_free(UiRootFixture.make(true))
	add_child(root)
	root.size = get_viewport().get_visible_rect().size
	_window = WINDOW.instantiate()
	_window.library = HoleLibrary.new(PackedStringArray([SHIPPED, SAVED]))
	root.add_child(_window)
	_browser = _window.get_node("%Browser")
	_window.level_requested.connect(func(id: StringName) -> void: _asked.append(id))
	_window.new_requested.connect(func() -> void: _asked.append(&"a new one"))
	_window.level_deleted.connect(func(id: StringName) -> void: _asked.append("deleted " + id))


func after_test() -> void:
	for folder: String in [SHIPPED, SAVED]:
		for file: String in DirAccess.get_files_at(folder):
			DirAccess.remove_absolute(folder.path_join(file))
		DirAccess.remove_absolute(folder)
	DirAccess.remove_absolute(SHIPPED.get_base_dir())


func test_the_saved_come_first_then_the_games_then_a_card_for_a_new_one() -> void:
	_window.list_levels(&"", [])

	assert_array(_titles()).is_equal(["Moon Pond", "Canal", "Windmill", "New level"])


func test_the_card_for_a_new_one_is_not_counted_as_a_level() -> void:
	_window.list_levels(&"", [])

	assert_str((_browser.get_node("%Count") as Label).text).is_equal("3 levels")


func test_the_level_on_screen_is_the_picked_one_and_one_with_changes_is_marked() -> void:
	_window.list_levels(&"canal", [&"moon_pond"])

	assert_str(_browser.status.picked_id).is_equal("canal")
	assert_str(_browser.items[1].note).is_equal("Open now · comes with the game")
	assert_bool(_browser.items[0].is_changed).is_true()
	assert_bool(_browser.items[1].is_changed).is_false()


func test_listed_again_it_has_the_new_levels_and_forgets_the_search() -> void:
	_window.list_levels(&"", [])
	_browser.status.search_input = "canal"
	_put(SHIPPED, &"arch", "Arch")

	_window.list_levels(&"", [])

	assert_array(_titles()).contains(["Arch"])
	assert_str(_browser.status.search_input).is_empty()


func test_a_file_that_is_no_level_is_left_out() -> void:
	var file: FileAccess = FileAccess.open(SAVED.path_join("broken.json"), FileAccess.WRITE)
	file.store_string("not a level")
	file.close()

	_window.list_levels(&"", [])

	assert_int(_browser.items.size()).is_equal(4)


func test_a_press_on_a_level_closes_it_and_asks_for_that_level() -> void:
	await _open(&"canal")

	_tap(2)

	assert_array(_asked).is_equal([&"windmill"])
	assert_bool(_window.is_open()).is_false()


func test_a_press_on_the_level_on_screen_closes_it_too() -> void:
	await _open(&"canal")

	_tap(1)

	assert_array(_asked).is_equal([&"canal"])
	assert_bool(_window.is_open()).is_false()


func test_a_press_on_the_last_card_closes_it_and_asks_for_a_new_level() -> void:
	await _open(&"canal")

	_tap(3)

	assert_array(_asked).is_equal([&"a new one"])
	assert_bool(_window.is_open()).is_false()


func test_a_second_press_while_it_fades_away_asks_for_nothing_more() -> void:
	await _open(&"canal")

	_tap(3)
	_tap(3)
	_tap(0)

	assert_bool(_window.visible).is_true()
	assert_array(_asked).is_equal([&"a new one"])


func test_listed_again_while_open_it_keeps_the_search_and_tells_no_old_problem() -> void:
	await _open(&"canal")
	_browser.status.search_input = "moon"
	var problem: Label = _window.get_node("%Problem")
	problem.show()

	_window.list_levels(&"canal", [])

	assert_str(_browser.status.search_input).is_equal("moon")
	assert_bool(problem.visible).is_false()


func test_a_double_press_saves_one_copy_and_leaves_the_window_open() -> void:
	await _open(&"canal")

	_press(_browser.get_cell(0).get_node("%Copy"))
	_press(_browser.get_cell(0).get_node("%Copy"))

	var saved: Array[StringName] = _window.library.ids()
	assert_array(saved).is_equal([&"canal", &"moon_pond", &"moon_pond_copy", &"windmill"])
	assert_array(_titles()).contains(["Moon Pond copy"])
	assert_bool(_window.is_open()).is_true()


func test_a_copy_of_a_level_with_no_name_is_called_after_what_its_card_says() -> void:
	_put(SAVED, &"moon_pond", "")
	await _open(&"")

	_press(_browser.get_cell(0).get_node("%Copy"))

	assert_array(_titles()).contains(["Untitled level copy"])


func test_a_copy_that_fails_is_told() -> void:
	await _open(&"")

	_browser.item_copy_requested.emit(&"nothing")

	var problem: Label = _window.get_node("%Problem")
	assert_bool(problem.visible).is_true()
	assert_str(problem.text).contains(error_string(ERR_FILE_CANT_READ))


func test_a_delete_that_fails_is_told_and_is_not_said_to_be_done() -> void:
	await _ask_to_delete(0)
	DirAccess.remove_absolute(SAVED.path_join("moon_pond.json"))

	_press(_window.get_node("%DeleteYes"))

	var problem: Label = _window.get_node("%Problem")
	assert_bool(problem.visible).is_true()
	assert_str(problem.text).contains(error_string(ERR_DOES_NOT_EXIST))
	assert_array(_asked).is_empty()


func test_a_level_is_deleted_once_and_only_after_a_yes() -> void:
	await _ask_to_delete(0)
	assert_bool(_window.library.is_saved(&"moon_pond")).is_true()
	assert_str(_words()).is_equal("Moon Pond will be gone for good.")

	_press(_window.get_node("%DeleteYes"))
	_press(_window.get_node("%DeleteYes"))

	assert_array(_asked).is_equal([&"deleted moon_pond"])
	assert_bool(_window.library.is_saved(&"moon_pond")).is_false()
	assert_array(_titles()).not_contains(["Moon Pond"])
	assert_bool(_window.is_open()).is_true()


func test_answered_no_or_esc_nothing_is_deleted_and_the_window_stays() -> void:
	await _ask_to_delete(0)
	_press(_window.get_node("%DeleteNo"))
	assert_bool(_question().is_open()).is_false()

	await _ask_to_delete(0)
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	get_viewport().push_input(esc)

	assert_bool(_question().is_open()).is_false()
	assert_bool(_window.is_open()).is_true()
	assert_array(_asked).is_empty()


func test_the_question_says_that_changes_not_saved_go_too() -> void:
	_window.list_levels(&"", [&"moon_pond"])
	_window.open()

	await _ask_to_delete(0)

	assert_str(_words()).is_equal(
		"Moon Pond will be gone for good. So will the changes you have not saved."
	)


func test_of_a_level_of_the_game_only_the_persons_version_is_said_to_go() -> void:
	_put(SAVED, &"canal", "Canal")

	await _ask_to_delete(0)

	assert_str(_words()).contains("Your version of Canal")


func _ask_to_delete(index: int) -> void:
	if not _window.is_open():
		await _open(&"")
	_browser.item_delete_requested.emit(_browser.items[index].id)
	for frame: int in 3:
		await get_tree().process_frame


func _question() -> UiWindow:
	return _window.get_node("%DeleteQuestion")


func _words() -> String:
	return (_window.get_node("%DeleteWords") as Label).text


func _titles() -> Array[String]:
	var titles: Array[String] = []
	for item: UiBrowserItem in _browser.items:
		titles.append(item.title)
	return titles


func _open(shown_id: StringName) -> void:
	_window.list_levels(shown_id, [])
	_window.open()
	for frame: int in 3:
		await get_tree().process_frame


func _tap(index: int) -> void:
	_press(_browser.get_cell(index))


func _press(node: Node) -> void:
	var control: Control = node
	FakeTouchScreen.new(get_viewport()).tap(0, control.get_global_rect().get_center())


func _put(folder: String, id: StringName, level_name: String) -> void:
	var level := HoleData.new()
	level.name = level_name
	HoleLibrary.new(PackedStringArray([folder])).save(id, level)
