extends GdUnitTestSuite
## UiBrowserPanel, the parts a panel may leave out or add: the button it shows while no
## item is picked, the starred items, and its sizes. ARC-21.

const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")
const UiRootFixture := preload("res://tests/lib/ui/components/ui_root_fixture.gd")
const SCENE: PackedScene = preload("res://lib/ui/components/ui_browser_panel.tscn")

var _screen: FakeTouchScreen
var _panel: UiBrowserPanel


func before_test() -> void:
	var root: UiRoot = auto_free(UiRootFixture.make())
	add_child(root)
	_panel = SCENE.instantiate()
	var item := UiBrowserItem.new()
	item.id = &"floor"
	item.title = "Floor"
	item.note = "A tile"
	_panel.items = [item]
	root.add_child(_panel)
	_panel.position = Vector2(40.0, 40.0)
	_screen = FakeTouchScreen.new(get_viewport())
	await get_tree().process_frame
	await get_tree().process_frame


func test_with_no_item_picked_it_has_a_button_once_it_has_words_for_it() -> void:
	var slate: UiBlankSlate = _panel.get_node("%NothingPicked")
	assert_str(slate.action_label).is_empty()

	_panel.nothing_picked_action = "New"

	assert_str(slate.action_label).is_equal("New")


func test_a_press_on_the_button_it_has_with_no_item_picked_is_said() -> void:
	_panel.nothing_picked_action = "New"
	var presses: Array[bool] = []
	_panel.nothing_picked_action_pressed.connect(func() -> void: presses.append(true))
	await get_tree().process_frame
	await get_tree().process_frame

	var button: Control = _panel.get_node("%NothingPicked/%Action")
	_screen.tap(0, button.get_global_rect().get_center())

	assert_int(presses.size()).is_equal(1)


func test_without_starred_items_it_has_no_stars_and_no_room_for_them() -> void:
	_panel.has_starred = false

	var starred: Control = _panel.get_node("%Starred")
	assert_bool(starred.visible).is_false()
	assert_bool(_panel.get_cell(0).can_be_marked).is_false()

	_panel.has_starred = true

	assert_bool(starred.visible).is_true()
	assert_bool(_panel.get_cell(0).can_be_marked).is_true()


func test_the_picture_of_the_picked_item_can_be_left_out() -> void:
	var picture: Control = _panel.get_node("%PickedPicture")
	assert_bool(picture.visible).is_true()

	_panel.has_picked_picture = false

	assert_bool(picture.visible).is_false()


func test_its_pictures_and_its_list_are_as_large_as_it_is_told() -> void:
	_panel.cell_size = Vector2(112.0, 112.0)
	_panel.list_size = Vector2(364.0, 352.0)
	_panel.picked_picture_height = 200.0
	await get_tree().process_frame
	await get_tree().process_frame

	var scroll: Control = _panel.get_node("%Scroll")
	var picture: Control = _panel.get_node("%PickedPicture")
	assert_that(_panel.get_cell(0).size).is_equal(Vector2(112.0, 112.0))
	assert_float(scroll.size.x).is_greater_equal(364.0)
	assert_float(scroll.size.y).is_greater_equal(352.0)
	assert_float(picture.custom_minimum_size.y).is_equal(200.0)


func test_beside_the_details_its_items_have_the_columns_it_is_told() -> void:
	var grid: UiGridList = _panel.get_node("%Items")
	assert_int(grid.columns).is_equal(3)

	_panel.columns_beside_details = 2

	assert_int(grid.columns).is_equal(2)


func test_with_names_each_item_has_its_name_and_its_note_in_the_list() -> void:
	assert_str(_panel.get_cell(0).title).is_empty()

	_panel.has_names = true

	assert_str(_panel.get_cell(0).title).is_equal("Floor")
	assert_str(_panel.get_cell(0).note).is_equal("A tile")


func test_with_names_an_item_has_its_buttons_and_its_mark_in_the_list() -> void:
	var item: UiBrowserItem = _panel.items[0]
	item.can_be_copied = true
	item.can_be_deleted = true
	item.is_changed = true
	_panel.items = _panel.items
	assert_bool(_panel.get_cell(0).can_be_copied).is_false()

	_panel.has_names = true

	assert_bool(_panel.get_cell(0).can_be_copied).is_true()
	assert_bool(_panel.get_cell(0).can_be_deleted).is_true()
	assert_bool(_panel.get_cell(0).is_changed).is_true()


func test_a_copy_or_a_delete_asked_in_the_list_is_said_with_the_item() -> void:
	var asked: Array[String] = []
	_panel.item_copy_requested.connect(func(id: StringName) -> void: asked.append("copy " + id))
	_panel.item_delete_requested.connect(func(id: StringName) -> void: asked.append("delete " + id))

	_panel.get_cell(0).copy_requested.emit()
	_panel.get_cell(0).delete_requested.emit()

	assert_array(asked).is_equal(["copy floor", "delete floor"])
	assert_str(_panel.status.picked_id).is_empty()


func test_the_picked_item_pressed_again_is_said_and_stays_picked() -> void:
	var asked: Array[StringName] = []
	_panel.item_pressed_again.connect(func(id: StringName) -> void: asked.append(id))
	var at: Vector2 = _panel.get_cell(0).get_global_rect().get_center()
	_screen.tap(0, at)
	assert_array(asked).is_empty()

	_screen.tap(0, at)

	assert_array(asked).is_equal([&"floor"])
	assert_str(_panel.status.picked_id).is_equal("floor")


func test_without_a_card_of_its_own_only_what_is_on_it_shows() -> void:
	var card: UiPanel = _panel.get_node("%Card")

	_panel.has_card = false

	assert_float(card.opacity).is_equal(0.0)
	assert_bool(card.has_padding).is_false()


func test_with_words_for_it_it_says_how_many_items_it_has_and_how_many_match() -> void:
	var count: Label = _panel.get_node("%Count")
	assert_bool(count.visible).is_false()
	var wall := UiBrowserItem.new()
	wall.id = &"wall"
	wall.title = "Wall"
	var maker := UiBrowserItem.new()
	maker.id = &"new"
	maker.title = "New floor"
	maker.is_counted = false
	_panel.items = [_panel.items[0], wall, maker]

	_panel.count_words = "{count} items"
	_panel.found_words = "{found} of {count} items"
	assert_str(count.text).is_equal("2 items")

	_panel.status.search_input = "floor"
	assert_str(count.text).is_equal("1 of 2 items")


func test_told_to_it_shows_its_list_from_the_start_again() -> void:
	var items: Array[UiBrowserItem] = []
	for index: int in 40:
		var item := UiBrowserItem.new()
		item.id = StringName("floor_%d" % index)
		items.append(item)
	_panel.items = items
	await get_tree().process_frame
	await get_tree().process_frame
	var scroll: UiScrollArea = _panel.get_node("%Scroll")
	scroll.scroll_vertical = 100
	assert_int(scroll.scroll_vertical).is_equal(100)

	_panel.scroll_to_start()

	assert_int(scroll.scroll_vertical).is_equal(0)
