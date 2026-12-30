extends GdUnitTestSuite
## FadeTransition: one hole fades into the next while both stay in their place, with the HUD away
## as the level changes. FLOW-07, ARC-34.

const SNAPSHOT: PackedScene = preload("res://scenes/core/play/level_snapshot/level_snapshot.tscn")
const LOOP: PackedScene = preload("res://scenes/core/play/level_game_loop/level_game_loop.tscn")
const CONFIG: FadeTransitionConfig = preload("res://resources/core/level_transitions/fade.tres")
const HOLE: String = "res://resources/core/holes/tower_stair.json"
const PHONE: Vector2i = Vector2i(402, 874)
const FRAME: float = 1.0 / 60.0
const PIXEL: float = 0.1

var _loop: LevelGameLoop
var _hud: LevelGameHud
var _snapshot: LevelSnapshot
var _transition: FadeTransition


func before_test() -> void:
	var screen: SubViewport = auto_free(SubViewport.new())
	screen.size = PHONE
	add_child(screen)
	_loop = LOOP.instantiate()
	screen.add_child(_loop)
	_loop.start({LevelGameLoop.HOLE: HOLE})
	_hud = _loop.get_node(^"%LevelGameHud")
	_snapshot = SNAPSHOT.instantiate()
	screen.add_child(_snapshot)
	_transition = FadeTransition.new()
	_transition.config = CONFIG
	_transition.snapshot = _snapshot
	screen.add_child(_transition)


func test_no_hole_moves() -> void:
	var in_place: float = _tee_on_screen()
	_transition.go(_loop, func() -> void: pass)
	while _transition.is_under_way:
		_transition._process(FRAME)
		assert_float(_tee_on_screen()).is_equal_approx(in_place, PIXEL)


func test_the_hole_before_fades_out_little_by_little() -> void:
	var shown: Array[float] = []
	_transition.go(_loop, func() -> void: shown.append(_snapshot.opacity))
	while _transition.is_under_way:
		_transition._process(FRAME)
		if not shown.is_empty():
			assert_float(_snapshot.opacity).is_less_equal(shown[-1])
			shown.append(_snapshot.opacity)

	assert_float(shown[0]).is_equal(1.0)
	(
		assert_bool(shown.any(func(opacity: float) -> bool: return opacity > 0.4 and opacity < 0.6))
		. is_true()
	)
	assert_float(shown[-1]).is_equal(0.0)


func test_the_hud_is_away_while_the_level_changes_and_back_in_the_end() -> void:
	var was_shown: Array[bool] = []
	_transition.go(_loop, func() -> void: was_shown.append(_hud.visible))
	while _transition.is_under_way:
		_transition._process(FRAME)

	assert_array(was_shown).is_equal([false])
	assert_bool(_hud.visible).is_true()


## Returns how far down the screen the ball's tee shows.
func _tee_on_screen() -> float:
	var camera: Camera3D = _loop.get_viewport().get_camera_3d()
	return camera.unproject_position(_loop.hole.build.tee.global_position).y
