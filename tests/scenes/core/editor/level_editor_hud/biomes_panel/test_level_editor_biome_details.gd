extends GdUnitTestSuite
## LevelEditorBiomeDetails: it shows one part of a biome at a time, the numbers the
## biome's sky has, the disc as on or off, and says what the person asks for. It changes
## no biome. EDIT-13, ARC-21.

const UiRootFixture := preload("res://tests/lib/ui/components/ui_root_fixture.gd")
const SCENE: PackedScene = preload(
	"res://scenes/core/editor/level_editor_hud/biomes_panel/level_editor_biome_details.tscn"
)

var _details: LevelEditorBiomeDetails
var _biome: BiomeConfig


func before_test() -> void:
	var root: UiRoot = auto_free(UiRootFixture.make())
	add_child(root)
	_details = SCENE.instantiate()
	root.add_child(_details)
	_biome = BiomeConfig.new().copy()
	_details.biome = _biome


func test_given_no_biome_it_shows_nothing() -> void:
	_details.biome = null

	assert_bool(_details.visible).is_false()


func test_its_picture_has_the_shape_of_the_game_s_screen() -> void:
	var screen: Vector2i = LevelEditorBiomeDetails.game_screen_size()
	var picture: UiPicture = _part("Screen")

	_details.screen_height = 200.0

	assert_float(picture.custom_minimum_size.y).is_equal(200.0)
	assert_float(picture.custom_minimum_size.x).is_equal_approx(200.0 * screen.x / screen.y, 0.01)
	assert_bool(screen.y > screen.x).is_true()


func test_its_picture_is_shorter_where_the_window_has_less_room_but_never_too_short() -> void:
	var picture: UiPicture = _part("Screen")
	var room: float = get_viewport().get_visible_rect().size.y - picture.global_position.y

	_details.room_under_screen = 0.0
	_details.least_screen_height = 64.0
	_details.screen_height = room + 400.0
	assert_float(picture.custom_minimum_size.y).is_equal_approx(room, 1.0)

	_details.least_screen_height = room + 100.0
	assert_float(picture.custom_minimum_size.y).is_equal_approx(room + 100.0, 1.0)


func test_its_picture_gets_shorter_as_what_holds_it_moves_down() -> void:
	var picture: UiPicture = _part("Screen")
	_details.least_screen_height = 64.0
	_details.screen_height = 1200.0
	await get_tree().process_frame
	var before: float = picture.custom_minimum_size.y

	_details.position.y += 40.0
	# It is told that it moved at the end of a frame.
	await get_tree().process_frame
	await get_tree().process_frame

	assert_float(picture.custom_minimum_size.y).is_equal_approx(before - 40.0, 1.0)


func test_it_shows_the_picture_it_is_given() -> void:
	var texture := ImageTexture.new()

	_details.screen = texture

	assert_object((_part("Screen") as UiPicture).texture).is_same(texture)


func test_it_shows_the_part_picked_and_no_other() -> void:
	_details.picked_section = LevelEditorBiomeDetails.Section.DISC

	assert_bool(_part("Disc").visible).is_true()
	for other: String in ["Colours", "Sky", "Light"]:
		assert_bool(_part(other).visible).is_false()


func test_it_has_a_swatch_for_every_colour_of_the_biome() -> void:
	for key: StringName in ColourPalette.keys():
		assert_bool(_details.get_swatch(key).visible).is_true()
	assert_that(_details.get_swatch(&"sky/disc_color").colour).is_equal(_biome.sky.disc_color)


func test_a_sky_shows_the_numbers_its_kind_has() -> void:
	assert_bool(_details.get_setting(&"sky_shape", &"tilt_degrees").visible).is_true()
	assert_bool(_details.get_setting(&"sky_shape", &"curve").visible).is_false()
	assert_bool(_details.get_setting(&"sky_shape", &"spread").visible).is_false()

	_biome.sky_shape = ArcsSkyShapeConfig.new()
	_details.biome = _biome

	assert_bool(_details.get_setting(&"sky_shape", &"curve").visible).is_true()
	assert_bool(_details.get_setting(&"sky_shape", &"spread").visible).is_false()


func test_a_sky_that_is_no_design_is_custom_and_one_that_is_names_it() -> void:
	var dome := ArcsSkyShapeConfig.new()
	dome.resource_name = "Dome"
	_details.designs = {&"dome": dome}
	var design: UiSelect = _part("Design")
	assert_str(design.options[design.picked_index]).is_equal(LevelEditorBiomeDetails.CUSTOM_DESIGN)

	_biome.sky_shape = ArcsSkyShapeConfig.new()
	_details.biome = _biome

	assert_str(design.options[design.picked_index]).is_equal("Dome")


func test_a_design_picked_is_said_by_its_id_and_custom_is_not() -> void:
	_details.designs = {&"dome": ArcsSkyShapeConfig.new()}
	var said: Array[StringName] = []
	_details.sky_design_picked.connect(func(id: StringName) -> void: said.append(id))
	var design: UiSelect = _part("Design")

	design.picked.emit(0)
	design.picked.emit(1)

	assert_array(said).is_equal([&"dome"])


func test_a_disc_of_no_size_is_off_and_its_other_numbers_cannot_be_moved() -> void:
	var has_disc: UiSwitch = _part("HasDisc")
	assert_bool(has_disc.is_on).is_false()
	assert_bool(_details.get_setting(&"sky_shape", &"disc_x").get_slider().is_disabled).is_true()

	_biome.sky_shape.disc_radius = 0.2
	_details.biome = _biome

	assert_bool(has_disc.is_on).is_true()
	assert_bool(_details.get_setting(&"sky_shape", &"disc_x").get_slider().is_disabled).is_false()


func test_turning_the_disc_on_asks_for_a_size_and_off_for_none() -> void:
	var said: Array[float] = []
	_details.setting_changed.connect(
		func(_section: StringName, setting: StringName, value: float) -> void:
			if setting == LevelEditorBiomeDetails.DISC_SIZE:
				said.append(value)
	)
	var has_disc: UiSwitch = _part("HasDisc")

	has_disc.toggled.emit(true)
	has_disc.toggled.emit(false)

	assert_array(said).is_equal([_details.new_disc_size, 0.0])


func test_a_number_moved_is_said_with_its_part_and_changes_no_biome() -> void:
	var said: Array[Array] = []
	_details.setting_changed.connect(
		func(section: StringName, setting: StringName, value: float) -> void:
			said.append([section, setting, value])
	)

	_details.get_setting(&"fog", &"top").value_changed.emit(-1.0)

	assert_array(said).is_equal([[&"fog", &"top", -1.0]])
	assert_float(_biome.fog.top).is_equal(FogConfig.new().top)


func test_changes_not_saved_are_marked_and_are_saved_or_given_up() -> void:
	var saved: BiomeConfig = _biome.copy()
	_biome.fog.top = -1.0
	_details.saved = saved
	_details.is_changed = true

	assert_bool(_details.get_setting(&"fog", &"top").is_changed).is_true()
	assert_bool(_details.get_setting(&"fog", &"bottom").is_changed).is_false()
	assert_bool(_part("Editing").visible).is_true()
	assert_bool(_part("Looking").visible).is_false()


func test_asked_to_delete_it_asks_again() -> void:
	_details.ask_to_delete()

	assert_bool(_part("Asking").visible).is_true()
	assert_bool(_part("Looking").visible).is_false()


func _part(part_name: String) -> Control:
	return _details.get_node("%" + part_name)
