extends GdUnitTestSuite
## LevelGameHud's help button: it sits in the top right corner of the safe area, level with
## the pill, and is given the HUD's config, its ink and its wish for less motion. HUD-03,
## PLAT-07, ART-01.

const LEVEL_GAME_HUD: PackedScene = preload("res://scenes/core/level_game_hud/level_game_hud.tscn")
const TOLERANCE: Vector2 = Vector2.ONE * 0.01
## A phone screen in portrait, with a Dynamic Island and a home indicator.
const WITH_INSETS: Rect2 = Rect2(0.0, 62.0, 402.0, 778.0)
const LIGHT_SKY: Color = Color("#BFE3DC")

var _hud: LevelGameHud
var _config: LevelGameHudConfig
var _guide: GestureGuide


func before_test() -> void:
	_config = LevelGameHudConfig.new()
	_hud = auto_free(LEVEL_GAME_HUD.instantiate())
	_hud.config = _config
	add_child(_hud)
	_guide = _hud.get_node("%GestureGuide")


func test_the_button_is_in_the_top_right_corner_of_the_safe_area() -> void:
	var button: Control = _guide.get_node("%Button")
	var pill: Control = _hud.get_node("%Pill")

	_hud.place_in(WITH_INSETS)

	var on_screen: Rect2 = button.get_global_rect()
	assert_vector(Vector2(on_screen.end.x, on_screen.position.y)).is_equal_approx(
		Vector2(WITH_INSETS.end.x - _config.margin, pill.position.y), TOLERANCE
	)
	assert_bool(WITH_INSETS.encloses(on_screen)).is_true()


func test_the_button_is_as_tall_as_the_pill() -> void:
	var button: Control = _guide.get_node("%Button")
	var pill: Control = _hud.get_node("%Pill")
	# The pill's containers give it its size on the next frame.
	await get_tree().process_frame

	assert_float(button.size.y).is_equal(pill.size.y)


func test_the_guide_reads_the_config_of_the_hud() -> void:
	assert_object(_guide.config).is_same(_config)


func test_the_button_writes_in_the_ink_of_the_hud() -> void:
	var help: TextureRect = _guide.get_node("%Help")

	_hud.use_ink_for(LIGHT_SKY)

	assert_object(help.self_modulate).is_equal(
		Color(_config.dark_ink, _config.guide_button_opacity)
	)


func test_the_guide_asks_for_less_motion_when_the_hud_does() -> void:
	_hud.reduces_motion = true

	assert_bool(_guide.reduces_motion).is_true()
