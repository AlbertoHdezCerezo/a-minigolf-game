extends GdUnitTestSuite
## LevelGameHud as the menu gives way to the level: away it is not there, it comes in from over
## the top of the screen, and with less motion it stays in its place. FLOW-08, PLAT-11.

const PretendDevice := preload("res://tests/scenes/core/data/settings/pretend_device.gd")
const HUD: PackedScene = preload("res://scenes/core/play/level_game_hud/level_game_hud.tscn")

var _device: PretendDevice
var _hud: LevelGameHud
var _pill: Control


func before_test() -> void:
	_device = PretendDevice.put_in_place(self)
	_hud = auto_free(HUD.instantiate())
	_hud.config = LevelGameHudConfig.new()
	add_child(_hud)
	_pill = _hud.get_node(^"%Pill")


func test_away_it_is_not_there() -> void:
	_hud.show_presence(0.0)

	assert_bool(_hud.visible).is_false()


func test_it_comes_in_from_over_its_place() -> void:
	_hud.show_presence(1.0)
	var in_place: float = _pill.position.y

	_hud.show_presence(0.5)

	assert_bool(_hud.visible).is_true()
	assert_float(_pill.position.y).is_equal_approx(in_place - _hud.config.enter_from / 2.0, 0.01)


func test_with_less_motion_it_stays_in_its_place_and_fades() -> void:
	_device.is_motion_reduced = true
	_hud.show_presence(1.0)
	var in_place: float = _pill.position.y

	_hud.show_presence(0.5)

	assert_float(_pill.position.y).is_equal_approx(in_place, 0.01)
	assert_float(_pill.modulate.a).is_less(1.0)
