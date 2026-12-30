extends "res://tests/scenes/core/play/shot_hud/parts/shot_hud_part_suite.gd"
## ShotHudDragLine: runs from the cancel circle to the dot, and shows only once the shot is
## armed. SHOT-04, ARC-13.

const LINE_SCENE: PackedScene = preload(
	"res://scenes/core/play/shot_hud/parts/shot_hud_drag_line.tscn"
)


func test_the_line_runs_from_the_circle_to_the_dot() -> void:
	var line: ShotHudPart = _add(LINE_SCENE)

	line.show_aim(_armed)

	var along: Vector3 = line.basis.x.normalized()
	assert_vector(along).is_equal_approx(Vector3(0.6, 0.0, 0.8), _within())
	assert_vector(line.position - along * 0.1).is_equal_approx(Vector3(0.06, 0.0, 0.08), _within())
	assert_vector(line.position + along * 0.1).is_equal_approx(Vector3(0.18, 0.0, 0.24), _within())
	assert_float(_read(line, &"armed")).is_equal(1.0)


func test_the_line_does_not_show_inside_the_circle() -> void:
	var line: ShotHudPart = _add(LINE_SCENE)

	line.show_aim(_unarmed)

	assert_float(_read(line, &"armed")).is_equal(0.0)
