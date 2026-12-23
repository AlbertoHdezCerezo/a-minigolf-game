extends GdUnitTestSuite
## LevelEditorTilePicker: it lists the kinds, the tiles and the favourites it is given,
## marks what is picked, and each of its controls asks for its change.

const TILESET: CourseTileset = preload("res://resources/core/tilesets/course_tiles.tres")
const KINDS: Dictionary[int, String] = {-1: "All", CourseTile.Kind.RAMP: "Ramps"}
const ICONS: Dictionary[int, StringName] = {
	-1: LevelEditorIcons.KIND_ALL, CourseTile.Kind.RAMP: LevelEditorIcons.KIND_RAMPS
}

var _picker: LevelEditorTilePicker
var _asked: Array[String]


func before_test() -> void:
	_picker = auto_free(LevelEditorTilePicker.new())
	_picker.tileset = TILESET
	add_child(_picker)
	_asked = []
	_picker.search_changed.connect(func(text: String) -> void: _asked.append("search " + text))
	_picker.kind_picked.connect(func(kind: int) -> void: _asked.append("kind %d" % kind))
	_picker.tile_picked.connect(func(id: StringName) -> void: _asked.append("pick " + id))
	_picker.favourite_toggled.connect(func(id: StringName) -> void: _asked.append("star " + id))
	_picker.erasing_picked.connect(func(is_on: bool) -> void: _asked.append("erase %s" % is_on))
	_picker.turn_requested.connect(func() -> void: _asked.append("turn"))
	_picker.variant_picked.connect(func(variant: String) -> void: _asked.append("walls " + variant))
	_picker.edges_toggled.connect(func(is_on: bool) -> void: _asked.append("edges %s" % is_on))


func test_the_picker_is_as_large_as_its_design_and_the_walls_hang_under_it() -> void:
	_picker.show_kinds(KINDS, ICONS, -1)
	_show([&"floor"], [], &"floor")
	await await_idle_frame()

	var size: Vector2 = _picker.get_combined_minimum_size()

	assert_float(size.x).is_equal(LevelEditorTilePicker.WIDTH)
	assert_vector(_node("TilesScroll").get_combined_minimum_size()).is_equal(
		LevelEditorTilePicker.LIST_SIZE
	)
	assert_float(_node("Walls").position.y).is_equal(size.y + LevelEditorTilePicker.GAP)
	assert_float(_node("Modes").position.y + LevelEditorTilePicker.MODE_HEIGHT).is_equal(size.y)


func test_the_kinds_are_pills_with_the_picked_one_on_and_a_click_asks_for_another() -> void:
	_picker.show_kinds(KINDS, ICONS, -1)

	assert_bool(_pill("All").button_pressed).is_true()
	assert_bool(_pill("Ramps").button_pressed).is_false()
	assert_object(_pill("Ramps").icon).is_not_null()

	_pill("Ramps").pressed.emit()

	assert_array(_asked).is_equal(["kind %d" % CourseTile.Kind.RAMP])
	assert_bool(_pill("Ramps").button_pressed).is_true()
	assert_bool(_pill("All").button_pressed).is_false()


func test_the_tiles_and_the_favourites_are_listed_with_the_picked_one_marked() -> void:
	_show([&"floor", &"tee", &"cup", &"gate"], [&"tee", &"gate"], &"tee")

	var tiles: Array[LevelEditorTileButton] = _picker.get_tile_buttons()
	var favourites: Array[LevelEditorTileButton] = _picker.get_favourite_buttons()

	assert_array(tiles.map(_name_of)).is_equal(["floor", "tee", "cup", "gate"])
	assert_array(favourites.map(_name_of)).is_equal(["tee", "gate"])
	assert_array(tiles.map(_is_picked)).is_equal([false, true, false, false])
	assert_array(tiles.map(_is_favourite)).is_equal([false, true, false, true])
	assert_array(favourites.map(_is_picked)).is_equal([true, false])
	assert_str(tiles[3].tile_name).is_equal("Gate")
	assert_object(favourites[0].star).is_null()
	assert_bool(_node("None").visible).is_false()


func test_a_list_that_shows_the_same_tiles_keeps_its_buttons() -> void:
	_show([&"floor", &"tee"], [&"tee"], &"floor")
	var before: Array[LevelEditorTileButton] = _picker.get_tile_buttons()

	_show([&"floor", &"tee"], [&"floor", &"tee"], &"tee")

	assert_array(_picker.get_tile_buttons()).is_equal(before)
	assert_bool(before[1].is_picked).is_true()
	assert_bool(before[0].is_favourite).is_true()
	assert_int(_picker.get_favourite_buttons().size()).is_equal(2)


func test_a_search_that_finds_nothing_says_so() -> void:
	_show([], [&"tee"], &"floor")

	assert_bool(_node("None").visible).is_true()
	assert_str((_node("None") as Label).text).is_equal("No tiles match")
	assert_int(_picker.get_tile_buttons().size()).is_equal(0)


func test_a_tile_asks_to_be_picked_and_its_star_for_a_favourite() -> void:
	_show([&"floor", &"gate"], [&"floor"], &"floor")

	_picker.get_tile_buttons()[1].button.pressed.emit()
	_picker.get_tile_buttons()[1].star.pressed.emit()
	_picker.get_favourite_buttons()[0].button.pressed.emit()

	assert_array(_asked).is_equal(["pick gate", "star gate", "pick floor"])


func test_the_search_line_asks_as_it_is_typed_on_and_shows_what_it_is_given() -> void:
	var line: LineEdit = _node("Search")

	line.text_changed.emit("ramp")
	_picker.show_search("gate")

	assert_array(_asked).is_equal(["search ramp"])
	assert_str(line.text).is_equal("gate")
	assert_str(line.placeholder_text).is_equal("Search tiles")


func test_draw_and_erase_ask_for_their_way_and_the_turn_for_a_turn() -> void:
	assert_bool(_pill("Draw").button_pressed).is_true()

	_pill("Erase").pressed.emit()
	assert_bool(_pill("Erase").button_pressed).is_true()
	assert_bool(_pill("Draw").button_pressed).is_false()

	_pill("Draw").pressed.emit()
	_pill("Turn").pressed.emit()

	assert_array(_asked).is_equal(["erase true", "erase false", "turn"])
	assert_bool(_pill("Draw").button_pressed).is_true()
	assert_str(_pill("Erase").key_hint).is_equal("Shift")
	assert_str(_pill("Turn").key_hint).is_equal("R")


func test_erase_shows_as_on_while_shift_is_held() -> void:
	_picker.show_modes(false, false)

	_shift(true)
	assert_bool(_pill("Erase").button_pressed).is_true()
	assert_bool(_pill("Draw").button_pressed).is_false()

	_shift(false)
	assert_bool(_pill("Erase").button_pressed).is_false()
	assert_array(_asked).is_empty()


func test_the_walls_of_the_tile_are_pills_after_edges_and_each_asks_for_itself() -> void:
	_picker.show_modes(false, true)
	_picker.show_variants(["Lane", "Open"], "Open")

	assert_bool(_pill("Edges").button_pressed).is_true()
	assert_bool(_pill("Variant Open").button_pressed).is_true()
	assert_bool(_pill("Variant Lane").button_pressed).is_false()

	_pill("Variant Lane").pressed.emit()
	_pill("Edges").button_pressed = false

	assert_array(_asked).is_equal(["walls Lane", "edges false"])
	assert_bool(_pill("Variant Lane").button_pressed).is_true()

	_picker.show_variants([], "")

	assert_object(_picker.find_child("Variant Lane", true, false)).is_null()


func test_the_name_of_the_tile_under_the_pointer_shows_above_it() -> void:
	_show([&"floor", &"bumper_post"], [], &"floor")
	await await_idle_frame()
	var tile: LevelEditorTileButton = _picker.get_tile_buttons()[1]
	var tip: Control = _node("Tip")

	tile.button.mouse_entered.emit()

	assert_bool(tip.visible).is_true()
	assert_str((tip.get_child(0) as Label).text).is_equal("Bumper post")
	assert_float(tip.global_position.y + tip.size.y).is_equal_approx(
		tile.global_position.y - LevelEditorTilePicker.TIP_GAP, 1.0
	)
	assert_float(tip.global_position.x + tip.size.x * 0.5).is_equal_approx(
		tile.global_position.x + tile.size.x * 0.5, 1.0
	)

	tile.button.mouse_exited.emit()

	assert_bool(tip.visible).is_false()


func _show(ids: Array[StringName], favourites: Array[StringName], picked: StringName) -> void:
	_picker.show_tiles(_tiles(ids), _tiles(favourites), picked, 0)


func _tiles(ids: Array[StringName]) -> Array[CourseTile]:
	var tiles: Array[CourseTile] = []
	for id: StringName in ids:
		tiles.append(TILESET.find(id))
	return tiles


func _node(node_name: String) -> Control:
	return _picker.find_child(node_name, true, false)


func _pill(pill_name: String) -> LevelEditorTilePill:
	return _picker.find_child(pill_name, true, false)


func _shift(is_down: bool) -> void:
	var key := InputEventKey.new()
	key.keycode = KEY_SHIFT
	key.pressed = is_down
	_picker._input(key)


func _name_of(tile: LevelEditorTileButton) -> String:
	return String(tile.name)


func _is_picked(tile: LevelEditorTileButton) -> bool:
	return tile.is_picked


func _is_favourite(tile: LevelEditorTileButton) -> bool:
	return tile.is_favourite
