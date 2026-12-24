extends GdUnitTestSuite
## LevelEditorLayerStack, where things take time: a layer that comes in opens up from
## nothing in its place, and one that goes closes up before its row is gone. ARC-21.

const UiRootFixture := preload("res://tests/lib/ui/components/ui_root_fixture.gd")
const SCENE: PackedScene = preload(
	"res://scenes/core/level_editor_hud/layer_stack/level_editor_layer_stack.tscn"
)

var _part: LevelEditorLayerStack


func before_test() -> void:
	var root: UiRoot = auto_free(UiRootFixture.make(true))
	add_child(root)
	_part = SCENE.instantiate()
	root.add_child(_part)
	_part.show_layers(PackedInt32Array([1, 0]), 0)
	await get_tree().process_frame


func test_a_layer_that_comes_in_opens_up_from_nothing() -> void:
	var full: float = _part.get_slot(0).custom_minimum_size.y

	_part.show_layers(PackedInt32Array([2, 1, 0]), 1)

	assert_float(_part.get_slot(0).custom_minimum_size.y).is_equal(0.0)
	assert_float(_part.get_slot(0).modulate.a).is_equal(0.0)
	assert_float(_part.get_slot(1).custom_minimum_size.y).is_equal(full)
	await get_tree().create_timer(UiRootFixture.MOVING_TIME + 0.2).timeout
	assert_float(_part.get_slot(0).custom_minimum_size.y).is_equal(full)
	assert_float(_part.get_slot(0).modulate.a).is_equal(1.0)


func test_a_layer_that_goes_closes_up_and_the_others_are_the_layers_at_once() -> void:
	var rows: Node = _part.get_node("%Rows")
	var kept: UiListRow = _part.get_row(1)

	_part.show_layers(PackedInt32Array([0]), 0)

	assert_object(_part.get_row(0)).is_same(kept)
	assert_int(rows.get_child_count()).is_equal(2)
	await get_tree().create_timer(UiRootFixture.MOVING_TIME + 0.2).timeout
	assert_int(rows.get_child_count()).is_equal(1)
