extends "res://tests/scenes/core/play/shot_hud/parts/shot_hud_part_suite.gd"
## ShotHudDragDot: follows the pointer. SHOT-04, ARC-13.

const DOT_SCENE: PackedScene = preload(
	"res://scenes/core/play/shot_hud/parts/shot_hud_drag_dot.tscn"
)


func test_the_dot_follows_the_pointer() -> void:
	var dot: ShotHudPart = _add(DOT_SCENE)

	dot.show_aim(_armed)

	assert_vector(dot.position).is_equal_approx(Vector3(0.18, 0.0, 0.24), _within())
	assert_float(_read(dot, &"armed")).is_equal(1.0)
