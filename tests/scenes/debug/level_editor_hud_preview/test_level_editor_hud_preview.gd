extends GdUnitTestSuite
## The preview of the level editor's HUD: it fills the HUD with a level's worth of
## things to look at. ARC-21.

const PREVIEW: PackedScene = preload(
	"res://scenes/debug/level_editor_hud_preview/level_editor_hud_preview.tscn"
)

var _hud: LevelEditorHud


func before_test() -> void:
	var preview: Control = auto_free(PREVIEW.instantiate())
	add_child(preview)
	_hud = preview.get_node("%Hud")
	await get_tree().process_frame


func test_it_shows_a_name_three_layers_and_four_tools() -> void:
	assert_str(_hud.get_level_name().level_name).is_equal("First tiles")
	assert_str(_hud.get_layers().get_row(2).title).is_equal("0")
	assert_int(_hud.get_tools().icons.size()).is_equal(4)
	assert_int(_hud.get_tools().get_options().get_child_count()).is_equal(1)


func test_its_tools_are_named_by_the_tip() -> void:
	var choice: UiChoice = _hud.get_tools().get_node("%Choice")

	assert_bool(choice.get_button(0).hovered.get_connections().is_empty()).is_false()
