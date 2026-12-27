extends GdUnitTestSuite
## LevelEditorTilesPanel: it draws what its status says, and writes to it what the person
## does: a pick, a star, words searched for, a category. The starred tiles stay at the
## left whatever is searched, and where there is nothing to show it says so. EDIT-08,
## ARC-21.

const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")
const UiRootFixture := preload("res://tests/lib/ui/components/ui_root_fixture.gd")
const BUTTON: PackedScene = preload("res://lib/ui/components/ui_button.tscn")
const SCENE: PackedScene = preload(
	"res://scenes/core/level_editor_hud/tiles_panel/level_editor_tiles_panel.tscn"
)

var _screen: FakeTouchScreen
var _root: UiRoot
var _panel: LevelEditorTilesPanel
var _status: LevelEditorTilesPanelStatus
var _picks: Array[StringName] = []


func before_test() -> void:
	_root = auto_free(UiRootFixture.make())
	add_child(_root)
	_status = LevelEditorTilesPanelStatus.new()
	_status.is_open = true
	_panel = SCENE.instantiate()
	_panel.status = _status
	_panel.tiles = [
		_tile(&"floor", "Floor", CourseTile.Kind.FLAT),
		_tile(&"ramp_1", "Ramp, 1 step", CourseTile.Kind.RAMP),
		_tile(&"gate", "Gate", CourseTile.Kind.OBSTACLE),
	]
	_panel.shortcuts = [_shortcut("Shift", &"erase"), _shortcut("R", &"turn")]
	_root.add_child(_panel)
	_panel.position = Vector2(40.0, 40.0)
	_screen = FakeTouchScreen.new(get_viewport())
	_picks = []
	_panel.tile_picked.connect(func(id: StringName) -> void: _picks.append(id))
	await _settle()


func _tile(id: StringName, title: String, kind: CourseTile.Kind) -> CourseTile:
	var tile := CourseTile.new()
	tile.id = id
	tile.display_name = title
	tile.kind = kind
	return tile


func _shortcut(key: String, action: StringName) -> UiShortcut:
	var shortcut := UiShortcut.new()
	shortcut.key = key
	shortcut.action = action
	return shortcut


## The containers give the controls their places on the next frame.
func _settle() -> void:
	await get_tree().process_frame
	await get_tree().process_frame


func _tap(node: Node) -> void:
	_screen.tap(0, (node as Control).get_global_rect().get_center())


func _listed() -> Array[bool]:
	var listed: Array[bool] = []
	for index: int in _panel.tiles.size():
		listed.append(_panel.get_cell(index).visible)
	return listed


func _starred() -> Array[bool]:
	var starred: Array[bool] = []
	for index: int in _panel.tiles.size():
		starred.append(_panel.get_starred_cell(index).visible)
	return starred


func _part(part_name: String) -> Control:
	return _panel.get_node("%" + part_name)


func test_it_lists_each_tile_drawn_by_a_preview_of_its_own() -> void:
	assert_array(_listed()).is_equal([true, true, true])
	for index: int in _panel.tiles.size():
		assert_object(_panel.get_preview(index).tile).is_same(_panel.tiles[index])
		assert_object(_panel.get_cell(index).picture).is_same(
			_panel.get_preview(index).get_texture()
		)
	assert_str(_panel.get_cell(1).hint).is_equal("Ramp, 1 step")


func test_it_shows_only_while_its_status_is_open() -> void:
	_status.is_open = false
	assert_bool(_panel.visible).is_false()

	_status.is_open = true
	assert_bool(_panel.visible).is_true()


func test_given_no_status_it_makes_its_own_and_shows() -> void:
	var alone: LevelEditorTilesPanel = SCENE.instantiate()
	alone.tiles = _panel.tiles
	_root.add_child(alone)
	await _settle()

	assert_bool(alone.visible).is_true()
	assert_bool(alone.status.is_open).is_true()
	assert_bool(alone.get_cell(2).visible).is_true()


func test_words_typed_are_kept_in_the_status_and_hide_the_tiles_they_leave_out() -> void:
	(_part("Search") as UiSearchField).text_edited.emit("ranp")

	assert_str(_status.fuzzy_search_input).is_equal("ranp")
	assert_array(_listed()).is_equal([false, true, false])


func test_a_category_picked_is_kept_in_the_status_and_hides_the_others() -> void:
	var obstacles: int = LevelEditorTilesPanel.CATEGORIES.keys().find(CourseTile.Kind.OBSTACLE)

	(_part("Categories") as UiChoice).picked.emit(obstacles)

	assert_int(_status.filtered_tile_category).is_equal(CourseTile.Kind.OBSTACLE)
	assert_array(_listed()).is_equal([false, false, true])


func test_a_search_set_in_the_status_is_shown() -> void:
	_status.fuzzy_search_input = "gate"

	assert_str((_part("Search") as UiSearchField).text).is_equal("gate")
	assert_array(_listed()).is_equal([false, false, true])


func test_a_press_on_a_tile_picks_it() -> void:
	_tap(_panel.get_cell(2))

	assert_array(_picks).is_equal([&"gate"])
	assert_str(_status.picked_tile_id).is_equal("gate")


func test_the_picked_tile_is_shown_large_with_its_name_and_category() -> void:
	_status.picked_tile_id = &"ramp_1"

	assert_bool(_part("NothingPicked").visible).is_false()
	assert_bool(_panel.get_details().is_visible_in_tree()).is_true()
	assert_str((_part("PickedName") as Label).text).is_equal("Ramp, 1 step")
	assert_str((_part("PickedCategory") as Label).text).is_equal("Ramps")
	assert_object((_part("PickedPicture") as TextureRect).texture).is_same(
		_panel.get_cell(1).picture
	)
	assert_bool(_panel.get_cell(1).is_on).is_true()


func test_with_no_tile_picked_it_says_so_and_hides_the_details() -> void:
	assert_bool(_part("NothingPicked").visible).is_true()
	assert_bool(_panel.get_details().is_visible_in_tree()).is_false()


func test_a_tile_starred_is_kept_in_the_status_and_listed_at_the_left() -> void:
	assert_bool(_part("NoneStarred").visible).is_true()

	_panel.get_cell(1).marked.emit(true)

	assert_array(_status.starred_tile_ids).is_equal([&"ramp_1"])
	assert_array(_starred()).is_equal([false, true, false])
	assert_bool(_part("NoneStarred").visible).is_false()
	assert_bool(_panel.get_cell(1).is_marked).is_true()


func test_a_starred_tile_stays_at_the_left_whatever_is_searched() -> void:
	_status.set_starred(&"floor", true)

	_status.fuzzy_search_input = "gate"

	assert_array(_listed()).is_equal([false, false, true])
	assert_array(_starred()).is_equal([true, false, false])


func test_a_press_on_a_starred_tile_picks_it() -> void:
	_status.set_starred(&"gate", true)
	await _settle()

	_tap(_panel.get_starred_cell(2))

	assert_array(_picks).is_equal([&"gate"])
	assert_str(_status.picked_tile_id).is_equal("gate")


func test_with_no_tile_matching_its_way_out_shows_every_tile_again() -> void:
	_status.filtered_tile_category = CourseTile.Kind.TURN
	_status.fuzzy_search_input = "zzz"
	await _settle()
	var blank_slate: UiBlankSlate = _part("Tiles").get_child(-1, true)
	assert_bool(blank_slate.visible).is_true()

	_tap(blank_slate.get_node("%Action"))

	assert_str(_status.fuzzy_search_input).is_empty()
	assert_int(_status.filtered_tile_category).is_equal(LevelEditorTilesPanelStatus.EVERY_CATEGORY)
	assert_array(_listed()).is_equal([true, true, true])


func test_tiles_given_again_keep_the_pictures_they_had() -> void:
	var first: UiThumbnail = _panel.get_cell(0)
	var preview: LevelEditorTilePreview = _panel.get_preview(0)
	var course: Course = preview.get_course()

	_panel.tiles = _panel.tiles.slice(0, 2)

	assert_object(_panel.get_cell(0)).is_same(first)
	assert_object(_panel.get_preview(0)).is_same(preview)
	assert_object(preview.get_course()).is_same(course)
	assert_int((_part("Tiles") as UiGridList).get_cells().size()).is_equal(2)
	assert_int((_part("StarredTiles") as UiGridList).get_cells().size()).is_equal(2)


func test_a_press_on_the_card_does_not_reach_what_is_behind_it() -> void:
	var presses: Array[bool] = []
	var behind: UiButton = BUTTON.instantiate()
	_root.add_child(behind)
	_root.move_child(behind, _panel.get_index())
	var card: Control = _part("Card")
	behind.position = card.global_position
	behind.custom_minimum_size = card.size
	behind.pressed.connect(func() -> void: presses.append(true))
	await get_tree().process_frame

	_screen.tap(0, card.global_position + Vector2(card.size.x / 2.0, 4.0))

	assert_array(presses).is_empty()


func test_it_lists_the_key_of_each_shortcut() -> void:
	assert_str(_panel.get_key(0).key).is_equal("Shift")
	assert_str(_panel.get_key(1).key).is_equal("R")


func test_shortcuts_given_later_are_listed_and_with_none_the_row_is_hidden() -> void:
	_panel.shortcuts = []
	assert_bool(_part("Shortcuts").visible).is_false()

	_panel.shortcuts = [_shortcut("E", &"erase")]

	assert_bool(_part("Shortcuts").visible).is_true()
	assert_str(_panel.get_key(0).key).is_equal("E")


func test_with_no_keyboard_the_keys_are_not_shown() -> void:
	assert_bool(_part("Shortcuts").visible).is_true()

	_root.settings.has_keyboard = false

	assert_bool(_part("Shortcuts").visible).is_false()


func test_the_key_of_an_action_said_to_be_held_is_lit() -> void:
	_panel.held_actions = [&"erase"]

	assert_bool(_panel.get_key(0).is_lit).is_true()
	assert_bool(_panel.get_key(1).is_lit).is_false()

	_panel.held_actions = [&"turn"]

	assert_bool(_panel.get_key(0).is_lit).is_false()
	assert_bool(_panel.get_key(1).is_lit).is_true()
