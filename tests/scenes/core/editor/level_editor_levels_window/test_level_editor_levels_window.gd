extends GdUnitTestSuite
## LevelEditorLevelsWindow: it lists every level, the last saved first, then the game's,
## then a card for a new one, and says which is asked for as it closes. What the pictures
## show is checked by eye. EDIT-18, ARC-21.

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
	var at: Vector2 = _browser.get_cell(index).get_global_rect().get_center()
	FakeTouchScreen.new(get_viewport()).tap(0, at)


func _put(folder: String, id: StringName, level_name: String) -> void:
	var level := HoleData.new()
	level.name = level_name
	HoleLibrary.new(PackedStringArray([folder])).save(id, level)
