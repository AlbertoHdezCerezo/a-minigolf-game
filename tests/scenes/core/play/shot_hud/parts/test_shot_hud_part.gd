extends "res://tests/scenes/core/play/shot_hud/parts/shot_hud_part_suite.gd"
## ShotHudPart, what every part of the shot HUD does: resets to the unarmed look, takes the
## colour and the fade it is given and, as a shadow copy, is drawn dark on the ground when the
## config says so. SHOT-04, SHOT-07, DBG-01, ARC-13.

const CIRCLE_SCENE: PackedScene = preload(
	"res://scenes/core/play/shot_hud/parts/shot_hud_cancel_circle.tscn"
)
const DOT_SCENE: PackedScene = preload(
	"res://scenes/core/play/shot_hud/parts/shot_hud_drag_dot.tscn"
)
const ARROW_SCENE: PackedScene = preload(
	"res://scenes/core/play/shot_hud/parts/shot_hud_direction_arrow.tscn"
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


func test_a_shadow_copy_is_dark_fainter_and_not_drawn_over_everything() -> void:
	_config.shadow_color = Color.BLACK
	_config.shadow_opacity = 0.25
	var shadow: ShotHudPart = DOT_SCENE.instantiate()
	shadow.is_shadow = true
	add_child(shadow)
	auto_free(shadow)

	shadow.apply(_config)
	shadow.set_opacity(1.0)

	var material: ShaderMaterial = shadow.material_override
	assert_that(material.get_shader_parameter(&"color")).is_equal(Color.BLACK)
	assert_float(material.get_shader_parameter(&"opacity")).is_equal(0.25)
	assert_bool(material.get_shader_parameter(&"is_over_everything")).is_false()


func test_a_shadow_copy_shows_only_when_the_config_says_so() -> void:
	var shadow: ShotHudPart = DOT_SCENE.instantiate()
	shadow.is_shadow = true
	add_child(shadow)
	auto_free(shadow)
	_config.casts_shadows = true
	shadow.apply(_config)
	var with_shadows: bool = shadow.visible

	_config.casts_shadows = false
	shadow.apply(_config)

	assert_bool(with_shadows).is_true()
	assert_bool(shadow.visible).is_false()
