extends GdUnitTestSuite
## LevelEditorLayerBadge: the number of a layer on a badge as wide as it needs, dark for the
## layer being edited and light for the others. EDIT-05.

const BADGE: PackedScene = preload(
	"res://scenes/core/editor/level_editor_layer_numbers/level_editor_layer_badge.tscn"
)

var _badge: LevelEditorLayerBadge
var _disc: MeshInstance3D


func before_test() -> void:
	_badge = auto_free(BADGE.instantiate())
	add_child(_badge)
	_disc = _badge.get_node("%Disc")


func test_it_is_round_for_one_digit_and_wider_for_two() -> void:
	_badge.show_layer(7)
	assert_that(_disc.get_instance_shader_parameter(&"size")).is_equal(Vector2.ONE * _badge.height)

	_badge.show_layer(10)
	var size: Vector2 = _disc.get_instance_shader_parameter(&"size")
	assert_float(size.x).is_greater(size.y)
	assert_str((_badge.get_node("%Number") as Label3D).text).is_equal("10")


func test_the_badge_and_its_number_swap_inks() -> void:
	var number: Label3D = _badge.get_node("%Number")

	_badge.set_active(true)
	assert_that(_disc.get_instance_shader_parameter(&"color")).is_equal(_badge.scheme.ink)
	assert_that(number.modulate).is_equal(_badge.scheme.ink_inverse)

	_badge.set_active(false)
	assert_that(_disc.get_instance_shader_parameter(&"color")).is_equal(_badge.scheme.ink_inverse)
	assert_that(number.modulate).is_equal(_badge.scheme.ink)
