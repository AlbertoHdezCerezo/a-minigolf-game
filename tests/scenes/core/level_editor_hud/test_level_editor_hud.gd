extends GdUnitTestSuite
## LevelEditorHud: it shows whether the level is saved and what can be undone, and asks
## for what the person presses at its top right. ARC-21, ARC-20.

const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")
const HUD: PackedScene = preload("res://scenes/core/level_editor_hud/level_editor_hud.tscn")

## More frames than the tooltip waits before it opens.
const MAX_FRAMES: int = 600

var _hud: LevelEditorHud
var _screen: FakeTouchScreen
var _asked: Array[StringName] = []


func before_test() -> void:
	_asked = []
	_hud = auto_free(HUD.instantiate())
	add_child(_hud)
	_hud.undo_requested.connect(_asked.append.bind(&"undo"))
	_hud.redo_requested.connect(_asked.append.bind(&"redo"))
	_hud.save_requested.connect(_asked.append.bind(&"save"))
	_hud.play_requested.connect(_asked.append.bind(&"play"))
	_screen = FakeTouchScreen.new(get_viewport())
	# The containers give the buttons their places on the next frame.
	await get_tree().process_frame


func test_given_no_settings_it_makes_its_own() -> void:
	assert_object(_hud.settings).is_not_null()
	assert_object(_hud.theme).is_not_null()


func test_settings_it_is_given_are_kept() -> void:
	var given := UiSettings.new()
	var hud: LevelEditorHud = auto_free(HUD.instantiate())
	hud.settings = given

	add_child(hud)

	assert_object(hud.settings).is_same(given)
	assert_object(hud.theme).is_not_null()


func test_its_buttons_are_a_large_space_from_the_corner() -> void:
	var scales: UiScalesConfig = _hud.ui_theme.scales
	var play: Control = _hud.get_node("%Play")

	var right: float = _hud.get_global_rect().end.x - play.get_global_rect().end.x
	assert_float(right).is_equal_approx(scales.space_xl, 0.5)
	assert_float(play.get_global_rect().position.y).is_greater_equal(scales.space_lg)


func test_the_pointer_resting_on_a_button_names_it() -> void:
	var tooltip: UiTooltip = _hud.get_node("%Tooltip")
	var motion := InputEventMouseMotion.new()
	motion.position = (_hud.get_node("%Save") as Control).get_global_rect().get_center()
	motion.global_position = motion.position
	get_viewport().push_input(motion, true)

	for frame: int in MAX_FRAMES:
		if tooltip.visible:
			break
		await get_tree().process_frame

	assert_object(tooltip.get_named()).is_same(_hud.get_node("%Save"))


func test_a_press_on_save_and_on_play_asks_for_each() -> void:
	_tap(&"Save")
	_tap(&"Play")

	assert_array(_asked).is_equal([&"save", &"play"])


func test_with_nothing_to_undo_or_do_again_a_press_asks_nothing() -> void:
	_tap(&"Undo")
	_tap(&"Redo")

	assert_array(_asked).is_empty()


func test_with_a_change_to_undo_a_press_on_undo_asks_to_undo() -> void:
	_hud.can_undo = true

	_tap(&"Undo")

	assert_array(_asked).is_equal([&"undo"])


func test_with_a_change_to_do_again_a_press_on_redo_asks_to_redo() -> void:
	_hud.can_redo = true

	_tap(&"Redo")

	assert_array(_asked).is_equal([&"redo"])


func test_a_saved_level_says_so_with_its_file() -> void:
	_hud.file_name = "first_tiles.json"

	assert_str(_save_state().text).is_equal("Saved · first_tiles.json")
	assert_int(_save_state().tone).is_equal(UiChip.Tone.POSITIVE)


func test_a_level_with_changes_says_it_is_not_saved() -> void:
	_hud.is_saved = false

	assert_str(_save_state().text).is_equal("Not saved")
	_hud.file_name = "first_tiles.json"
	assert_str(_save_state().text).is_equal("Not saved · first_tiles.json")
	assert_int(_save_state().tone).is_equal(UiChip.Tone.DANGER)


func test_it_shows_the_biomes_with_the_level_s_one_picked() -> void:
	_hud.biomes = PackedStringArray(["Meadow", "Desert"])
	_hud.picked_biome = 1

	var select: UiSelect = _hud.get_node("%Biome")
	assert_array(select.options).is_equal(PackedStringArray(["Meadow", "Desert"]))
	assert_int(select.picked_index).is_equal(1)


func test_a_biome_picked_in_the_list_is_said() -> void:
	_hud.biomes = PackedStringArray(["Meadow", "Desert"])
	var picked: Array[int] = []
	_hud.biome_picked.connect(func(index: int) -> void: picked.append(index))

	(_hud.get_node("%Biome") as UiSelect).picked.emit(1)

	assert_array(picked).is_equal([1])
	assert_int(_hud.picked_biome).is_equal(1)


func test_the_buttons_by_the_biome_ask_to_edit_it_and_for_a_new_one() -> void:
	assert_bool((_hud.get_node("%BiomeEdit") as UiIconButton).is_disabled).is_true()
	_hud.biomes = PackedStringArray(["Meadow"])
	_hud.biome_edit_requested.connect(_asked.append.bind(&"edit"))
	_hud.biome_new_requested.connect(_asked.append.bind(&"new"))

	_tap(&"BiomeEdit")
	_tap(&"BiomeNew")

	assert_array(_asked).is_equal([&"edit", &"new"])


func test_its_parts_are_at_their_sides_of_the_screen() -> void:
	var middle: Vector2 = _hud.get_global_rect().get_center()

	assert_float(_hud.get_layers().get_global_rect().end.x).is_less(middle.x)
	assert_float(_hud.get_tools().get_global_rect().position.x).is_greater(middle.x)
	assert_float(_hud.get_view_controls().get_global_rect().position.y).is_greater(middle.y)
	var name_middle: float = _hud.get_level_name().get_global_rect().get_center().x
	assert_float(name_middle).is_equal_approx(middle.x, 2.0)


func test_a_control_that_comes_later_is_named_by_the_tip() -> void:
	_hud.get_layers().show_layers(PackedInt32Array([0]), 0)

	var eye: UiIconButton = _hud.get_layers().get_eye(0)
	assert_bool(eye.hovered.get_connections().is_empty()).is_false()


func _save_state() -> UiChip:
	return _hud.get_node("%SaveState")


func _tap(button: StringName) -> void:
	var control: Control = _hud.get_node("%" + button)
	_screen.tap(0, control.get_global_rect().get_center())
