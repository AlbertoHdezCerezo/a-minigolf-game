extends GdUnitTestSuite
## LevelEditorLayerStack: a row for each layer, picked, hidden, removed and put in
## order by the person, and a layer added above or below. ARC-21.

const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")
const UiRootFixture := preload("res://tests/lib/ui/components/ui_root_fixture.gd")
const SCENE: PackedScene = preload(
	"res://scenes/core/editor/level_editor_hud/layer_stack/level_editor_layer_stack.tscn"
)

var _root: UiRoot
var _screen: FakeTouchScreen
var _part: LevelEditorLayerStack
var _said: Array[Array] = []


func before_test() -> void:
	_root = auto_free(UiRootFixture.make())
	add_child(_root)
	_part = SCENE.instantiate()
	_root.add_child(_part)
	_part.position = Vector2(40.0, 40.0)
	_screen = FakeTouchScreen.new(get_viewport())
	_said = []
	_part.layer_picked.connect(func(i: int) -> void: _said.append([&"picked", i]))
	_part.layer_add_requested.connect(func(up: bool) -> void: _said.append([&"add", up]))
	_part.layer_remove_requested.connect(func(i: int) -> void: _said.append([&"remove", i]))
	_part.layer_shown_changed.connect(
		func(i: int, shown: bool) -> void: _said.append([&"shown", i, shown])
	)
	_part.layer_moved.connect(func(i: int, by: int) -> void: _said.append([&"moved", i, by]))
	_part.show_layers(PackedInt32Array([2, 1, 0]), 1, PackedInt32Array([0]))
	# The containers give the controls their places on the next frame.
	await get_tree().process_frame
	await get_tree().process_frame


func _tap(node: Node) -> void:
	_screen.tap(0, (node as Control).get_global_rect().get_center())


func test_it_shows_a_row_for_each_layer() -> void:
	assert_str(_part.get_row(0).title).is_equal("2")
	assert_str(_part.get_row(2).title).is_equal("0")


func test_a_hidden_layer_has_its_eye_shut() -> void:
	assert_object(_part.get_eye(0).icon).is_same(LevelEditorLayerStack.EYE_OFF)
	assert_object(_part.get_eye(1).icon).is_same(LevelEditorLayerStack.EYE)


func test_shown_again_with_fewer_layers_it_drops_the_rows_left_over() -> void:
	_part.show_layers(PackedInt32Array([0]), 0)
	await get_tree().process_frame

	assert_int(_part.get_node("%Rows").get_child_count()).is_equal(1)
	assert_bool(_part.get_cross(0).is_disabled).is_true()


func test_a_press_on_a_row_picks_its_layer() -> void:
	_tap(_part.get_tile(2))

	assert_array(_said).is_equal([[&"picked", 2]])


func test_a_press_on_the_eye_hides_the_layer_and_another_shows_it() -> void:
	_tap(_part.get_eye(1))
	_tap(_part.get_eye(1))

	assert_array(_said).is_equal([[&"shown", 1, false], [&"shown", 1, true]])
	assert_object(_part.get_eye(1).icon).is_same(LevelEditorLayerStack.EYE)


func test_a_press_on_the_cross_asks_to_remove_the_layer() -> void:
	_tap(_part.get_cross(2))

	assert_array(_said).is_equal([[&"remove", 2]])


func test_the_buttons_at_its_ends_ask_for_a_layer_above_and_below() -> void:
	_tap(_part.get_node("%AddAbove"))
	_tap(_part.get_node("%AddBelow"))

	assert_array(_said).is_equal([[&"add", true], [&"add", false]])


func test_the_tile_of_the_picked_layer_is_in_the_main_ink() -> void:
	var main: Color = UiThemeConfig.ink_in(_part, UiThemeConfig.INK_MAIN)

	assert_bool(_part.get_tile(1).self_modulate.is_equal_approx(main)).is_true()
	assert_bool(_part.get_tile(0).self_modulate.is_equal_approx(main)).is_false()


func test_a_row_dragged_two_places_down_says_so_once_the_finger_lifts() -> void:
	var row: UiListRow = _part.get_row(0)

	row.drag_started.emit()
	row.moved.emit(1)
	row.moved.emit(1)
	assert_array(_said).is_empty()
	row.drag_ended.emit(true)

	assert_array(_said).is_equal([[&"moved", 0, 2]])
	assert_object(_part.get_row(2)).is_same(row)


func test_a_drag_that_is_called_off_puts_the_row_back_and_says_nothing() -> void:
	var row: UiListRow = _part.get_row(0)

	row.drag_started.emit()
	row.moved.emit(1)
	row.drag_ended.emit(false)

	assert_array(_said).is_empty()
	assert_object(_part.get_row(0)).is_same(row)


func test_the_top_row_dragged_up_stays_and_says_nothing() -> void:
	var row: UiListRow = _part.get_row(0)

	row.drag_started.emit()
	row.moved.emit(-1)
	row.drag_ended.emit(true)

	assert_array(_said).is_empty()


func test_under_the_pointer_a_row_fills_and_what_is_on_it_turns_to_the_inverse() -> void:
	var inverse: Color = UiThemeConfig.ink_in(_part, UiThemeConfig.INK_INVERSE)
	var motion := InputEventMouseMotion.new()
	motion.position = _part.get_row(1).get_global_rect().get_center()
	motion.global_position = motion.position

	get_viewport().push_input(motion, true)

	assert_float(_part.get_row(1).get_fill()).is_equal(1.0)
	assert_bool(_part.get_tile(1).self_modulate.is_equal_approx(inverse)).is_true()
	assert_float(_part.get_eye(1).on_ink).is_equal(1.0)
	assert_float(_part.get_eye(0).on_ink).is_equal(0.0)


func test_a_layer_with_a_name_shows_it_and_one_without_shows_its_height() -> void:
	_part.show_layers(PackedInt32Array([2, 1, 0]), 1, [], PackedStringArray(["Roof", "", ""]))

	assert_str(_part.get_row(0).title).is_equal("Roof")
	assert_str(_part.get_row(1).title).is_equal("1")


func test_a_press_on_the_pencil_puts_a_line_in_place_of_the_name() -> void:
	_tap(_part.get_pencil(1))

	assert_bool(_part.get_field(1).visible).is_true()
	assert_str(_part.get_field(1).text).is_equal("1")
	assert_str(_part.get_row(1).title).is_empty()
	assert_bool(_part.get_eye(1).visible).is_false()


func test_a_name_that_is_kept_is_said_and_an_empty_one_is_not() -> void:
	_part.layer_name_typed.connect(
		func(i: int, text: String) -> void: _said.append([&"named", i, text])
	)
	_tap(_part.get_pencil(1))
	_part.get_field(1).submitted.emit(" Roof ")
	_tap(_part.get_pencil(2))
	_part.get_field(2).submitted.emit("  ")

	assert_array(_said).is_equal([[&"named", 1, "Roof"]])
	assert_bool(_part.get_field(1).visible).is_false()
	assert_str(_part.get_row(2).title).is_equal("0")


func test_one_more_layer_comes_in_where_it_belongs_and_the_others_keep_their_rows() -> void:
	var top: UiListRow = _part.get_row(0)
	var bottom: UiListRow = _part.get_row(2)

	_part.show_layers(PackedInt32Array([3, 2, 1, 0]), 2)
	_part.show_layers(PackedInt32Array([3, 2, 1, 0, -1]), 2)

	assert_object(_part.get_row(1)).is_same(top)
	assert_object(_part.get_row(3)).is_same(bottom)
	assert_str(_part.get_row(0).title).is_equal("3")
	assert_str(_part.get_row(4).title).is_equal("-1")


func test_a_row_is_as_wide_as_a_long_name_needs() -> void:
	var before: float = _part.get_row(0).size.x

	_part.show_layers(
		PackedInt32Array([2, 1, 0]), 1, [], PackedStringArray(["The highest roof", "", ""])
	)
	await get_tree().process_frame
	await get_tree().process_frame

	assert_float(_part.get_row(0).size.x).is_greater(before)
	assert_float(_part.get_row(1).size.x).is_equal(_part.get_row(0).size.x)
