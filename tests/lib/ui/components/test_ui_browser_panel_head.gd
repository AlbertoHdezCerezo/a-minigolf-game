extends GdUnitTestSuite
## UiBrowserPanel, the head of its picked item: its state as a tag, its name before its
## picture, and its name typed anew. ARC-21.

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
	var wall := UiBrowserItem.new()
	wall.id = &"wall"
	wall.title = "Wall"
	_panel.items = [item, wall]
	root.add_child(_panel)
	_panel.position = Vector2(40.0, 40.0)
	_screen = FakeTouchScreen.new(get_viewport())
	await get_tree().process_frame
	await get_tree().process_frame


func test_the_state_of_the_picked_item_is_a_tag_beside_its_name_in_place_of_its_note() -> void:
	var state: UiChip = _panel.get_node("%PickedState")
	var note: Label = _panel.get_node("%PickedNote")
	_panel.status.picked_id = &"floor"
	assert_bool(state.is_visible_in_tree()).is_false()
	assert_bool(note.is_visible_in_tree()).is_true()

	_panel.items[0].state = "Not saved"
	_panel.items = _panel.items

	assert_bool(state.is_visible_in_tree()).is_true()
	assert_str(state.text).is_equal("Not saved")
	assert_bool(note.is_visible_in_tree()).is_false()


func test_the_name_of_the_picked_item_comes_before_its_picture_if_told_so() -> void:
	var picture: Control = _panel.get_node("%PickedPicture")
	assert_int(picture.get_index()).is_equal(0)

	_panel.has_names_first = true

	assert_int(picture.get_index()).is_equal(1)


func test_the_pencil_sits_right_after_the_name_and_not_at_the_end_of_its_row() -> void:
	var rename: Control = _panel.get_node("%Rename")
	var title: Label = _panel.get_node("%PickedName")
	var row: Control = title.get_parent()
	_panel.can_rename_picked = true

	_panel.status.picked_id = &"wall"
	await get_tree().process_frame

	assert_float(title.size.x).is_greater(20.0)
	assert_float(rename.global_position.x).is_greater_equal(title.get_global_rect().end.x)
	assert_float(rename.get_global_rect().end.x).is_less(row.get_global_rect().end.x - 20.0)


func test_a_long_name_or_its_state_makes_the_panel_no_wider() -> void:
	_panel.can_rename_picked = true
	var width: float = _panel.size.x

	_panel.items[1].title = "A name that goes on for much longer than the panel has room for"
	_panel.items[1].state = "Not saved"
	_panel.items = _panel.items
	_panel.status.picked_id = &"wall"
	await get_tree().process_frame
	await get_tree().process_frame

	assert_float(_panel.size.x).is_equal(width)


func test_a_name_that_can_be_changed_has_a_pencil_that_puts_a_line_in_its_place() -> void:
	var rename: Control = _panel.get_node("%Rename")
	var field: UiTextField = _panel.get_node("%PickedField")
	var title: Label = _panel.get_node("%PickedName")
	_panel.status.picked_id = &"floor"
	assert_bool(rename.is_visible_in_tree()).is_false()

	_panel.can_rename_picked = true
	assert_bool(rename.is_visible_in_tree()).is_true()
	_panel.start_renaming()

	assert_bool(field.is_visible_in_tree()).is_true()
	assert_str(field.text).is_equal("Floor")
	assert_bool(title.is_visible_in_tree()).is_false()


func test_a_name_typed_is_said_with_the_item_and_the_line_goes() -> void:
	var typed: Array[String] = []
	_panel.picked_name_typed.connect(
		func(id: StringName, text: String) -> void: typed.append("%s: %s" % [id, text])
	)
	var field: UiTextField = _panel.get_node("%PickedField")
	_panel.can_rename_picked = true
	_panel.status.picked_id = &"floor"
	_panel.start_renaming()

	field.submitted.emit(" Grass ")

	assert_array(typed).is_equal(["floor: Grass"])
	assert_bool(field.is_visible_in_tree()).is_false()


func test_a_name_left_empty_or_as_it_was_is_not_a_new_name() -> void:
	var typed: Array[String] = []
	_panel.picked_name_typed.connect(
		func(_id: StringName, text: String) -> void: typed.append(text)
	)
	var field: UiTextField = _panel.get_node("%PickedField")
	_panel.can_rename_picked = true
	_panel.status.picked_id = &"floor"

	_panel.start_renaming()
	field.submitted.emit("  ")
	_panel.start_renaming()
	field.submitted.emit("Floor")

	assert_array(typed).is_empty()


func test_picking_another_item_takes_the_line_away() -> void:
	var field: UiTextField = _panel.get_node("%PickedField")
	_panel.can_rename_picked = true
	_panel.status.picked_id = &"floor"
	_panel.start_renaming()

	_panel.status.picked_id = &"wall"

	var title: Label = _panel.get_node("%PickedName")
	assert_bool(field.is_visible_in_tree()).is_false()
	assert_bool(title.is_visible_in_tree()).is_true()
	assert_str(title.text).is_equal("Wall")
