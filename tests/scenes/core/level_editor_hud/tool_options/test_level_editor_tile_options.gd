extends GdUnitTestSuite
## LevelEditorTileOptions: it lists the tiles it is given, hides those the search and the
## kind leave out, and says what the person picks. ARC-21.

const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")
const UiRootFixture := preload("res://tests/lib/ui/components/ui_root_fixture.gd")
const BUTTON: PackedScene = preload("res://lib/ui/components/ui_button.tscn")
const SCENE: PackedScene = preload(
	"res://scenes/core/level_editor_hud/tool_options/level_editor_tile_options.tscn"
)

var _screen: FakeTouchScreen
var _root: UiRoot
var _part: LevelEditorTileOptions
var _said: Array[Array] = []


func before_test() -> void:
	_root = auto_free(UiRootFixture.make())
	add_child(_root)
	_part = SCENE.instantiate()
	_root.add_child(_part)
	_part.position = Vector2(40.0, 40.0)
	_screen = FakeTouchScreen.new(get_viewport())
	_said = []
	_part.tiles = [
		_tile(&"floor", "Floor", CourseTile.Kind.FLAT),
		_tile(&"ramp_1", "Ramp, 1 step", CourseTile.Kind.RAMP),
		_tile(&"gate", "Gate", CourseTile.Kind.OBSTACLE),
	]
	_part.tile_picked.connect(func(id: StringName) -> void: _said.append([&"tile", id]))
	_part.favourite_toggled.connect(
		func(id: StringName, is_on: bool) -> void: _said.append([&"favourite", id, is_on])
	)
	# The containers give the controls their places on the next frame.
	await get_tree().process_frame
	await get_tree().process_frame


func _tile(id: StringName, title: String, kind: CourseTile.Kind) -> CourseTile:
	var tile := CourseTile.new()
	tile.id = id
	tile.display_name = title
	tile.kind = kind
	return tile


func _tap(node: Node) -> void:
	_screen.tap(0, (node as Control).get_global_rect().get_center())


func _shown() -> Array[bool]:
	var shown: Array[bool] = []
	for index: int in _part.tiles.size():
		shown.append(_part.get_cell(index).visible)
	return shown


func test_it_lists_each_tile_drawn_by_a_preview_of_its_own() -> void:
	assert_array(_shown()).is_equal([true, true, true])
	for index: int in _part.tiles.size():
		assert_object(_part.get_preview(index).tile).is_same(_part.tiles[index])
		assert_object(_part.get_cell(index).picture).is_same(_part.get_preview(index).get_texture())
	assert_str(_part.get_cell(1).hint).is_equal("Ramp, 1 step")


func test_words_searched_for_hide_the_tiles_they_leave_out() -> void:
	(_part.get_node("%Search") as UiSearchField).text_edited.emit(" RAMP ")

	assert_array(_shown()).is_equal([false, true, false])


func test_a_kind_hides_the_tiles_of_the_others() -> void:
	var obstacles: int = LevelEditorTileOptions.KINDS.keys().find(CourseTile.Kind.OBSTACLE)

	(_part.get_node("%Kinds") as UiChoice).picked.emit(obstacles)

	assert_array(_shown()).is_equal([false, false, true])


func test_the_starred_kind_shows_the_favourites_alone() -> void:
	_part.favourites = [&"floor"]
	var starred: int = LevelEditorTileOptions.KINDS.keys().find(LevelEditorTileOptions.FAVOURITES)

	(_part.get_node("%Kinds") as UiChoice).picked.emit(starred)

	assert_array(_shown()).is_equal([true, false, false])
	assert_bool(_part.get_cell(0).is_marked).is_true()


func test_a_press_on_a_tile_picks_it() -> void:
	_tap(_part.get_cell(2))

	assert_array(_said).is_equal([[&"tile", &"gate"]])
	assert_str(_part.picked_tile).is_equal("gate")


func test_a_tile_marked_is_said_as_a_favourite() -> void:
	_part.get_cell(1).marked.emit(true)

	assert_array(_said).is_equal([[&"favourite", &"ramp_1", true]])


func test_tiles_given_again_keep_the_pictures_they_had() -> void:
	var first: UiThumbnail = _part.get_cell(0)
	var preview: LevelEditorTilePreview = _part.get_preview(0)
	var course: Course = preview.get_course()

	_part.tiles = _part.tiles.slice(0, 2)

	assert_object(_part.get_cell(0)).is_same(first)
	assert_object(_part.get_preview(0)).is_same(preview)
	assert_object(preview.get_course()).is_same(course)
	assert_int((_part.get_node("%Tiles") as UiGridList).get_cells().size()).is_equal(2)


func test_a_tile_starred_is_kept_among_the_favourites() -> void:
	var starred: int = LevelEditorTileOptions.KINDS.keys().find(LevelEditorTileOptions.FAVOURITES)
	(_part.get_node("%Kinds") as UiChoice).picked.emit(starred)

	_part.get_cell(2).marked.emit(true)

	assert_array(_part.favourites).is_equal([&"gate"])
	assert_array(_shown()).is_equal([false, false, true])


func test_a_press_on_the_card_does_not_reach_what_is_behind_it() -> void:
	var presses: Array[bool] = []
	var behind: UiButton = BUTTON.instantiate()
	_root.add_child(behind)
	_root.move_child(behind, _part.get_index())
	var card: Control = _part.get_node("%Card")
	behind.position = card.global_position
	behind.custom_minimum_size = card.size
	behind.pressed.connect(func() -> void: presses.append(true))
	await get_tree().process_frame

	_screen.tap(0, card.global_position + Vector2(card.size.x / 2.0, 4.0))

	assert_array(presses).is_empty()


func test_with_no_keyboard_the_keys_are_not_shown() -> void:
	var shortcuts: Control = _part.get_node("%Shortcuts")
	assert_bool(shortcuts.visible).is_true()

	_root.settings.has_keyboard = false

	assert_bool(shortcuts.visible).is_false()


func test_a_key_said_to_be_held_is_lit() -> void:
	var erase: UiKeyHint = _part.get_node("%EraseKey")
	var turn: UiKeyHint = _part.get_node("%TurnKey")

	_part.is_erase_held = true

	assert_bool(erase.is_lit).is_true()
	assert_bool(turn.is_lit).is_false()

	_part.is_erase_held = false
	_part.is_turn_held = true

	assert_bool(erase.is_lit).is_false()
	assert_bool(turn.is_lit).is_true()
