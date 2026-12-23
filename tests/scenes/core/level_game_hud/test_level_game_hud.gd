extends GdUnitTestSuite
## LevelGameHud: it shows the shots and the time it is told, the time as minutes and seconds
## and faint until the first shot; a holed hole gets a mark in place of the shot icon; its
## pill sits in the top left corner of the safe area; its ink follows the background; and the
## zoom shows right of the pill only while the view is zoomed in. FLOW-05, HUD-01, HUD-02,
## PLAT-07, ART-01.

const LEVEL_GAME_HUD: PackedScene = preload("res://scenes/core/level_game_hud/level_game_hud.tscn")
const TOLERANCE: float = 0.0001
const DARK_SKY: Color = Color("#3A3647")
const LIGHT_SKY: Color = Color("#BFE3DC")
## A phone screen in portrait, with and without a Dynamic Island and a home indicator.
const WITH_INSETS: Rect2 = Rect2(0.0, 62.0, 402.0, 778.0)
const WHOLE_SCREEN: Rect2 = Rect2(0.0, 0.0, 402.0, 874.0)

var _hud: LevelGameHud
var _config: LevelGameHudConfig
var _pill: Control
var _shots: RollingText
var _time: RollingText
var _shot_icon: TextureRect


func before_test() -> void:
	_config = LevelGameHudConfig.new()
	_hud = auto_free(LEVEL_GAME_HUD.instantiate())
	_hud.config = _config
	add_child(_hud)
	_pill = _hud.get_node("%Pill")
	_shots = _hud.get_node("%Shots")
	_time = _hud.get_node("%Time")
	_shot_icon = _hud.get_node("%ShotIcon")


func test_seconds_are_written_as_minutes_and_seconds() -> void:
	assert_str(LevelGameHud.format_time(67)).is_equal("1:07")
	assert_str(LevelGameHud.format_time(600)).is_equal("10:00")


func test_less_than_a_minute_is_written_with_a_zero_minute() -> void:
	assert_str(LevelGameHud.format_time(0)).is_equal("0:00")
	assert_str(LevelGameHud.format_time(5)).is_equal("0:05")


func test_the_hud_starts_with_no_shot_and_no_time() -> void:
	assert_str(_shots.text).is_equal("0")
	assert_str(_time.text).is_equal("0:00")


func test_the_shots_it_is_told_are_shown() -> void:
	_hud.show_shots(12)

	assert_str(_shots.text).is_equal("12")


func test_the_pill_keeps_its_width_when_the_shots_reach_two_digits() -> void:
	_hud.show_shots(9)
	var width: float = _pill.get_combined_minimum_size().x

	_hud.show_shots(10)

	assert_float(_pill.get_combined_minimum_size().x).is_equal_approx(width, TOLERANCE)


func test_a_digit_that_changes_slides() -> void:
	_hud.reduces_motion = false

	_hud.show_shots(1)

	assert_str(_leaving_units(_shots)).is_equal("0")


func test_a_digit_changes_at_once_when_motion_is_reduced() -> void:
	_hud.reduces_motion = true

	_hud.show_shots(1)

	assert_str(_shots.text).is_equal("1")
	assert_str(_leaving_units(_shots)).is_empty()


func test_the_pill_keeps_its_width_when_the_time_reaches_ten_minutes() -> void:
	_hud.show_time(599)
	var width: float = _pill.get_combined_minimum_size().x

	_hud.show_time(600)

	assert_float(_pill.get_combined_minimum_size().x).is_equal_approx(width, TOLERANCE)


func test_the_time_it_is_told_is_shown() -> void:
	_hud.show_time(67)

	assert_str(_time.text).is_equal("1:07")


func test_the_time_is_faint_until_the_first_shot() -> void:
	assert_float(_time.modulate.a).is_equal_approx(_config.waiting_time_opacity, TOLERANCE)

	_hud.show_shots(1)

	assert_float(_time.modulate.a).is_equal_approx(1.0, TOLERANCE)


func test_the_time_is_faint_again_when_the_shots_go_back_to_zero() -> void:
	_hud.show_shots(1)

	_hud.show_shots(0)

	assert_float(_time.modulate.a).is_equal_approx(_config.waiting_time_opacity, TOLERANCE)


func test_a_holed_hole_gets_a_mark_in_place_of_the_shot_icon() -> void:
	var shot_icon: Texture2D = _shot_icon.texture

	_hud.show_holed(true)

	assert_object(_shot_icon.texture).is_not_same(shot_icon)
	assert_object(_shot_icon.modulate).is_equal(_config.light_accent)


func test_a_hole_in_play_again_gets_its_shot_icon_back() -> void:
	var shot_icon: Texture2D = _shot_icon.texture
	_hud.show_holed(true)

	_hud.show_holed(false)

	assert_object(_shot_icon.texture).is_same(shot_icon)
	assert_object(_shot_icon.modulate).is_equal(_config.light_ink)


func test_the_pill_sits_under_the_top_inset_of_the_safe_area() -> void:
	_hud.place_in(WITH_INSETS)

	var expected := Vector2(_config.margin, WITH_INSETS.position.y + _config.safe_area_gap)
	assert_vector(_pill.position).is_equal_approx(expected, Vector2.ONE * TOLERANCE)
	assert_bool(WITH_INSETS.encloses(_pill.get_rect())).is_true()


func test_the_pill_keeps_its_margin_on_a_screen_with_no_insets() -> void:
	_hud.place_in(WHOLE_SCREEN)

	var expected := Vector2(_config.margin, _config.margin)
	assert_vector(_pill.position).is_equal_approx(expected, Vector2.ONE * TOLERANCE)


func test_the_pill_moves_when_its_margin_is_tuned() -> void:
	_config.set_value(&"margin", 24.0)

	assert_float(_pill.position.x).is_equal_approx(24.0, TOLERANCE)


func test_the_ink_is_light_over_a_dark_background() -> void:
	_hud.use_ink_for(DARK_SKY)

	assert_object(_shots.modulate).is_equal(_config.light_ink)


func test_the_ink_is_dark_over_a_light_background() -> void:
	_hud.use_ink_for(LIGHT_SKY)

	assert_object(_shots.modulate).is_equal(_config.dark_ink)


func test_the_zoom_shows_right_of_the_pill_only_while_zoomed_in() -> void:
	var zoom: RollingText = _hud.get_node("%Zoom")
	_config.zoom_fade_time = 0.0
	var hidden_at_start: float = zoom.modulate.a

	_hud.show_zoom(1.52)
	var shown: float = zoom.modulate.a
	var written: String = zoom.text
	_hud.show_zoom(1.0)

	assert_float(hidden_at_start).is_equal(0.0)
	assert_float(shown).is_equal_approx(_config.zoom_opacity, TOLERANCE)
	assert_str(written).is_equal("150%")
	assert_float(zoom.position.x).is_greater(_pill.position.x + _pill.size.x)
	assert_float(zoom.modulate.a).is_equal(0.0)


## The text sliding out of the last character of [param text].
func _leaving_units(text: RollingText) -> String:
	var label: Label = text.get_child(text.get_child_count() - 1).get_node("%Leaving")
	return label.text
