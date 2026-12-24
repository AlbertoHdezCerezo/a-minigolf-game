extends GdUnitTestSuite
## LevelEditorTileOptions: it lists the tiles it is given, hides those the search and the
## kind leave out, and says what the person picks. ARC-21.

const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")
const UiRootFixture := preload("res://tests/lib/ui/components/ui_root_fixture.gd")
const SCENE: PackedScene = preload(
	"res://scenes/core/level_editor_hud/tool_options/level_editor_tile_options.tscn"
)

var _screen: FakeTouchScreen
var _part: LevelEditorTileOptions
var _said: Array[Array] = []


func before_test() -> void:
	var root: UiRoot = auto_free(UiRootFixture.make())
	add_child(root)
	_part = SCENE.instantiate()
	root.add_child(_part)
	_part.position = Vector2(40.0, 40.0)
	_screen = FakeTouchScreen.new(get_viewport())
	_said = []
	_part.tiles = [
		_tile(&"floor", "Floor", CourseTile.Kind.FLAT, {"Open": 0, "Walled": 15}),
		_tile(&"ramp_1", "Ramp, 1 step", CourseTile.Kind.RAMP),
		_tile(&"gate", "Gate", CourseTile.Kind.OBSTACLE),
	]
	_part.tile_picked.connect(func(id: StringName) -> void: _said.append([&"tile", id]))
	_part.favourite_toggled.connect(
		func(id: StringName, is_on: bool) -> void: _said.append([&"favourite", id, is_on])
	)
	_part.erasing_picked.connect(func(is_on: bool) -> void: _said.append([&"erasing", is_on]))
	_part.turn_requested.connect(func() -> void: _said.append([&"turn"]))
	_part.variant_picked.connect(func(name: String) -> void: _said.append([&"walls", name]))
	_part.edges_toggled.connect(func(is_on: bool) -> void: _said.append([&"edges", is_on]))
	# The containers give the controls their places on the next frame.
	await get_tree().process_frame
	await get_tree().process_frame


func _tile(
	id: StringName, title: String, kind: CourseTile.Kind, variants: Dictionary = {}
) -> CourseTile:
	var tile := CourseTile.new()
	tile.id = id
	tile.display_name = title
	tile.kind = kind
	tile.wall_variants.assign(variants)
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

	(_part.get_node("%Kinds") as UiSelect).picked.emit(obstacles)

	assert_array(_shown()).is_equal([false, false, true])


func test_the_starred_kind_shows_the_favourites_alone() -> void:
	_part.favourites = [&"floor"]
	var starred: int = LevelEditorTileOptions.KINDS.keys().find(LevelEditorTileOptions.FAVOURITES)

	(_part.get_node("%Kinds") as UiSelect).picked.emit(starred)

	assert_array(_shown()).is_equal([true, false, false])
	assert_bool(_part.get_cell(0).is_marked).is_true()


func test_a_press_on_a_tile_picks_it() -> void:
	_tap(_part.get_cell(2))

	assert_array(_said).is_equal([[&"tile", &"gate"]])
	assert_str(_part.picked_tile).is_equal("gate")


func test_a_tile_marked_is_said_as_a_favourite() -> void:
	_part.get_cell(1).marked.emit(true)

	assert_array(_said).is_equal([[&"favourite", &"ramp_1", true]])


func test_the_walls_of_the_picked_tile_are_listed_and_one_picked_is_said() -> void:
	var walls: UiSelect = _part.get_node("%Walls")
	assert_bool(walls.visible).is_false()

	_part.picked_tile = &"floor"
	walls.picked.emit(1)

	assert_array(walls.options).is_equal(PackedStringArray(["Open", "Walled"]))
	assert_bool(walls.visible).is_true()
	assert_bool((_part.get_node("%WallsTitle") as Label).visible).is_true()
	assert_array(_said).is_equal([[&"walls", "Walled"]])


func test_erase_the_turn_and_the_edges_are_said() -> void:
	_tap((_part.get_node("%Mode") as UiChoice).get_button(1))
	_tap(_part.get_node("%Turn"))
	_tap(_part.get_node("%Edges"))

	assert_array(_said).is_equal([[&"erasing", true], [&"turn"], [&"edges", true]])
	assert_bool(_part.is_editing_edges).is_true()


func test_tiles_given_again_keep_the_pictures_they_had() -> void:
	var first: UiThumbnail = _part.get_cell(0)
	var preview: LevelEditorTilePreview = _part.get_preview(0)
	var course: Course = preview.get_course()

	_part.tiles = _part.tiles.slice(0, 2)

	assert_object(_part.get_cell(0)).is_same(first)
	assert_object(_part.get_preview(0)).is_same(preview)
	assert_object(preview.get_course()).is_same(course)
	assert_int((_part.get_node("%Tiles") as UiGridList).get_cells().size()).is_equal(2)


func test_a_tile_picked_takes_its_first_walls_when_it_has_not_those_picked() -> void:
	_part.picked_tile = &"floor"
	_part.picked_variant = "Walled"

	_tap(_part.get_cell(1))
	assert_str(_part.picked_variant).is_empty()

	_tap(_part.get_cell(0))
	assert_str(_part.picked_variant).is_equal("Open")


func test_a_tile_starred_is_kept_among_the_favourites() -> void:
	var starred: int = LevelEditorTileOptions.KINDS.keys().find(LevelEditorTileOptions.FAVOURITES)
	(_part.get_node("%Kinds") as UiSelect).picked.emit(starred)

	_part.get_cell(2).marked.emit(true)

	assert_array(_part.favourites).is_equal([&"gate"])
	assert_array(_shown()).is_equal([false, false, true])


func test_tiles_drawn_again_are_baked_again() -> void:
	var course: Course = _part.get_preview(1).get_course()

	_part.redraw_tiles()

	assert_object(_part.get_preview(1).get_course()).is_not_same(course)
