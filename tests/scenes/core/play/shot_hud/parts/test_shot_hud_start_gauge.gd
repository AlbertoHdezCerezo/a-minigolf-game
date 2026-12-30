extends "res://tests/scenes/core/play/shot_hud/parts/shot_hud_part_suite.gd"
## ShotHudStartGauge: sits where the finger went down, with its circles the cancel and
## max-power distances at its scale; hidden when the drag started close to the ball; its fill
## follows the arming, a ripple runs out on the way out and in on the way back, and its outer
## ring is solid at full power. SHOT-09, ARC-13.

const GAUGE_SCENE: PackedScene = preload(
	"res://scenes/core/play/shot_hud/parts/shot_hud_start_gauge.tscn"
)
const ANCHOR: Vector2 = Vector2(0.3, -0.4)


func test_the_gauge_sits_where_the_finger_went_down() -> void:
	var gauge: ShotHudPart = _add(GAUGE_SCENE)

	gauge.show_aim(_started_far(_unarmed))

	assert_vector(gauge.position).is_equal_approx(Vector3(0.3, 0.0, -0.4), _within())


func test_the_circles_are_the_cancel_and_max_power_distances_at_the_gauges_scale() -> void:
	_config.gauge_scale = 0.5
	var gauge: ShotHudPart = _add(GAUGE_SCENE)

	gauge.show_aim(_started_far(_unarmed))

	assert_float(_read(gauge, &"cancel_radius")).is_equal_approx(0.05, TOLERANCE)
	assert_float(_read(gauge, &"max_power_radius")).is_equal_approx(0.25, TOLERANCE)


func test_the_gauge_follows_the_huds_fade_when_the_drag_started_far_from_the_ball() -> void:
	var gauge: ShotHudPart = _add(GAUGE_SCENE)

	gauge.show_aim(_started_far(_unarmed))
	gauge.set_opacity(0.7)

	assert_float(_read(gauge, &"opacity")).is_equal_approx(0.7, TOLERANCE)


func test_the_gauge_stays_hidden_when_the_drag_started_close_to_the_ball() -> void:
	var gauge: ShotHudPart = _add(GAUGE_SCENE)
	_unarmed.anchor = ANCHOR
	_unarmed.is_anchor_shown = false

	gauge.show_aim(_unarmed)
	gauge.set_opacity(1.0)

	assert_float(_read(gauge, &"opacity")).is_equal(0.0)


func test_the_fill_goes_and_a_ripple_runs_outwards_when_the_pull_leaves_the_circle() -> void:
	var gauge: ShotHudPart = _add(GAUGE_SCENE)
	gauge.show_aim(_started_far(_unarmed))

	gauge.show_aim(_started_far(_armed))

	assert_float(_read(gauge, &"armed")).is_equal(1.0)
	assert_float(_read(gauge, &"ripple_direction")).is_equal(1.0)


func test_the_fill_returns_and_a_ripple_runs_inwards_when_the_pull_comes_back() -> void:
	var gauge: ShotHudPart = _add(GAUGE_SCENE)
	gauge.show_aim(_started_far(_armed))

	gauge.show_aim(_started_far(_unarmed))

	assert_float(_read(gauge, &"armed")).is_equal(0.0)
	assert_float(_read(gauge, &"ripple_direction")).is_equal(-1.0)


func test_the_outer_ring_is_solid_at_full_power_and_dotted_below_it() -> void:
	var gauge: ShotHudPart = _add(GAUGE_SCENE)
	var full: ShotHudLayout = _started_far(_armed)
	full.is_full_power = true

	gauge.show_aim(full)
	assert_float(_read(gauge, &"full")).is_equal(1.0)

	full.is_full_power = false
	gauge.show_aim(full)
	assert_float(_read(gauge, &"full")).is_equal(0.0)


func test_a_new_aim_starts_with_a_dotted_outer_ring() -> void:
	var gauge: ShotHudPart = _add(GAUGE_SCENE)
	var full: ShotHudLayout = _started_far(_armed)
	full.is_full_power = true
	gauge.show_aim(full)

	gauge.reset()

	assert_float(_read(gauge, &"full")).is_equal(0.0)
	assert_float(_read(gauge, &"armed")).is_equal(0.0)


## `layout` for a drag that started at ANCHOR, far enough from the ball for the gauge to show.
func _started_far(layout: ShotHudLayout) -> ShotHudLayout:
	layout.anchor = ANCHOR
	layout.is_anchor_shown = true
	layout.max_power_radius = 0.5
	return layout
