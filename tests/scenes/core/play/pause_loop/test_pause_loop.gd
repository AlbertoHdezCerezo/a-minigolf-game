extends GdUnitTestSuite
## PauseLoop, answered with a simulated finger: a sticker starts the level again or leaves it, a
## drag anywhere else goes on playing with the drag still under way, a tap does so only outside the
## sheet, and out of sight it draws nothing and
## keeps no picture. FLOW-09, FLOW-06, ARC-38.

const PretendDevice := preload("res://tests/scenes/core/data/settings/pretend_device.gd")
const FakeTouchScreen := preload("res://tests/utils/nodes/fake_touch_screen.gd")
const PAUSE_LOOP: PackedScene = preload("res://scenes/core/play/pause_loop/pause_loop.tscn")
const ON_THE_LEVEL: Vector2 = Vector2(200.0, 200.0)
const PULL: Vector2 = Vector2(0.0, 60.0)
const FAR: float = 100.0
## Long enough to be caught on its way.
const A_MOMENT: float = 0.2
const MAX_FRAMES: int = 2000

var _device: PretendDevice
var _loop: PauseLoop
var _touch: FakeTouchScreen
var _outcomes: Array[StringName] = []
## How much of the sheet shows.
var _presence: float = 0.0
## Whether the loop still ran each time it was asked to play on.
var _asked_to_play: Array[bool] = []


func before_test() -> void:
	_device = PretendDevice.put_in_place(self)
	_outcomes = []
	_asked_to_play = []
	_loop = auto_free(PAUSE_LOOP.instantiate())
	_loop.open_time = 0.01
	_loop.close_time = 0.01
	_loop.fade_time = 0.01
	_presence = 0.0
	_loop.presence_changed.connect(func(presence: float) -> void: _presence = presence)
	add_child(_loop)
	_loop.has_focus = true
	_loop.ended.connect(
		func(outcome: StringName, _data: Dictionary) -> void: _outcomes.append(outcome)
	)
	_loop.play_requested.connect(
		func(_drag: DragInputRouter) -> void: _asked_to_play.append(_loop.is_running)
	)
	_touch = FakeTouchScreen.new(get_viewport())


func test_the_stickers_start_the_level_again_and_leave_it() -> void:
	await _open()
	_touch.tap(0, _on(^"%StartAgain"))
	await _open()
	_touch.tap(0, _on(^"%Leave"))

	assert_array(_outcomes).is_equal([PauseLoop.RESTARTED, PauseLoop.LEFT])
	assert_array(_asked_to_play).is_empty()


func test_a_drag_on_the_level_or_on_the_paper_plays_on() -> void:
	for at: Vector2 in [ON_THE_LEVEL, _beside_the_stickers()]:
		await _open()
		_touch.press(0, at)
		_touch.drag(0, at + PULL)
		_touch.cancel(0)

	assert_array(_asked_to_play).is_equal([true, true])
	assert_array(_outcomes).is_equal([PauseLoop.RESUMED, PauseLoop.RESUMED])


func test_a_tap_plays_on_only_outside_the_sheet() -> void:
	await _open()
	_touch.tap(0, _beside_the_stickers())
	assert_bool(_loop.is_running).is_true()

	_touch.tap(0, ON_THE_LEVEL)

	assert_array(_outcomes).is_equal([PauseLoop.RESUMED])


func test_the_sheet_stands_back_when_the_finger_lifts() -> void:
	await _open()
	var page: Node3D = _loop.get_node(^"%PauseSheet").get_node(^"%Page")
	_touch.press(0, _beside_the_stickers() + Vector2(120.0, 0.0))
	await get_tree().create_timer(0.5).timeout
	assert_float(page.rotation_degrees.y).is_greater(1.0)

	_touch.release(0)
	await get_tree().create_timer(2.0).timeout

	assert_float(page.rotation_degrees.y).is_equal_approx(0.0, 0.05)


func test_it_draws_only_while_some_of_the_sheet_shows() -> void:
	var stage: SubViewport = _loop.get_node(^"%PaperStage")
	var layer: CanvasLayer = _loop.get_node(^"%PaperLayer")
	assert_bool(layer.visible).is_false()
	assert_int(stage.render_target_update_mode).is_equal(SubViewport.UPDATE_DISABLED)
	assert_vector(stage.size).is_equal(Vector2i(2, 2))

	await _open()
	assert_bool(layer.visible).is_true()
	assert_int(stage.render_target_update_mode).is_equal(SubViewport.UPDATE_ALWAYS)
	assert_int(stage.size.y).is_greater(2)

	_loop.end(PauseLoop.RESUMED)
	await _settle()
	assert_bool(layer.visible).is_false()
	assert_int(stage.render_target_update_mode).is_equal(SubViewport.UPDATE_DISABLED)


func test_with_reduced_motion_the_sheet_fades_where_it_stands() -> void:
	_device.is_motion_reduced = true
	_loop.fade_time = FAR
	var sheet: PauseSheet = _loop.get_node(^"%PauseSheet")
	_loop.start()
	# The fade takes its first step on the frame after this one.
	await get_tree().process_frame
	await get_tree().process_frame

	assert_float(sheet.position.y).is_equal(-get_viewport().get_visible_rect().size.y / 2.0)
	assert_float((_loop.get_node(^"%PaperPicture") as CanvasItem).modulate.a).is_less(1.0)


func test_the_sheet_ends_in_its_place_when_the_device_changes_on_its_way(
	is_reduced_at_first: bool, _test_parameters := [[false], [true]]
) -> void:
	var sheet: PauseSheet = _loop.get_node(^"%PauseSheet")
	var layer: CanvasLayer = _loop.get_node(^"%PaperLayer")
	_loop.open_time = A_MOMENT
	_loop.close_time = A_MOMENT
	_loop.fade_time = A_MOMENT
	_device.is_motion_reduced = is_reduced_at_first
	_loop.start()
	await _until(func() -> bool: return _presence > 0.0)

	_device.is_motion_reduced = not is_reduced_at_first
	await _settle()

	assert_float(sheet.position.y).is_equal(-get_viewport().get_visible_rect().size.y / 2.0)
	assert_float((_loop.get_node(^"%PaperPicture") as CanvasItem).modulate.a).is_equal(1.0)

	_loop.end(PauseLoop.RESUMED)
	await _until(func() -> bool: return _presence < 1.0)
	_device.is_motion_reduced = is_reduced_at_first
	await _settle()

	assert_bool(layer.visible).is_false()


func _open() -> void:
	_loop.start({PauseLoop.LEVEL_NAME: "Tower Stair"})
	await _settle()


## Waits for the sheet to be where it was going, however slow the machine is.
func _settle() -> void:
	await _until(func() -> bool: return _presence == (1.0 if _loop.is_running else 0.0))


func _until(is_so: Callable) -> void:
	for frame: int in MAX_FRAMES:
		if is_so.call():
			return
		await get_tree().process_frame
	fail("It did not happen within %d frames." % MAX_FRAMES)


## Where [param sticker] shows on the screen.
func _on(sticker: NodePath) -> Vector2:
	var node: Node3D = _loop.get_node(^"%PauseSheet").get_node(sticker)
	var middle: Vector2 = get_viewport().get_visible_rect().size / 2.0
	return middle + Vector2(node.global_position.x, -node.global_position.y)


## On the paper, under the stickers.
func _beside_the_stickers() -> Vector2:
	var screen: Vector2 = get_viewport().get_visible_rect().size
	return Vector2(screen.x / 2.0, screen.y - 30.0)
