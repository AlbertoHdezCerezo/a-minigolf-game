extends GdUnitTestSuite
## LevelGameHud's help button: it sits in the top right corner of the safe area, level with
## the pill, and is given the HUD's config, its ink and its wish for less motion; the pause button
## is beside it. HUD-03, HUD-04, PLAT-07, ART-01.

const PretendDevice := preload("res://tests/scenes/core/data/settings/pretend_device.gd")
const LEVEL_GAME_HUD: PackedScene = preload(
	"res://scenes/core/play/level_game_hud/level_game_hud.tscn"
)
const TOLERANCE: Vector2 = Vector2.ONE * 0.01
## A phone screen in portrait, with a Dynamic Island and a home indicator.
const WITH_INSETS: Rect2 = Rect2(0.0, 62.0, 402.0, 778.0)
const LIGHT_SKY: Color = Color("#BFE3DC")

var _device: PretendDevice
var _hud: LevelGameHud
var _config: LevelGameHudConfig
var _guide: GestureGuide


func before_test() -> void:
	_device = PretendDevice.put_in_place(self)
	_config = LevelGameHudConfig.new()
	_hud = auto_free(LEVEL_GAME_HUD.instantiate())
	_hud.config = _config
	add_child(_hud)
	_guide = _hud.get_node("%GestureGuide")


func test_the_button_is_in_the_top_right_corner_of_the_safe_area() -> void:
	var button: Control = _guide.get_node("%Help")
	var pill: Control = _hud.get_node("%Pill")

	_hud.place_in(WITH_INSETS)

	var on_screen: Rect2 = button.get_global_rect()
	assert_vector(Vector2(on_screen.end.x, on_screen.position.y)).is_equal_approx(
		Vector2(WITH_INSETS.end.x - _config.margin, pill.position.y), TOLERANCE
	)
	assert_bool(WITH_INSETS.encloses(on_screen)).is_true()


func test_the_pause_button_is_beside_it_and_says_it_was_pressed() -> void:
	var help: Control = _guide.get_node("%Help")
	var pause: UiIconButton = _hud.get_node("%Pause")
	monitor_signals(_hud)
	_hud.place_in(WITH_INSETS)

	var gap: float = help.global_position.x - pause.get_global_rect().end.x
	assert_float(gap).is_equal_approx(_config.button_gap, TOLERANCE.x)
	assert_float(pause.global_position.y).is_equal_approx(help.global_position.y, TOLERANCE.y)

	pause.pressed.emit()
	await assert_signal(_hud).is_emitted("pause_pressed")


func test_the_button_is_as_tall_as_the_pill() -> void:
	var button: Control = _guide.get_node("%Help")
	var pill: Control = _hud.get_node("%Pill")
	# The pill's containers give it its size on the next frame.
	await get_tree().process_frame

	assert_float(button.size.y).is_equal(pill.size.y)


func test_the_guide_reads_the_config_of_the_hud() -> void:
	assert_object(_guide.config).is_same(_config)


func test_the_button_writes_in_the_ink_of_the_hud() -> void:
	var icon: TextureRect = _guide.get_node("%Help").get_node("%Icon")

	_hud.use_ink_for(LIGHT_SKY)

	assert_object(icon.self_modulate).is_equal(_hud.ui_theme.on_light.ink_quiet)


func test_the_rows_of_the_card_keep_the_light_ink_over_a_light_sky() -> void:
	var picture: ColorRect = _guide.get_node("%Rows").get_child(0).get_node("%Picture")

	_hud.use_ink_for(LIGHT_SKY)

	assert_object(picture.color).is_equal(_hud.ui_theme.on_dark.ink)


func test_the_guide_asks_for_less_motion_when_the_player_does() -> void:
	_hud.settings.reduces_motion = false
	var with_time: float = UiThemeConfig.duration_in(_guide, UiThemeConfig.MOTION_NORMAL)

	_hud.settings.reduces_motion = true

	assert_float(with_time).is_greater(0.0)
	assert_float(UiThemeConfig.duration_in(_guide, UiThemeConfig.MOTION_NORMAL)).is_equal(0.0)


func test_back_in_the_game_the_guide_follows_what_the_device_says_now() -> void:
	assert_float(UiThemeConfig.duration_in(_guide, UiThemeConfig.MOTION_NORMAL)).is_greater(0.0)

	_device.is_motion_reduced = true
	_hud.notification(NOTIFICATION_APPLICATION_FOCUS_IN)

	assert_float(UiThemeConfig.duration_in(_guide, UiThemeConfig.MOTION_NORMAL)).is_equal(0.0)
