extends GdUnitTestSuite
## LevelEditorHud, its browser panels: one at a time. The one of the picked tool, as the
## tiles, is out of the way while the biomes or the palettes are open, and closes them by
## opening, or by a press on its tool. ARC-21, EDIT-13.

const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")
const HUD: PackedScene = preload("res://scenes/core/editor/level_editor_hud/level_editor_hud.tscn")
const TILES_PANEL: PackedScene = preload(
	"res://scenes/core/editor/level_editor_hud/tools/tiles_panel/level_editor_tiles_panel.tscn"
)

var _hud: LevelEditorHud
var _screen: FakeTouchScreen


func before_test() -> void:
	_hud = auto_free(HUD.instantiate())
	add_child(_hud)
	# The biomes of the game alone, whatever is saved on this device.
	_hud.get_biomes_panel().library = BiomeLibrary.new(
		PackedStringArray([BiomeLibrary.SHIPPED_DIRECTORY])
	)
	_screen = FakeTouchScreen.new(get_viewport())
	# The containers give the buttons their places on the next frame.
	await get_tree().process_frame


func test_the_browser_panel_of_the_picked_tool_is_out_of_the_way_while_another_is_open() -> void:
	var tiles: LevelEditorTilesPanel = _add_tiles()
	assert_bool(tiles.is_visible_in_tree()).is_true()

	_hud.get_biomes_panel().status.is_open = true
	assert_bool(tiles.is_visible_in_tree()).is_false()

	_hud.get_biomes_panel().status.is_open = false
	assert_bool(tiles.is_visible_in_tree()).is_true()


func test_a_tool_picked_that_shows_a_browser_panel_closes_the_one_that_is_open() -> void:
	var tiles: LevelEditorTilesPanel = _add_tiles()
	_hud.get_biomes_panel().status.is_open = true

	_hud.get_tools().picked.emit(0)
	await get_tree().process_frame

	assert_bool(_hud.get_biomes_panel().status.is_open).is_false()
	assert_bool(tiles.is_visible_in_tree()).is_true()


func test_a_press_on_the_tool_already_picked_brings_its_panel_back_from_the_biomes() -> void:
	var tiles: LevelEditorTilesPanel = _add_tiles()
	_hud.get_biomes_panel().status.is_open = true

	await _press_the_picked_tool()

	assert_bool(_hud.get_biomes_panel().visible).is_false()
	assert_bool(tiles.is_visible_in_tree()).is_true()


func test_a_press_on_the_tool_already_picked_brings_its_panel_back_from_the_palettes() -> void:
	var tiles: LevelEditorTilesPanel = _add_tiles()
	_hud.get_biomes_panel().palettes_requested.emit()

	await _press_the_picked_tool()

	assert_bool(_hud.get_palettes_panel().visible).is_false()
	assert_bool(tiles.is_visible_in_tree()).is_true()


func test_a_tool_picked_that_shows_no_browser_panel_leaves_the_open_one() -> void:
	var tiles: LevelEditorTilesPanel = _add_tiles()
	tiles.status.is_open = false
	_hud.get_biomes_panel().status.is_open = true

	_hud.get_tools().picked.emit(1)
	await get_tree().process_frame

	assert_bool(_hud.get_biomes_panel().status.is_open).is_true()


func test_the_tiles_opened_from_the_picked_tile_close_the_panel_that_is_open() -> void:
	var tiles: LevelEditorTilesPanel = _add_tiles()
	tiles.status.is_open = false
	_hud.get_biomes_panel().status.is_open = true
	# The containers give the picked tile its place on the next frame.
	await get_tree().process_frame

	_screen.tap(0, tiles.get_picked().get_thumbnail().get_global_rect().get_center())

	assert_bool(_hud.get_biomes_panel().status.is_open).is_false()
	assert_bool(tiles.get_browser().is_visible_in_tree()).is_true()


func test_the_tiles_shut_while_out_of_the_way_leave_the_picked_tile_in_view() -> void:
	var tiles: LevelEditorTilesPanel = _add_tiles()
	_hud.get_biomes_panel().status.is_open = true

	tiles.status.is_open = false

	assert_bool(tiles.get_picked().is_visible_in_tree()).is_true()
	assert_bool(_hud.get_biomes_panel().status.is_open).is_true()


func test_the_palettes_take_the_place_of_the_biomes_with_the_tiles_out_of_the_way() -> void:
	var tiles: LevelEditorTilesPanel = _add_tiles()
	_hud.get_biomes_panel().status.is_open = true

	_hud.get_biomes_panel().palettes_requested.emit()

	assert_bool(_hud.get_palettes_panel().visible).is_true()
	assert_bool(_hud.get_biomes_panel().visible).is_false()
	assert_bool(tiles.is_visible_in_tree()).is_false()


## Adds a tiles panel, open, to the options of the tools, as whoever owns them does.
func _add_tiles() -> LevelEditorTilesPanel:
	var tiles: LevelEditorTilesPanel = TILES_PANEL.instantiate()
	var status := LevelEditorTilesPanelStatus.new()
	status.is_open = true
	tiles.status = status
	_hud.get_tools().get_options().add_child(tiles)
	return tiles


## Gives the HUD two tools and presses the first, which is the picked one.
func _press_the_picked_tool() -> void:
	var tools: LevelEditorTools = _hud.get_tools()
	tools.icons = [PlaceholderTexture2D.new(), PlaceholderTexture2D.new()] as Array[Texture2D]
	# The containers give the buttons their places on the next frames.
	await get_tree().process_frame
	await get_tree().process_frame
	var button: Control = (tools.get_node("%Choice") as UiChoice).get_button(0)
	_screen.tap(0, button.get_global_rect().get_center())
	# The HUD makes room at the end of the frame.
	await get_tree().process_frame
