extends "res://tests/scenes/core/shot_hud/parts/shot_hud_part_suite.gd"
## ShotHudPart, what every part of the shot HUD does: resets to the unarmed look, takes the
## colour and the fade it is given, and casts a shadow only when the config says so. SHOT-04,
## SHOT-07, DBG-01, ARC-13.

const CIRCLE_SCENE: PackedScene = preload(
	"res://scenes/core/shot_hud/parts/shot_hud_cancel_circle.tscn"
)
const DOT_SCENE: PackedScene = preload("res://scenes/core/shot_hud/parts/shot_hud_drag_dot.tscn")
const ARROW_SCENE: PackedScene = preload(
	"res://scenes/core/shot_hud/parts/shot_hud_direction_arrow.tscn"
)


func test_a_reset_part_looks_unarmed_again() -> void:
	var arrow: ShotHudPart = _add(ARROW_SCENE)
	var circle: ShotHudPart = _add(CIRCLE_SCENE)
	arrow.show_aim(_armed)
	circle.show_aim(_armed)

	arrow.reset()
	circle.reset()

	assert_float(_read(arrow, &"arrow_length")).is_equal(0.0)
	assert_float(_read(circle, &"armed")).is_equal(0.0)


func test_a_part_takes_the_colour_and_the_fade_it_is_given() -> void:
	var dot: ShotHudPart = _add(DOT_SCENE)
	_config.color = Color.RED

	dot.apply(_config)
	dot.set_opacity(0.25)

	assert_object(dot.material_override.get(&"shader_parameter/color")).is_equal(Color.RED)
	assert_float(_read(dot, &"opacity")).is_equal(0.25)


func test_a_part_casts_a_shadow_only_when_the_config_says_so() -> void:
	var dot: ShotHudPart = _add(DOT_SCENE)
	var with_shadows: int = dot.cast_shadow
	_config.casts_shadows = false

	dot.apply(_config)

	assert_int(with_shadows).is_equal(GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	assert_int(dot.cast_shadow).is_equal(GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
