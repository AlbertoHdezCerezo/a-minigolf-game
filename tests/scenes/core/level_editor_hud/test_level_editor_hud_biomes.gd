extends GdUnitTestSuite
## LevelEditorHud, the biome: its button is called by the level's biome and opens the
## biomes panel under it, with the rest of the HUD but another browser panel; the
## palettes panel takes its place when asked and gives its palette to the picked biome;
## and a browser panel keeps the inks of a card whatever the sky. ARC-21, EDIT-13.

const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")
const HUD: PackedScene = preload("res://scenes/core/level_editor_hud/level_editor_hud.tscn")
const TILES_PANEL: PackedScene = preload(
	"res://scenes/core/level_editor_hud/tools/tiles_panel/level_editor_tiles_panel.tscn"
)
const BIOME: PackedScene = preload("res://scenes/core/biome/biome.tscn")
const Parameters := preload("res://scenes/core/biome/biome_shader_parameters.gd")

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


func test_the_game_shows_the_level_s_biome_once_the_hud_has_started() -> void:
	var biome: Biome = auto_free(BIOME.instantiate())
	add_child(biome)
	var hud: LevelEditorHud = _new_hud()
	hud.biome_changed.connect(func(config: BiomeConfig) -> void: biome.config = config)
	hud.biome_id = &"coral_cliff"

	add_child(hud)
	# The pictures a panel asked for as it started would be drawn by now.
	await get_tree().process_frame
	await get_tree().process_frame

	var top: Vector3 = Parameters.read(Parameters.SKY_TOP_COLOR)
	var coral: Color = hud.get_level_biome().sky.top_color
	assert_vector(top).is_equal_approx(Vector3(coral.r, coral.g, coral.b), Vector3.ONE * 0.001)


func test_a_biome_it_has_before_it_starts_is_said_too() -> void:
	var hud: LevelEditorHud = _new_hud()
	var said: Array[BiomeConfig] = []
	hud.biome_changed.connect(func(config: BiomeConfig) -> void: said.append(config))
	hud.biome_id = &"coral_cliff"

	add_child(hud)

	assert_int(said.size()).is_equal(1)
	assert_str(said[0].resource_name).is_equal("Coral cliff")


func test_its_palettes_panel_is_told_the_biome_of_the_level() -> void:
	_hud.biome_id = &"coral_cliff"

	assert_object(_hud.get_level_biome()).is_not_null()
	assert_object(_hud.get_palettes_panel().shown_biome).is_same(_hud.get_level_biome())


func test_its_biome_button_is_called_by_the_biome_of_the_level() -> void:
	_hud.biome_id = &"moon_harbour"

	assert_str(_biome_button().text).is_equal("Moon harbour")


func test_its_biome_button_shows_the_sky_of_the_biome_of_the_level() -> void:
	_hud.biome_id = &"moon_harbour"

	var sky: SkyConfig = _hud.get_level_biome().sky
	var shown: Gradient = _biome_button().gradient
	assert_that(shown.colors[0]).is_equal(sky.top_color)
	assert_that(shown.colors[2]).is_equal(sky.bottom_color)


func test_a_press_on_the_biome_opens_the_biomes_panel_and_another_closes_it() -> void:
	assert_bool(_hud.get_biomes_panel().visible).is_false()

	_screen.tap(0, _biome_button().get_global_rect().get_center())
	assert_bool(_hud.get_biomes_panel().visible).is_true()

	_screen.tap(0, _biome_button().get_global_rect().get_center())
	assert_bool(_hud.get_biomes_panel().visible).is_false()


func test_its_biome_button_is_on_while_the_biomes_or_the_palettes_are_open() -> void:
	assert_bool(_biome_button().is_on).is_false()

	_hud.get_biomes_panel().status.is_open = true
	assert_bool(_biome_button().is_on).is_true()

	_hud.get_biomes_panel().palettes_requested.emit()
	assert_bool(_biome_button().is_on).is_true()

	_hud.get_palettes_panel().status.is_open = false
	assert_bool(_biome_button().is_on).is_false()


func test_the_rest_of_the_hud_stays_while_a_panel_is_open() -> void:
	var plain := Control.new()
	_hud.get_tools().get_options().add_child(plain)

	_hud.get_biomes_panel().status.is_open = true

	assert_bool(_hud.get_layers().is_visible_in_tree()).is_true()
	assert_bool(_hud.get_view_controls().is_visible_in_tree()).is_true()
	assert_bool(plain.is_visible_in_tree()).is_true()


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


func test_a_browser_panel_has_the_inks_of_a_card_whatever_the_sky() -> void:
	var browser: UiBrowserPanel = _hud.get_biomes_panel().get_browser()
	_hud.background = Color.BLACK
	var over_dark: Color = UiThemeConfig.ink_in(browser, UiThemeConfig.INK_MAIN)

	_hud.background = Color.WHITE

	assert_that(UiThemeConfig.ink_in(browser, UiThemeConfig.INK_MAIN)).is_equal(over_dark)
	assert_that(UiThemeConfig.ink_in(_hud, UiThemeConfig.INK_MAIN)).is_not_equal(over_dark)


func test_a_biome_asked_for_the_level_is_said_and_is_then_the_level_s() -> void:
	var used: Array[StringName] = []
	_hud.biome_used.connect(func(id: StringName) -> void: used.append(id))

	_hud.get_biomes_panel().biome_used.emit(&"ember_canyon")

	assert_array(used).is_equal([&"ember_canyon"])
	assert_str(_hud.biome_id).is_equal("ember_canyon")
	assert_str(_biome_button().text).is_equal("Ember canyon")


func test_the_biome_of_the_level_is_said_when_it_is_another() -> void:
	var said: Array[BiomeConfig] = []
	_hud.biome_changed.connect(func(biome: BiomeConfig) -> void: said.append(biome))

	_hud.biome_id = &"coral_cliff"

	assert_int(said.size()).is_equal(1)
	assert_str(said[0].resource_name).is_equal("Coral cliff")


func test_the_palettes_take_the_place_of_the_biomes_on_the_picked_biome() -> void:
	var biomes: LevelEditorBiomesPanel = _hud.get_biomes_panel()
	biomes.status.is_open = true
	biomes.status.picked_id = &"coral_cliff"

	biomes.palettes_requested.emit()

	assert_bool(biomes.visible).is_false()
	assert_bool(_hud.get_palettes_panel().visible).is_true()
	assert_object(_hud.get_palettes_panel().biome).is_same(biomes.get_picked_biome())


func test_a_palette_applied_goes_to_the_picked_biome_and_the_biomes_show_again() -> void:
	var biomes: LevelEditorBiomesPanel = _hud.get_biomes_panel()
	biomes.status.picked_id = &"coral_cliff"
	biomes.palettes_requested.emit()
	var palette: ColourPalette = ColourPalette.of(biomes.get_picked_biome())
	palette.colours[&"palette/flag_color"] = Color("#102030")

	_hud.get_palettes_panel().palette_applied.emit(palette)

	assert_that(biomes.get_picked_biome().palette.flag_color).is_equal(Color("#102030"))
	assert_bool(biomes.visible).is_true()
	assert_bool(_hud.get_palettes_panel().visible).is_false()


func test_a_press_on_the_biome_goes_back_from_the_palettes_to_the_biomes() -> void:
	_hud.get_biomes_panel().palettes_requested.emit()

	_screen.tap(0, _biome_button().get_global_rect().get_center())

	assert_bool(_hud.get_biomes_panel().visible).is_true()
	assert_bool(_hud.get_palettes_panel().visible).is_false()


func _biome_button() -> UiButton:
	return _hud.get_node("%Biome")


## Returns a HUD not yet in the tree, with the biomes of the game alone, whatever is
## saved on this device.
func _new_hud() -> LevelEditorHud:
	var hud: LevelEditorHud = auto_free(HUD.instantiate())
	hud.get_biomes_panel().library = BiomeLibrary.new(
		PackedStringArray([BiomeLibrary.SHIPPED_DIRECTORY])
	)
	return hud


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


## Adds a tiles panel, open, to the options of the tools, as whoever owns them does.
func _add_tiles() -> LevelEditorTilesPanel:
	var tiles: LevelEditorTilesPanel = TILES_PANEL.instantiate()
	var status := LevelEditorTilesPanelStatus.new()
	status.is_open = true
	tiles.status = status
	_hud.get_tools().get_options().add_child(tiles)
	return tiles
