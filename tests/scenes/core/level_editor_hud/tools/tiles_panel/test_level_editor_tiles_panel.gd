extends GdUnitTestSuite
## LevelEditorTilesPanel: it gives its browser an item for each tile, drawn live by a
## preview of its own, with the tiles' categories as filters, and says the tile the
## person picks. It shows only while its status is open. EDIT-08, ARC-21.

const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")
const UiRootFixture := preload("res://tests/lib/ui/components/ui_root_fixture.gd")
const SCENE: PackedScene = preload(
	"res://scenes/core/level_editor_hud/tools/tiles_panel/level_editor_tiles_panel.tscn"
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
	_root.add_child(_panel)
	_panel.position = Vector2(40.0, 40.0)
	_screen = FakeTouchScreen.new(get_viewport())
	_picks = []
	_panel.tile_picked.connect(func(id: StringName) -> void: _picks.append(id))
	# The containers give the controls their places on the next frame.
	await get_tree().process_frame
	await get_tree().process_frame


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


func _listed() -> Array[bool]:
	var listed: Array[bool] = []
	for index: int in _panel.tiles.size():
		listed.append(_panel.get_browser().get_cell(index).visible)
	return listed


func test_it_lists_each_tile_drawn_by_a_preview_of_its_own() -> void:
	var browser: UiBrowserPanel = _panel.get_browser()

	assert_int(browser.items.size()).is_equal(3)
	for index: int in _panel.tiles.size():
		assert_object(_panel.get_preview(index).tile).is_same(_panel.tiles[index])
		assert_object(browser.get_cell(index).picture).is_same(
			_panel.get_preview(index).get_texture()
		)
	assert_str(browser.items[1].title).is_equal("Ramp, 1 step")


func test_a_press_on_a_tile_picks_it() -> void:
	var cell: UiThumbnail = _panel.get_browser().get_cell(2)

	_screen.tap(0, cell.get_global_rect().get_center())

	assert_array(_picks).is_equal([&"gate"])
	assert_str(_status.picked_id).is_equal("gate")


func test_a_category_set_in_its_status_keeps_the_tiles_to_it() -> void:
	_status.filter_tag = LevelEditorTileBrowserItem.CATEGORY_TAGS[CourseTile.Kind.RAMP]

	assert_array(_listed()).is_equal([false, true, false])


func test_its_browser_has_the_categories_of_tiles_as_filters() -> void:
	assert_dict(_panel.get_browser().filters).is_equal(LevelEditorTileBrowserItem.CATEGORY_NAMES)


func test_given_another_status_it_shows_that_one_and_no_longer_the_first() -> void:
	var other := LevelEditorTilesPanelStatus.new()
	other.is_open = true
	other.search_input = "gate"

	_panel.status = other
	_status.is_open = false

	assert_bool(_panel.visible).is_true()
	assert_array(_listed()).is_equal([false, false, true])


func test_words_set_in_its_status_are_searched_for_in_the_names_of_the_tiles() -> void:
	_status.search_input = "gate"

	assert_array(_listed()).is_equal([false, false, true])


func test_it_shows_only_while_its_status_is_open() -> void:
	_status.is_open = false
	assert_bool(_panel.visible).is_false()

	_status.is_open = true
	assert_bool(_panel.visible).is_true()


func test_given_no_status_it_makes_its_own_and_shows() -> void:
	var alone: LevelEditorTilesPanel = SCENE.instantiate()
	alone.tiles = _panel.tiles
	_root.add_child(alone)

	assert_bool(alone.visible).is_true()
	assert_bool(alone.status.is_open).is_true()
	assert_object(alone.get_browser().status).is_same(alone.status)


func test_tiles_given_again_keep_the_previews_they_had() -> void:
	var preview: LevelEditorTilePreview = _panel.get_preview(0)
	var course: Course = preview.get_course()

	_panel.tiles = _panel.tiles.slice(0, 2)

	assert_object(_panel.get_preview(0)).is_same(preview)
	assert_object(preview.get_course()).is_same(course)
	assert_int(_panel.get_browser().items.size()).is_equal(2)


func test_its_browser_lists_its_shortcuts_and_lights_the_held_ones() -> void:
	_panel.shortcuts = [_shortcut("Shift", &"erase"), _shortcut("R", &"turn")]

	_panel.held_actions = [&"turn"]

	var shift: UiKeyHint = _panel.get_browser().get_key(0)
	assert_str(shift.key).is_equal("Shift")
	assert_object(_panel.get_browser().get_key(0)).is_same(shift)
	assert_bool(_panel.get_browser().get_key(0).is_lit).is_false()
	assert_bool(_panel.get_browser().get_key(1).is_lit).is_true()


func test_it_has_no_large_picture_of_the_picked_tile() -> void:
	_status.picked_id = &"gate"

	assert_bool(_panel.get_browser().has_details).is_false()
	assert_bool(_panel.get_browser().get_details().is_visible_in_tree()).is_false()
