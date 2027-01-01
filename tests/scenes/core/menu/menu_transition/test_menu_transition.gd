extends GdUnitTestSuite
## MenuTransition: behind the menu the level lies higher on the screen, in its own fog and with no
## HUD, and it goes to its place and back without a jump, also when it turns round half-way. The
## HUD waits for the notebooks to leave. With reduced motion the level is in its place at once.
## FLOW-08, ARC-34.

const PretendDevice := preload("res://tests/scenes/core/data/settings/pretend_device.gd")
const LOOP: PackedScene = preload("res://scenes/core/play/level_game_loop/level_game_loop.tscn")
const CONFIG: MenuTransitionConfig = preload("res://resources/core/menu/menu_transition.tres")
const Parameters = preload("res://scenes/core/world/biome/biome_shader_parameters.gd")
const HOLE: String = "res://resources/core/holes/tower_stair.json"
const PHONE: Vector2i = Vector2i(402, 874)
const FRAME: float = 1.0 / 60.0
const SETTLED: float = 4.0
const PIXEL: float = 0.1
## The furthest the level goes in one frame.
const NO_JUMP: float = 3.0

var _device: PretendDevice
var _loop: LevelGameLoop
var _transition: MenuTransition
var _hud: LevelGameHud
var _in_place: float


func before_test() -> void:
	_device = PretendDevice.put_in_place(self)
	var screen: SubViewport = auto_free(SubViewport.new())
	screen.size = PHONE
	add_child(screen)
	_loop = LOOP.instantiate()
	screen.add_child(_loop)
	_loop.start({LevelGameLoop.HOLE: HOLE})
	_hud = _loop.get_node(^"%LevelGameHud")
	_in_place = _tee_on_screen()
	_transition = MenuTransition.new()
	_transition.config = CONFIG
	_transition.level_loop = _loop
	screen.add_child(_transition)
	_transition.hold_menu()


func test_behind_the_menu_the_level_lies_higher_in_its_own_fog_with_no_hud() -> void:
	assert_float(_tee_on_screen()).is_equal_approx(_behind_the_menu(), PIXEL)
	assert_float(_fog_top()).is_equal_approx(CONFIG.fog_heights.x, 0.001)
	assert_bool(_hud.visible).is_false()


func test_the_level_goes_to_its_place_and_takes_its_fog_and_hud() -> void:
	_transition.go_to_level()
	_run(SETTLED)

	assert_float(_tee_on_screen()).is_equal_approx(_in_place, PIXEL)
	assert_float(_fog_top()).is_equal_approx(_loop.hole.biome.fog.top, 0.001)
	assert_bool(_hud.visible).is_true()


func test_a_level_lifted_for_its_pause_goes_back_behind_the_menu_in_one_move() -> void:
	_transition.go_to_level()
	_run(SETTLED)
	_loop.hole.lift_picture(_loop.pause_lift * 2.0)
	var before: float = _tee_on_screen()

	_transition.go_to_menu()
	for frame: int in roundi(SETTLED / FRAME):
		_run(FRAME)
		var now: float = _tee_on_screen()
		assert_float(now).is_greater_equal(before - PIXEL)
		before = now

	assert_float(before).is_equal_approx(_behind_the_menu(), PIXEL)


func test_a_hud_that_has_already_left_does_not_come_back_on_the_way_to_the_menu() -> void:
	_transition.go_to_level()
	_run(SETTLED)
	_loop.show_hud(0.0)

	_transition.go_to_menu()
	_run(FRAME * 2.0)

	assert_bool(_hud.visible).is_false()


func test_the_level_has_its_size_well_before_it_has_its_place() -> void:
	var camera: Camera3D = _loop.get_viewport().get_camera_3d()
	var far: float = camera.size
	_transition.go_to_level()
	_run(0.5)
	var early: float = camera.size
	_run(SETTLED)

	assert_float(early).is_equal_approx(camera.size, 0.001)
	assert_float(far).is_equal_approx(camera.size / CONFIG.size, 0.001)


func test_the_hud_waits_for_the_notebooks_to_leave() -> void:
	_transition.go_to_level()

	_run(CONFIG.hud_in.x - 0.05)
	assert_bool(_hud.visible).is_false()

	_run(0.3)
	assert_bool(_hud.visible).is_true()


func test_turned_round_half_way_the_level_does_not_jump() -> void:
	_transition.go_to_level()
	_run(0.7)
	_transition.go_to_menu()

	var last: float = _tee_on_screen()
	for frame: int in roundi(SETTLED / FRAME):
		_run(FRAME)
		assert_float(absf(_tee_on_screen() - last)).is_less(NO_JUMP)
		last = _tee_on_screen()

	assert_float(last).is_equal_approx(_behind_the_menu(), PIXEL)
	assert_bool(_hud.visible).is_false()


func test_a_view_the_player_turned_is_back_as_first_seen_behind_the_menu() -> void:
	var pivot: CameraPivot = _loop.hole.find_children("*", "CameraPivot", true, false)[0]
	var first: float = pivot.rotation.y
	_device.is_motion_reduced = true
	pivot.rotation.y += PI / 2.0

	_transition.go_to_menu()

	assert_float(pivot.rotation.y).is_equal_approx(first, 0.001)


func test_a_level_down_in_the_fog_shows_lower() -> void:
	var before: float = _tee_on_screen()

	_transition.sink_level(1.0)

	assert_float(_tee_on_screen()).is_greater(before + 1.0)
	assert_float(_fog_top()).is_equal_approx(CONFIG.fog_heights.x + 1.0, 0.001)


func test_with_reduced_motion_the_level_is_in_its_place_at_once() -> void:
	_device.is_motion_reduced = true

	_transition.go_to_level()
	_run(FRAME)

	assert_float(_tee_on_screen()).is_equal_approx(_in_place, PIXEL)


func test_the_level_ends_in_its_place_when_the_device_changes_on_its_way(
	is_reduced_at_first: bool, _test_parameters := [[false], [true]]
) -> void:
	_device.is_motion_reduced = is_reduced_at_first
	_transition.go_to_level()
	_run(0.3)
	_device.is_motion_reduced = not is_reduced_at_first
	_transition.go_to_menu()
	_run(SETTLED)
	assert_float(_tee_on_screen()).is_equal_approx(_behind_the_menu(), PIXEL)

	_transition.go_to_level()
	_run(SETTLED)
	assert_float(_tee_on_screen()).is_equal_approx(_in_place, PIXEL)
	assert_bool(_hud.visible).is_true()


## Where the tee shows behind the menu: nearer the middle of the screen, as the level is smaller,
## and higher.
func _behind_the_menu() -> float:
	var middle: float = PHONE.y / 2.0
	return middle + (_in_place - middle) * CONFIG.size - CONFIG.raised


func _run(seconds: float) -> void:
	for frame: int in roundi(seconds / FRAME):
		_transition._process(FRAME)


## Returns how far down the screen the ball's tee shows.
func _tee_on_screen() -> float:
	var camera: Camera3D = _loop.get_viewport().get_camera_3d()
	return camera.unproject_position(_loop.hole.build.tee.global_position).y


func _fog_top() -> float:
	return Parameters.read(Parameters.FOG_TOP)
