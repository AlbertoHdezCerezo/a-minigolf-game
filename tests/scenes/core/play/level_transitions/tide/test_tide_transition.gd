extends GdUnitTestSuite
## TideTransition: the hole sinks until the fog covers all of it before the level changes, the next
## one rises from under the fog to its place, and nothing jumps on the way. The HUD is away
## meanwhile. In a place without a fog that hides it, no hole sinks. FLOW-07, ARC-34.

const Parameters = preload("res://scenes/core/world/biome/biome_shader_parameters.gd")
const SNAPSHOT: PackedScene = preload("res://scenes/core/play/level_snapshot/level_snapshot.tscn")
const LOOP: PackedScene = preload("res://scenes/core/play/level_game_loop/level_game_loop.tscn")
const CONFIG: TideTransitionConfig = preload("res://resources/core/level_transitions/tide.tres")
const HOLE: String = "res://resources/core/holes/tower_stair.json"
const NEXT_BIOME: StringName = &"garden_at_dusk"
const PHONE: Vector2i = Vector2i(402, 874)
const FRAME: float = 1.0 / 60.0
const PIXEL: float = 0.1
## The furthest the hole goes in one frame.
const NO_JUMP: float = 25.0

var _loop: LevelGameLoop
var _hud: LevelGameHud
var _transition: TideTransition
var _in_place: float
## The bottom of the fog as the level changed.
var _fog_at_change: float


func before_test() -> void:
	_fog_at_change = 0.0
	var screen: SubViewport = auto_free(SubViewport.new())
	screen.size = PHONE
	add_child(screen)
	_loop = LOOP.instantiate()
	screen.add_child(_loop)
	_loop.start({LevelGameLoop.HOLE: HOLE})
	_hud = _loop.get_node(^"%LevelGameHud")
	_in_place = _tee_on_screen()
	var snapshot: LevelSnapshot = SNAPSHOT.instantiate()
	screen.add_child(snapshot)
	_transition = TideTransition.new()
	_transition.config = CONFIG
	_transition.snapshot = snapshot
	screen.add_child(_transition)


func test_the_fog_covers_the_whole_hole_before_the_level_changes() -> void:
	_transition.go(_loop, _change)
	_run_to_the_end()

	assert_float(_fog_at_change).is_greater(_top_of_the_flag())


func test_the_next_hole_ends_in_its_place_in_its_own_fog_with_its_hud() -> void:
	_transition.go(_loop, _change)
	_run_to_the_end()

	assert_float(_tee_on_screen()).is_equal_approx(_in_place, PIXEL)
	assert_float(_fog_bottom()).is_equal_approx(_loop.hole.biome.fog.bottom, 0.001)
	assert_bool(_hud.visible).is_true()


func test_neither_hole_jumps_on_the_way() -> void:
	_transition.go(_loop, _change)
	var last: float = _tee_on_screen()
	var is_changed: bool = false
	while _transition.is_under_way:
		_transition._process(FRAME)
		var is_first_of_the_next: bool = not is_changed and _fog_at_change != 0.0
		is_changed = is_changed or is_first_of_the_next
		if not is_first_of_the_next:
			assert_float(absf(_tee_on_screen() - last)).is_less(NO_JUMP)
		last = _tee_on_screen()


func test_the_hud_is_away_while_the_level_changes() -> void:
	var was_shown: Array[bool] = []
	_transition.go(_loop, func() -> void: was_shown.append(_hud.visible))
	_run_to_the_end()

	assert_array(was_shown).is_equal([false])


func test_a_hole_in_a_place_without_fog_fades_where_it_is() -> void:
	var clear: BiomeConfig = _loop.hole.biome.duplicate()
	clear.fog = null
	_loop.hole.apply_biome(clear)

	_assert_no_hole_sinks()


func test_a_hole_in_a_fog_that_does_not_hide_it_fades_where_it_is() -> void:
	var misty: BiomeConfig = _loop.hole.biome.duplicate()
	misty.fog = misty.fog.duplicate()
	misty.fog.strength = 0.5
	_loop.hole.apply_biome(misty)

	_assert_no_hole_sinks()


func _assert_no_hole_sinks() -> void:
	_transition.go(_loop, func() -> void: pass)
	while _transition.is_under_way:
		_transition._process(FRAME)
		assert_float(_tee_on_screen()).is_equal_approx(_in_place, PIXEL)


func _change() -> void:
	_fog_at_change = _fog_bottom()
	_loop.hole.show_biome(NEXT_BIOME)


func _run_to_the_end() -> void:
	while _transition.is_under_way:
		_transition._process(FRAME)


## Returns how far down the screen the ball's tee shows.
func _tee_on_screen() -> float:
	var camera: Camera3D = _loop.get_viewport().get_camera_3d()
	return camera.unproject_position(_loop.hole.build.tee.global_position).y


func _top_of_the_flag() -> float:
	var top: float = -INF
	for mesh: MeshInstance3D in _loop.hole.build.cup.find_children(
		"*", "MeshInstance3D", true, false
	):
		var bounds: AABB = mesh.global_transform * mesh.get_aabb()
		top = maxf(top, bounds.end.y)
	return top


func _fog_bottom() -> float:
	return Parameters.read(Parameters.FOG_BOTTOM)
