extends GdUnitTestSuite
## LevelGameHud's zoom: it shows right of the pill only while the view is zoomed in, after
## an icon; its number changes at once, without sliding; it is written in the HUD's ink,
## quieter than the pill; and it fades in with its glass, or comes at once when motion is
## reduced. HUD-02, ART-01.

const PretendDevice := preload("res://tests/scenes/core/data/settings/pretend_device.gd")
const LEVEL_GAME_HUD: PackedScene = preload(
	"res://scenes/core/play/level_game_hud/level_game_hud.tscn"
)
const TOLERANCE: float = 0.0001
const LIGHT_SKY: Color = Color("#BFE3DC")

var _device: PretendDevice
var _hud: LevelGameHud
var _config: LevelGameHudConfig
var _pill: Control
var _readout: Control
var _zoom: RollingText


func before_test() -> void:
	_device = PretendDevice.put_in_place(self)
	_config = LevelGameHudConfig.new()
	_hud = auto_free(LEVEL_GAME_HUD.instantiate())
	_hud.config = _config
	add_child(_hud)
	_pill = _hud.get_node("%Pill")
	_readout = _hud.get_node("%ZoomReadout")
	_zoom = _hud.get_node("%Zoom")


func test_the_zoom_shows_right_of_the_pill_only_while_zoomed_in() -> void:
	_config.zoom_fade_time = 0.0
	var is_hidden_at_start: bool = not _readout.visible

	_hud.show_zoom(1.52)
	var is_shown: bool = _readout.visible and _readout.modulate.a == 1.0
	var written: String = _zoom.text
	_hud.show_zoom(1.0)

	assert_bool(is_hidden_at_start).is_true()
	assert_bool(is_shown).is_true()
	assert_str(written).is_equal("150%")
	assert_float(_readout.position.x).is_greater(_pill.position.x + _pill.size.x)
	assert_bool(_readout.visible).is_false()


func test_the_zoom_number_changes_at_once_without_sliding() -> void:
	_device.is_motion_reduced = false
	_hud.show_zoom(1.5)

	_hud.show_zoom(1.6)

	assert_str(_zoom.text).is_equal("160%")
	assert_str(_leaving_units(_zoom)).is_empty()


func test_the_zoom_has_an_icon_before_its_number() -> void:
	var icon: TextureRect = _hud.get_node("%ZoomRow/ZoomIcon")

	assert_object(icon.texture).is_not_null()
	assert_object(icon.get_parent()).is_same(_zoom.get_parent())
	assert_int(icon.get_index()).is_less(_zoom.get_index())


func test_the_zoom_is_written_in_the_ink_quieter_than_the_pill() -> void:
	var row: Control = _hud.get_node("%ZoomRow")

	_hud.use_ink_for(LIGHT_SKY)

	assert_object(row.modulate).is_equal(Color(_config.dark_ink, _config.zoom_opacity))


func test_the_zoom_fades_in_with_its_glass() -> void:
	var glass: ShaderMaterial = (_hud.get_node("%ZoomGlass") as ColorRect).material
	_device.is_motion_reduced = false
	_config.zoom_fade_time = 1.0

	_hud.show_zoom(1.5)
	await get_tree().process_frame
	await get_tree().process_frame

	var glass_opacity: float = glass.get_shader_parameter(LevelGameHud.GLASS_OPACITY)
	assert_bool(_readout.visible).is_true()
	assert_float(_readout.modulate.a).is_less(1.0)
	assert_float(glass_opacity).is_equal_approx(_readout.modulate.a, TOLERANCE)


func test_the_zoom_comes_at_once_when_motion_is_reduced() -> void:
	_device.is_motion_reduced = true

	_hud.show_zoom(1.5)

	assert_bool(_readout.visible).is_true()
	assert_float(_readout.modulate.a).is_equal(1.0)


## The text sliding out of the last character of [param text].
func _leaving_units(text: RollingText) -> String:
	var label: Label = text.get_child(text.get_child_count() - 1).get_node("%Leaving")
	return label.text
