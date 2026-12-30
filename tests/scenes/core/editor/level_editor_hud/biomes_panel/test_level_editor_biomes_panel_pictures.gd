extends GdUnitTestSuite
## LevelEditorBiomesPanel, the pictures: every biome listed has one, the picked one has
## another in the shape of the game's screen, none is drawn while the panel is closed,
## and the game shows the level's biome again afterwards. EDIT-13, ARC-21.

const Parameters := preload("res://scenes/core/world/biome/biome_shader_parameters.gd")
const Stage := preload(
	"res://tests/scenes/core/editor/level_editor_hud/biomes_panel/biomes_panel_stage.gd"
)

var _stage: Stage


func before_test() -> void:
	_stage = Stage.new(self)
	await _stage.settle()


func after_test() -> void:
	_stage.clean_up()


func test_every_biome_listed_is_given_its_picture() -> void:
	for id: StringName in _stage.ids():
		assert_bool(_stage.item(id).needs_picture()).is_false()


func test_the_picked_biome_shows_in_the_shape_of_the_screen_and_not_over_its_details() -> void:
	await _stage.pick(&"dusk")

	assert_bool(_stage.panel.get_browser().has_picked_picture).is_false()
	assert_bool(_stage.shows("Screen")).is_true()
	assert_object(_stage.panel.get_details().screen).is_not_null()


func test_a_panel_closed_after_a_picture_was_asked_for_does_not_draw_it() -> void:
	_stage.panel.get_browser().nothing_picked_action_pressed.emit()

	_stage.status.is_open = false
	await _stage.settle()

	assert_bool(_stage.item(&"new_biome").needs_picture()).is_true()


func test_a_closed_panel_draws_no_picture_until_it_opens() -> void:
	_stage.status.is_open = false
	_stage.panel.get_browser().nothing_picked_action_pressed.emit()
	await _stage.settle()
	assert_bool(_stage.item(&"new_biome").needs_picture()).is_true()

	_stage.status.is_open = true
	await _stage.settle()

	assert_bool(_stage.item(&"new_biome").needs_picture()).is_false()


func test_the_game_shows_the_level_s_biome_again_after_the_pictures_are_drawn() -> void:
	await _stage.pick(&"dusk")
	_stage.panel.get_details().setting_changed.emit(&"fog", &"strength", 0.3)
	await _stage.settle()

	var level: BiomeConfig = _stage.panel.get_level_biome()
	assert_that(Parameters.read(Parameters.FOG_STRENGTH)).is_equal(level.fog.strength)
	var flag: Color = Parameters.read(Parameters.FLAG_COLOR)
	assert_bool(flag.is_equal_approx(Stage.MOON_FLAG)).is_true()
