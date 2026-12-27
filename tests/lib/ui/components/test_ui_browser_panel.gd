extends GdUnitTestSuite
## UiBrowserPanel: it draws what its status says, and writes to it what the person does:
## a pick, a star, words searched for, a filter. The starred items stay at the left
## whatever is searched, and where there is nothing to show it says so. ARC-21, PLAT-11.

const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")
const UiRootFixture := preload("res://tests/lib/ui/components/ui_root_fixture.gd")
const BUTTON: PackedScene = preload("res://lib/ui/components/ui_button.tscn")
const SCENE: PackedScene = preload("res://lib/ui/components/ui_browser_panel.tscn")
const STAR: Texture2D = preload("res://lib/ui/components/icons/star.svg")

var _screen: FakeTouchScreen
var _root: UiRoot
var _panel: UiBrowserPanel
var _status: UiBrowserPanelStatus
var _picks: Array[StringName] = []


func before_test() -> void:
	_root = auto_free(UiRootFixture.make())
	add_child(_root)
	_status = UiBrowserPanelStatus.new()
	_status.is_open = true
	_panel = SCENE.instantiate()
	_panel.status = _status
	_panel.filters = {&"flat": "Floors", &"ramp": "Ramps", &"obstacle": "Obstacles"}
	_panel.items = [
		_item(&"floor", "Floor", &"flat"),
		_item(&"ramp_1", "Ramp, 1 step", &"ramp"),
		_item(&"gate", "Gate", &"obstacle"),
	]
	_panel.shortcuts = [_shortcut("Shift", &"erase"), _shortcut("R", &"turn")]
	_root.add_child(_panel)
	_panel.position = Vector2(40.0, 40.0)
	_screen = FakeTouchScreen.new(get_viewport())
	_picks = []
	_panel.item_picked.connect(func(id: StringName) -> void: _picks.append(id))
	await _settle()


func _item(id: StringName, title: String, tag: StringName) -> UiBrowserItem:
	var item := UiBrowserItem.new()
	item.id = id
	item.title = title
	item.note = "A %s" % tag
	item.tags = [tag]
	item.picture = STAR
	return item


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
	for index: int in _panel.items.size():
		listed.append(_panel.get_cell(index).visible)
	return listed


func _starred() -> Array[bool]:
	var starred: Array[bool] = []
	for index: int in _panel.items.size():
		starred.append(_panel.get_starred_cell(index).visible)
	return starred


func _part(part_name: String) -> Control:
	return _panel.get_node("%" + part_name)


func test_it_lists_each_item_with_its_picture_and_says_the_words_it_is_given() -> void:
	assert_array(_listed()).is_equal([true, true, true])
	assert_object(_panel.get_cell(1).picture).is_same(STAR)
	assert_str(_panel.get_cell(1).hint).is_equal("Ramp, 1 step")

	_panel.search_hint = "Search tiles"
	_panel.nothing_picked_title = "No tile picked"

	assert_str((_part("Search") as UiSearchField).placeholder).is_equal("Search tiles")
	assert_str((_part("NothingPicked") as UiBlankSlate).title).is_equal("No tile picked")


func test_given_no_status_it_makes_its_own_and_shows() -> void:
	var alone: UiBrowserPanel = SCENE.instantiate()
	alone.items = _panel.items
	_root.add_child(alone)
	await _settle()

	assert_bool(alone.visible).is_true()
	assert_bool(alone.status.is_open).is_true()
	assert_bool(alone.get_cell(2).visible).is_true()


func test_it_shows_only_while_its_status_is_open() -> void:
	_status.is_open = false
	assert_bool(_panel.visible).is_false()

	_status.is_open = true
	assert_bool(_panel.visible).is_true()


func test_given_another_status_it_shows_that_one_and_no_longer_the_first() -> void:
	var other := UiBrowserPanelStatus.new()
	other.is_open = true
	other.picked_id = &"gate"

	_panel.status = other
	_status.picked_id = &"floor"
	_status.is_open = false

	assert_bool(_panel.visible).is_true()
	assert_bool(_panel.get_cell(2).is_on).is_true()
	assert_bool(_panel.get_cell(0).is_on).is_false()


func test_words_typed_are_kept_in_the_status_and_hide_the_items_they_leave_out() -> void:
	(_part("Search") as UiSearchField).text_edited.emit("ranp")

	assert_str(_status.search_input).is_equal("ranp")
	assert_array(_listed()).is_equal([false, true, false])


func test_a_filter_picked_is_kept_in_the_status_and_hides_the_others() -> void:
	# The filter that shows every item comes first.
	(_part("Filters") as UiChoice).picked.emit(3)

	assert_str(_status.filter_tag).is_equal("obstacle")
	assert_array(_listed()).is_equal([false, false, true])


func test_a_search_and_a_filter_set_in_the_status_are_shown() -> void:
	_status.search_input = "gate"

	assert_str((_part("Search") as UiSearchField).text).is_equal("gate")
	assert_array(_listed()).is_equal([false, false, true])

	_status.search_input = ""
	_status.filter_tag = &"ramp"

	assert_int((_part("Filters") as UiChoice).picked_index).is_equal(2)
	assert_array(_listed()).is_equal([false, true, false])


func test_a_press_on_an_item_picks_it() -> void:
	_tap(_panel.get_cell(2))

	assert_array(_picks).is_equal([&"gate"])
	assert_str(_status.picked_id).is_equal("gate")


func test_the_picked_item_is_shown_large_with_its_name_and_note() -> void:
	_status.picked_id = &"ramp_1"

	assert_bool(_part("NothingPicked").visible).is_false()
	assert_bool(_panel.get_details().is_visible_in_tree()).is_true()
	assert_str((_part("PickedName") as Label).text).is_equal("Ramp, 1 step")
	assert_str((_part("PickedNote") as Label).text).is_equal("A ramp")
	assert_object((_part("PickedPicture") as TextureRect).texture).is_same(STAR)
	assert_bool(_panel.get_cell(1).is_on).is_true()


func test_with_no_item_picked_or_no_details_it_hides_the_details() -> void:
	assert_bool(_part("NothingPicked").visible).is_true()
	assert_bool(_panel.get_details().is_visible_in_tree()).is_false()

	_status.picked_id = &"gate"
	_panel.has_details = false

	assert_bool(_part("DetailsArea").visible).is_false()
	assert_int((_part("Items") as UiGridList).columns).is_equal(0)


func test_an_item_starred_is_kept_in_the_status_and_listed_at_the_left() -> void:
	assert_bool(_part("NoneStarred").visible).is_true()

	_panel.get_cell(1).marked.emit(true)

	assert_array(_status.starred_ids).is_equal([&"ramp_1"])
	assert_array(_starred()).is_equal([false, true, false])
	assert_bool(_part("NoneStarred").visible).is_false()
	assert_bool(_panel.get_cell(1).is_marked).is_true()


func test_a_starred_item_stays_at_the_left_whatever_is_searched() -> void:
	_status.set_starred(&"floor", true)

	_status.search_input = "gate"

	assert_array(_listed()).is_equal([false, false, true])
	assert_array(_starred()).is_equal([true, false, false])


func test_the_bin_of_a_starred_item_takes_its_star_away_and_does_not_pick_it() -> void:
	_status.set_starred(&"floor", true)
	await _settle()
	var bin: Control = _panel.get_starred_cell(0).get_node("%Bin")

	_screen.tap(0, bin.get_global_rect().get_center())

	assert_array(_status.starred_ids).is_empty()
	assert_array(_starred()).is_equal([false, false, false])
	assert_array(_picks).is_empty()


func test_a_press_on_a_starred_item_picks_it() -> void:
	_status.set_starred(&"gate", true)
	await _settle()

	_tap(_panel.get_starred_cell(2))

	assert_array(_picks).is_equal([&"gate"])
	assert_str(_status.picked_id).is_equal("gate")


func test_with_no_item_matching_its_way_out_shows_every_item_again() -> void:
	_status.filter_tag = &"ramp"
	_status.search_input = "zzz"
	await _settle()
	var blank_slate: UiBlankSlate = _part("Items").get_child(-1, true)
	assert_bool(blank_slate.visible).is_true()

	_tap(blank_slate.get_node("%Action"))

	assert_str(_status.search_input).is_empty()
	assert_str(_status.filter_tag).is_equal(UiBrowserPanelStatus.NO_FILTER)
	assert_array(_listed()).is_equal([true, true, true])


func test_items_given_again_keep_the_cells_they_had() -> void:
	var first: UiThumbnail = _panel.get_cell(0)

	_panel.items = _panel.items.slice(0, 2)

	assert_object(_panel.get_cell(0)).is_same(first)
	assert_int((_part("Items") as UiGridList).get_cells().size()).is_equal(2)
	assert_int((_part("StarredItems") as UiGridList).get_cells().size()).is_equal(2)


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


func test_shortcuts_given_later_are_listed_and_with_none_or_no_keyboard_hidden() -> void:
	_panel.shortcuts = []
	assert_bool(_part("Shortcuts").visible).is_false()

	_panel.shortcuts = [_shortcut("E", &"erase")]

	assert_bool(_part("Shortcuts").visible).is_true()
	assert_str(_panel.get_key(0).key).is_equal("E")

	_root.settings.has_keyboard = false

	assert_bool(_part("Shortcuts").visible).is_false()


func test_it_lists_the_key_of_each_shortcut_and_lights_the_held_ones() -> void:
	assert_str(_panel.get_key(0).key).is_equal("Shift")
	assert_str(_panel.get_key(1).key).is_equal("R")

	_panel.held_actions = [&"erase"]

	assert_bool(_panel.get_key(0).is_lit).is_true()
	assert_bool(_panel.get_key(1).is_lit).is_false()

	_panel.held_actions = [&"turn"]

	assert_bool(_panel.get_key(0).is_lit).is_false()
	assert_bool(_panel.get_key(1).is_lit).is_true()
